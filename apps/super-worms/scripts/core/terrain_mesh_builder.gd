class_name TerrainMeshBuilder
extends Node3D

## Renderiza o terreno 2D destrutivel como uma massa solida 2.5D limpa
## com bordas chanfradas em chunks usando Marching Squares.
## O fundo dos tuneis e uma parede escura e lisa (sem cavernas de fundo).

var terrain: TerrainData
var _chunk_meshes: Dictionary = {}
var _front_material: Material
var _wall_material: Material
var _bg_wall: MeshInstance3D


func setup(terrain_data: TerrainData) -> void:
	terrain = terrain_data
	_clear()
	_create_materials()
	_create_background_wall()
	rebuild_all_chunks()


func _clear() -> void:
	for child in get_children():
		child.queue_free()
	_chunk_meshes.clear()


func _create_materials() -> void:
	# Shader estilizado sutil para a face frontal (estratos horizontais limpos de terra, sem fotorrealismo)
	var front_shader := Shader.new()
	front_shader.code = """
shader_type spatial;
render_mode cull_disabled;

varying vec3 v_world_pos;
varying vec4 v_color;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_color = COLOR;
}

void fragment() {
	// Estratos horizontais organicos e suaves (sem pixelacao quadrada)
	float n1 = vnoise(v_world_pos.xy * 0.22);
	float n2 = vnoise(v_world_pos.xy * 0.85);
	float n3 = vnoise(v_world_pos.xy * 2.4);
	float wave = sin(v_world_pos.x * 0.19 + n1 * 2.2) * 0.65;
	float strata_pos = (v_world_pos.y + wave) * 0.36;
	float band = sin(strata_pos * 3.14159) * 0.5 + 0.5;
	float crease = smoothstep(0.0, 0.12, abs(fract(strata_pos) - 0.5));

	vec3 base = v_color.rgb;
	base *= mix(0.76, 1.16, band);
	base *= mix(0.68, 1.02, crease);
	base *= mix(0.88, 1.12, n2);
	// Pequenas pedras sutis arredondadas
	float pebble = smoothstep(0.76, 0.86, n3);
	base = mix(base, base * 1.28, pebble * step(0.04, base.r - base.b));

	ALBEDO = clamp(base, 0.0, 1.0);
	ROUGHNESS = 0.90;
	METALLIC = 0.03;
	float is_ore = step(v_color.a, 0.85);
	EMISSION = base * (0.12 + is_ore * 0.28);
}
"""
	var fmat := ShaderMaterial.new()
	fmat.shader = front_shader
	_front_material = fmat

	# Shader para as bordas chanfradas dos tuneis (recebe luz dinamica da lanterna e caixas)
	var wall_mat := StandardMaterial3D.new()
	wall_mat.vertex_color_use_as_albedo = true
	wall_mat.roughness = 0.92
	wall_mat.metallic = 0.02
	wall_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_wall_material = wall_mat


func _create_background_wall() -> void:
	# Regra inegociavel: fundo do tunel e apenas uma parede escura e lisa da propria terra.
	var bg_shader := Shader.new()
	bg_shader.code = """
shader_type spatial;
render_mode cull_back;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float subtle = sin(v_world_pos.x * 0.14) * cos(v_world_pos.y * 0.16) * 0.015;
	vec3 col = vec3(0.095, 0.068, 0.050) + vec3(subtle);
	ALBEDO = clamp(col, 0.03, 0.18);
	ROUGHNESS = 0.98;
	METALLIC = 0.0;
}
"""
	var bg_mat := ShaderMaterial.new()
	bg_mat.shader = bg_shader

	var plane := QuadMesh.new()
	plane.size = Vector2(float(terrain.width) + 20.0, float(terrain.height) + 20.0)
	_bg_wall = MeshInstance3D.new()
	_bg_wall.name = "FlatDarkTunnelWall"
	_bg_wall.mesh = plane
	_bg_wall.material_override = bg_mat
	_bg_wall.position = Vector3(float(terrain.width) * 0.5, float(terrain.height) * 0.5, GameConfig.BACKGROUND_WALL_Z)
	_bg_wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bg_wall)


func rebuild_all_chunks() -> void:
	for cy in range(terrain.chunks_y):
		for cx in range(terrain.chunks_x):
			rebuild_chunk(Vector2i(cx, cy))


func rebuild_chunks(chunks: Array[Vector2i]) -> void:
	var seen: Dictionary = {}
	for c in chunks:
		if seen.has(c):
			continue
		seen[c] = true
		rebuild_chunk(c)


func rebuild_chunk(coord: Vector2i) -> void:
	var x0 := coord.x * terrain.chunk_size
	var y0 := coord.y * terrain.chunk_size
	var x1 := mini(x0 + terrain.chunk_size, terrain.width)
	var y1 := mini(y0 + terrain.chunk_size, terrain.height)

	var front_st := SurfaceTool.new()
	front_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wall_st := SurfaceTool.new()
	wall_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var zf := GameConfig.TERRAIN_FRONT_Z
	var zb := GameConfig.TERRAIN_BACK_Z
	var front_verts := 0
	var wall_verts := 0

	# Marching Squares com cantos diagonais chanfrados e paredes laterais 2.5D
	for y in range(y0, y1):
		for x in range(x0, x1):
			var c := terrain.get_cell(x, y)
			if c == TerrainData.Cell.AIR:
				continue

			var col := _color_for_cell(c, terrain.get_ore(x, y))
			var wall_col := col.darkened(0.34)
			wall_col.a = 1.0

			var s_left := terrain.is_solid_cell(x - 1, y)
			var s_right := terrain.is_solid_cell(x + 1, y)
			var s_down := terrain.is_solid_cell(x, y - 1)
			var s_up := terrain.is_solid_cell(x, y + 1)

			var fx := float(x)
			var fy := float(y)
			# Chanfro sutil nos cantos expostos para aspecto recortado organico (Marching Squares)
			var bevel := 0.34
			var bl_in := (not s_left and not s_down)
			var br_in := (not s_right and not s_down)
			var tr_in := (not s_right and not s_up)
			var tl_in := (not s_left and not s_up)

			var pts: Array[Vector2] = []
			if bl_in:
				pts.append(Vector2(fx + bevel, fy))
			else:
				pts.append(Vector2(fx, fy))

			if br_in:
				pts.append(Vector2(fx + 1.0 - bevel, fy))
				pts.append(Vector2(fx + 1.0, fy + bevel))
			else:
				pts.append(Vector2(fx + 1.0, fy))

			if tr_in:
				pts.append(Vector2(fx + 1.0, fy + 1.0 - bevel))
				pts.append(Vector2(fx + 1.0 - bevel, fy + 1.0))
			else:
				pts.append(Vector2(fx + 1.0, fy + 1.0))

			if tl_in:
				pts.append(Vector2(fx + bevel, fy + 1.0))
				pts.append(Vector2(fx, fy + 1.0 - bevel))
			else:
				pts.append(Vector2(fx, fy + 1.0))

			if bl_in:
				pts.append(Vector2(fx, fy + bevel))

			# Face frontal em fan a partir do centro
			var center := Vector3(fx + 0.5, fy + 0.5, zf)
			var n := pts.size()
			for i in range(n):
				var p0 := pts[i]
				var p1 := pts[(i + 1) % n]
				_add_tri(front_st, center, Vector3(p0.x, p0.y, zf), Vector3(p1.x, p1.y, zf), Vector3(0, 0, 1), col)
				front_verts += 3

			# Paredes laterais 2.5D apenas em arestas expostas ao ar
			if not s_down:
				var a := Vector2(fx + (bevel if bl_in else 0.0), fy)
				var b := Vector2(fx + 1.0 - (bevel if br_in else 0.0), fy)
				_add_wall_quad(wall_st, a, b, zf, zb, Vector3(0, -1, 0), wall_col)
				wall_verts += 6
			if not s_right:
				var a := Vector2(fx + 1.0, fy + (bevel if br_in else 0.0))
				var b := Vector2(fx + 1.0, fy + 1.0 - (bevel if tr_in else 0.0))
				_add_wall_quad(wall_st, a, b, zf, zb, Vector3(1, 0, 0), wall_col)
				wall_verts += 6
			if not s_up:
				var a := Vector2(fx + 1.0 - (bevel if tr_in else 0.0), fy + 1.0)
				var b := Vector2(fx + (bevel if tl_in else 0.0), fy + 1.0)
				_add_wall_quad(wall_st, a, b, zf, zb, Vector3(0, 1, 0), wall_col)
				wall_verts += 6
			if not s_left:
				var a := Vector2(fx, fy + 1.0 - (bevel if tl_in else 0.0))
				var b := Vector2(fx, fy + (bevel if bl_in else 0.0))
				_add_wall_quad(wall_st, a, b, zf, zb, Vector3(-1, 0, 0), wall_col)
				wall_verts += 6

			# Chanfros diagonais 2.5D nos cantos externos
			if bl_in:
				_add_wall_quad(wall_st, Vector2(fx, fy + bevel), Vector2(fx + bevel, fy), zf, zb, Vector3(-0.707, -0.707, 0), wall_col)
				wall_verts += 6
			if br_in:
				_add_wall_quad(wall_st, Vector2(fx + 1.0 - bevel, fy), Vector2(fx + 1.0, fy + bevel), zf, zb, Vector3(0.707, -0.707, 0), wall_col)
				wall_verts += 6
			if tr_in:
				_add_wall_quad(wall_st, Vector2(fx + 1.0, fy + 1.0 - bevel), Vector2(fx + 1.0 - bevel, fy + 1.0), zf, zb, Vector3(0.707, 0.707, 0), wall_col)
				wall_verts += 6
			if tl_in:
				_add_wall_quad(wall_st, Vector2(fx + bevel, fy + 1.0), Vector2(fx, fy + 1.0 - bevel), zf, zb, Vector3(-0.707, 0.707, 0), wall_col)
				wall_verts += 6

	var mi: MeshInstance3D = _chunk_meshes.get(coord, null)
	if front_verts == 0 and wall_verts == 0:
		if mi != null:
			mi.mesh = null
		return

	var array_mesh := ArrayMesh.new()
	if front_verts > 0:
		front_st.commit(array_mesh)
		array_mesh.surface_set_material(array_mesh.get_surface_count() - 1, _front_material)
	if wall_verts > 0:
		wall_st.commit(array_mesh)
		array_mesh.surface_set_material(array_mesh.get_surface_count() - 1, _wall_material)

	if mi == null:
		mi = MeshInstance3D.new()
		mi.name = "Chunk_%d_%d" % [coord.x, coord.y]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_chunk_meshes[coord] = mi
	mi.mesh = array_mesh


func _color_for_cell(cell: int, ore: int) -> Color:
	if ore == TerrainData.Ore.GEM:
		return Color(0.16, 0.72, 0.86, 0.65)
	if ore == TerrainData.Ore.GOLD:
		return Color(0.68, 0.52, 0.20, 0.72)
	if ore == TerrainData.Ore.COPPER:
		return Color(0.50, 0.30, 0.17, 0.78)
	match cell:
		TerrainData.Cell.BEDROCK:
			return Color(0.12, 0.11, 0.13, 1.0)
		TerrainData.Cell.HARD_ROCK:
			return Color(0.32, 0.34, 0.38, 1.0)
		_:
			return Color(0.35, 0.22, 0.13, 1.0)


func _add_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3, color: Color) -> void:
	st.set_color(color)
	st.set_normal(normal)
	st.add_vertex(a)
	st.set_color(color)
	st.set_normal(normal)
	st.add_vertex(b)
	st.set_color(color)
	st.set_normal(normal)
	st.add_vertex(c)


func _add_wall_quad(st: SurfaceTool, p0: Vector2, p1: Vector2, zf: float, zb: float, normal: Vector3, color: Color) -> void:
	var a := Vector3(p0.x, p0.y, zf)
	var b := Vector3(p1.x, p1.y, zf)
	var c := Vector3(p1.x, p1.y, zb)
	var d := Vector3(p0.x, p0.y, zb)
	_add_tri(st, a, d, c, normal, color)
	_add_tri(st, a, c, b, normal, color)
