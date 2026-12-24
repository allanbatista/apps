class_name WormVisual
extends Node3D

## Representacao 3D estilizada da minhoca segmentada com evolucao visual:
## Stage 1 (Recruit): corpo rosado + oculos com lanterna + cinto + pa
## Stage 2 (Combatant): + capacete militar + colete tatico
## Stage 3 (Veteran): + armadura pesada grafite + visor emissivo

var _body_root: Node3D
var _head_pivot: Node3D
var _weapon_pivot: Node3D
var _segments: Array[MeshInstance3D] = []
var _combatant_gear: Node3D
var _veteran_gear: Node3D
var _tool_meshes: Dictionary = {}
var _lantern_spot: SpotLight3D
var _lantern_omni: OmniLight3D
var _hook_line: MeshInstance3D
var _hook_tip: MeshInstance3D
var _nametag: Label3D
var _hp_bar_bg: MeshInstance3D
var _hp_bar_fill: MeshInstance3D
var _shield_bar_fill: MeshInstance3D
var _team_color: Color = Color(0.32, 0.85, 0.42)
var _anim_time: float = 0.0
var _facing: float = 1.0
var _current_stage: int = 1
var _current_item: String = "shovel"


func setup(display_name: String, team_color: Color) -> void:
	_team_color = team_color
	_build_model(display_name)
	set_stage(1)
	set_equipped_item("shovel")


func _build_model(display_name: String) -> void:
	_body_root = Node3D.new()
	add_child(_body_root)

	var skin_mat := StandardMaterial3D.new()
	skin_mat.albedo_color = Color(0.87, 0.56, 0.48)
	skin_mat.roughness = 0.58
	skin_mat.metallic = 0.04

	var belt_mat := StandardMaterial3D.new()
	belt_mat.albedo_color = Color(0.36, 0.28, 0.18)
	belt_mat.roughness = 0.78

	var metal_mat := StandardMaterial3D.new()
	metal_mat.albedo_color = Color(0.56, 0.60, 0.66)
	metal_mat.roughness = 0.35
	metal_mat.metallic = 0.65

	var team_mat := StandardMaterial3D.new()
	team_mat.albedo_color = _team_color
	team_mat.roughness = 0.48
	team_mat.metallic = 0.12

	# 7 segmentos em curva S estilizada (altura total ~1.0)
	var seg_positions: Array[Vector3] = [
		Vector3(-0.34, -0.36, 0.0),
		Vector3(-0.18, -0.34, 0.02),
		Vector3(-0.04, -0.24, 0.03),
		Vector3(0.02, -0.08, 0.04),
		Vector3(0.01, 0.09, 0.04),
		Vector3(0.0, 0.25, 0.04),
		Vector3(0.02, 0.40, 0.04),
	]
	var seg_radii: Array[float] = [0.11, 0.15, 0.17, 0.18, 0.175, 0.17, 0.185]

	for i in range(seg_positions.size()):
		var sphere := SphereMesh.new()
		sphere.radius = seg_radii[i]
		sphere.height = seg_radii[i] * 2.0
		sphere.radial_segments = 14
		sphere.rings = 10
		var mi := MeshInstance3D.new()
		mi.mesh = sphere
		mi.material_override = skin_mat
		mi.position = seg_positions[i]
		_body_root.add_child(mi)
		_segments.append(mi)

	# Cinto basico do Recruta
	var belt := MeshInstance3D.new()
	var belt_mesh := CylinderMesh.new()
	belt_mesh.top_radius = 0.205
	belt_mesh.bottom_radius = 0.205
	belt_mesh.height = 0.11
	belt.mesh = belt_mesh
	belt.material_override = belt_mat
	belt.position = Vector3(0.01, -0.06, 0.04)
	_body_root.add_child(belt)

	var pouch := MeshInstance3D.new()
	var pouch_mesh := BoxMesh.new()
	pouch_mesh.size = Vector3(0.11, 0.11, 0.10)
	pouch.mesh = pouch_mesh
	pouch.material_override = belt_mat
	pouch.position = Vector3(0.08, -0.06, 0.21)
	_body_root.add_child(pouch)

	# Cabeca: oculos taticos + lanterna frontal dinamica
	_head_pivot = Node3D.new()
	_head_pivot.position = Vector3(0.02, 0.40, 0.04)
	_body_root.add_child(_head_pivot)

	var goggle_band := MeshInstance3D.new()
	var band_mesh := CylinderMesh.new()
	band_mesh.top_radius = 0.195
	band_mesh.bottom_radius = 0.195
	band_mesh.height = 0.08
	goggle_band.mesh = band_mesh
	goggle_band.material_override = belt_mat
	goggle_band.position = Vector3(0.0, 0.05, 0.0)
	_head_pivot.add_child(goggle_band)

	var goggles := MeshInstance3D.new()
	var gog_mesh := BoxMesh.new()
	gog_mesh.size = Vector3(0.14, 0.10, 0.24)
	goggles.mesh = gog_mesh
	goggles.material_override = metal_mat
	goggles.position = Vector3(0.15, 0.04, 0.0)
	_head_pivot.add_child(goggles)

	var lens_mat := StandardMaterial3D.new()
	lens_mat.albedo_color = Color(0.10, 0.16, 0.20)
	lens_mat.roughness = 0.18
	lens_mat.metallic = 0.85
	var lens := MeshInstance3D.new()
	var lens_mesh := BoxMesh.new()
	lens_mesh.size = Vector3(0.04, 0.07, 0.20)
	lens.mesh = lens_mesh
	lens.material_override = lens_mat
	lens.position = Vector3(0.22, 0.04, 0.0)
	_head_pivot.add_child(lens)

	# Lampada do visor
	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = Color(1.0, 0.96, 0.78)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1.0, 0.90, 0.56)
	lamp_mat.emission_energy_multiplier = 3.2
	var lamp := MeshInstance3D.new()
	var lamp_mesh := SphereMesh.new()
	lamp_mesh.radius = 0.055
	lamp_mesh.height = 0.11
	lamp.mesh = lamp_mesh
	lamp.material_override = lamp_mat
	lamp.position = Vector3(0.18, 0.14, 0.0)
	_head_pivot.add_child(lamp)

	# Luz dinamica da lanterna (ilumina bordas 2.5D e parede escura)
	_lantern_omni = OmniLight3D.new()
	_lantern_omni.light_color = Color(1.0, 0.91, 0.74)
	_lantern_omni.light_energy = 2.6
	_lantern_omni.omni_range = 10.5
	_lantern_omni.omni_attenuation = 1.25
	_lantern_omni.position = Vector3(0.22, 0.12, 0.95)
	_head_pivot.add_child(_lantern_omni)

	_lantern_spot = SpotLight3D.new()
	_lantern_spot.light_color = Color(1.0, 0.94, 0.76)
	_lantern_spot.light_energy = 5.5
	_lantern_spot.spot_range = 16.0
	_lantern_spot.spot_angle = 44.0
	_lantern_spot.position = Vector3(0.20, 0.12, 0.35)
	_head_pivot.add_child(_lantern_spot)

	# Equipamento Combatant (Stage 2)
	_combatant_gear = Node3D.new()
	_body_root.add_child(_combatant_gear)

	var helmet := MeshInstance3D.new()
	var helm_mesh := SphereMesh.new()
	helm_mesh.radius = 0.22
	helm_mesh.height = 0.26
	helmet.mesh = helm_mesh
	helmet.material_override = team_mat
	helmet.position = Vector3(0.02, 0.51, 0.04)
	_combatant_gear.add_child(helmet)

	var vest := MeshInstance3D.new()
	var vest_mesh := CylinderMesh.new()
	vest_mesh.top_radius = 0.21
	vest_mesh.bottom_radius = 0.22
	vest_mesh.height = 0.24
	vest.mesh = vest_mesh
	vest.material_override = team_mat
	vest.position = Vector3(0.01, 0.09, 0.04)
	_combatant_gear.add_child(vest)

	# Equipamento Veteran (Stage 3)
	_veteran_gear = Node3D.new()
	_body_root.add_child(_veteran_gear)

	var armor_mat := StandardMaterial3D.new()
	armor_mat.albedo_color = Color(0.20, 0.23, 0.27)
	armor_mat.roughness = 0.32
	armor_mat.metallic = 0.72

	var visor_glow := StandardMaterial3D.new()
	visor_glow.albedo_color = Color(1.0, 0.48, 0.14)
	visor_glow.emission_enabled = true
	visor_glow.emission = Color(1.0, 0.44, 0.10)
	visor_glow.emission_energy_multiplier = 2.8

	var vet_helm := MeshInstance3D.new()
	var vh_mesh := BoxMesh.new()
	vh_mesh.size = Vector3(0.42, 0.26, 0.40)
	vet_helm.mesh = vh_mesh
	vet_helm.material_override = armor_mat
	vet_helm.position = Vector3(0.02, 0.49, 0.04)
	_veteran_gear.add_child(vet_helm)

	var vet_visor := MeshInstance3D.new()
	var vv_mesh := BoxMesh.new()
	vv_mesh.size = Vector3(0.06, 0.08, 0.28)
	vet_visor.mesh = vv_mesh
	vet_visor.material_override = visor_glow
	vet_visor.position = Vector3(0.24, 0.44, 0.04)
	_veteran_gear.add_child(vet_visor)

	var shoulder_l := MeshInstance3D.new()
	var sh_mesh := SphereMesh.new()
	sh_mesh.radius = 0.12
	sh_mesh.height = 0.20
	shoulder_l.mesh = sh_mesh
	shoulder_l.material_override = armor_mat
	shoulder_l.position = Vector3(0.02, 0.18, 0.24)
	_veteran_gear.add_child(shoulder_l)

	var backpack := MeshInstance3D.new()
	var bp_mesh := BoxMesh.new()
	bp_mesh.size = Vector3(0.18, 0.30, 0.24)
	backpack.mesh = bp_mesh
	backpack.material_override = armor_mat
	backpack.position = Vector3(-0.22, 0.12, 0.04)
	_veteran_gear.add_child(backpack)

	# Pivot de ferramentas e armas (acompanha mira 360)
	_weapon_pivot = Node3D.new()
	_weapon_pivot.position = Vector3(0.04, 0.08, 0.22)
	_body_root.add_child(_weapon_pivot)
	_build_tools_and_weapons(belt_mat, metal_mat)

	# Corda ninja (linha 3D + garra)
	var hook_mat := StandardMaterial3D.new()
	hook_mat.albedo_color = Color(0.76, 0.80, 0.86)
	hook_mat.metallic = 0.78
	hook_mat.roughness = 0.28
	_hook_line = MeshInstance3D.new()
	var rope_mesh := BoxMesh.new()
	rope_mesh.size = Vector3(1.0, 0.04, 0.04)
	_hook_line.mesh = rope_mesh
	_hook_line.material_override = hook_mat
	_hook_line.visible = false
	add_child(_hook_line)

	_hook_tip = MeshInstance3D.new()
	var tip_mesh := PrismMesh.new()
	tip_mesh.size = Vector3(0.24, 0.24, 0.10)
	_hook_tip.mesh = tip_mesh
	_hook_tip.material_override = hook_mat
	_hook_tip.visible = false
	add_child(_hook_tip)

	# Nametag e barras acima da minhoca
	_nametag = Label3D.new()
	_nametag.text = display_name
	_nametag.font_size = 44
	_nametag.pixel_size = 0.0055
	_nametag.modulate = _team_color.lightened(0.25)
	_nametag.outline_size = 8
	_nametag.outline_modulate = Color(0.04, 0.05, 0.07)
	_nametag.position = Vector3(0.0, 1.02, 0.3)
	_nametag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(_nametag)

	var bar_bg_mat := StandardMaterial3D.new()
	bar_bg_mat.albedo_color = Color(0.08, 0.10, 0.13, 0.85)
	bar_bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bar_bg_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_hp_bar_bg = MeshInstance3D.new()
	var bg_m := BoxMesh.new()
	bg_m.size = Vector3(0.92, 0.10, 0.02)
	_hp_bar_bg.mesh = bg_m
	_hp_bar_bg.material_override = bar_bg_mat
	_hp_bar_bg.position = Vector3(0.0, 0.84, 0.3)
	add_child(_hp_bar_bg)

	var hp_mat := StandardMaterial3D.new()
	hp_mat.albedo_color = _team_color
	hp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hp_bar_fill = MeshInstance3D.new()
	var hp_m := BoxMesh.new()
	hp_m.size = Vector3(0.88, 0.07, 0.03)
	_hp_bar_fill.mesh = hp_m
	_hp_bar_fill.material_override = hp_mat
	_hp_bar_fill.position = Vector3(0.0, 0.84, 0.31)
	add_child(_hp_bar_fill)

	var sh_mat := StandardMaterial3D.new()
	sh_mat.albedo_color = Color(0.26, 0.82, 1.0)
	sh_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shield_bar_fill = MeshInstance3D.new()
	var sh_m := BoxMesh.new()
	sh_m.size = Vector3(0.88, 0.04, 0.035)
	_shield_bar_fill.mesh = sh_m
	_shield_bar_fill.material_override = sh_mat
	_shield_bar_fill.position = Vector3(0.0, 0.77, 0.31)
	_shield_bar_fill.visible = false
	add_child(_shield_bar_fill)


func _build_tools_and_weapons(wood_mat: Material, metal_mat: Material) -> void:
	# PA (Shovel)
	var shovel := Node3D.new()
	var sh_handle := MeshInstance3D.new()
	var sh_hm := BoxMesh.new()
	sh_hm.size = Vector3(0.56, 0.055, 0.055)
	sh_handle.mesh = sh_hm
	sh_handle.material_override = wood_mat
	sh_handle.position = Vector3(0.24, 0.0, 0.0)
	shovel.add_child(sh_handle)
	var sh_blade := MeshInstance3D.new()
	var sh_bm := BoxMesh.new()
	sh_bm.size = Vector3(0.24, 0.18, 0.04)
	sh_blade.mesh = sh_bm
	sh_blade.material_override = metal_mat
	sh_blade.position = Vector3(0.56, 0.0, 0.0)
	shovel.add_child(sh_blade)
	_tool_meshes["shovel"] = shovel
	_weapon_pivot.add_child(shovel)

	# PICARETA (Pickaxe)
	var pick := Node3D.new()
	var pk_h := MeshInstance3D.new()
	pk_h.mesh = sh_hm
	pk_h.material_override = wood_mat
	pk_h.position = Vector3(0.24, 0.0, 0.0)
	pick.add_child(pk_h)
	var pk_head := MeshInstance3D.new()
	var pk_hm := BoxMesh.new()
	pk_hm.size = Vector3(0.10, 0.42, 0.06)
	pk_head.mesh = pk_hm
	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = Color(0.86, 0.68, 0.28)
	gold_mat.metallic = 0.78
	gold_mat.roughness = 0.28
	pk_head.material_override = gold_mat
	pk_head.position = Vector3(0.52, 0.0, 0.0)
	pick.add_child(pk_head)
	_tool_meshes["pickaxe"] = pick
	_weapon_pivot.add_child(pick)

	# BROCA PLASMA (Drill)
	var drill := Node3D.new()
	var dr_body := MeshInstance3D.new()
	var dr_bm := BoxMesh.new()
	dr_bm.size = Vector3(0.36, 0.18, 0.16)
	dr_body.mesh = dr_bm
	dr_body.material_override = metal_mat
	dr_body.position = Vector3(0.22, 0.0, 0.0)
	drill.add_child(dr_body)
	var dr_cone := MeshInstance3D.new()
	var dr_cm := CylinderMesh.new()
	dr_cm.top_radius = 0.015
	dr_cm.bottom_radius = 0.10
	dr_cm.height = 0.30
	dr_cone.mesh = dr_cm
	dr_cone.rotation_degrees = Vector3(0, 0, -90)
	var cyan_mat := StandardMaterial3D.new()
	cyan_mat.albedo_color = Color(0.20, 0.90, 1.0)
	cyan_mat.emission_enabled = true
	cyan_mat.emission = Color(0.16, 0.85, 1.0)
	cyan_mat.emission_energy_multiplier = 2.0
	dr_cone.material_override = cyan_mat
	dr_cone.position = Vector3(0.52, 0.0, 0.0)
	drill.add_child(dr_cone)
	_tool_meshes["drill"] = drill
	_weapon_pivot.add_child(drill)

	# PISTOLA
	var pistol := _make_gun_mesh(Vector3(0.34, 0.12, 0.09), Vector3(0.16, 0.05, 0.05), metal_mat, Color(0.95, 0.84, 0.34))
	_tool_meshes["pistol"] = pistol
	_weapon_pivot.add_child(pistol)

	# ESCOPETA
	var shotgun := _make_gun_mesh(Vector3(0.50, 0.14, 0.11), Vector3(0.26, 0.07, 0.08), metal_mat, Color(1.0, 0.52, 0.20))
	_tool_meshes["shotgun"] = shotgun
	_weapon_pivot.add_child(shotgun)

	# RIFLE DE PLASMA
	var plasma := _make_gun_mesh(Vector3(0.58, 0.15, 0.12), Vector3(0.30, 0.06, 0.08), metal_mat, Color(0.18, 0.92, 1.0))
	_tool_meshes["plasma_rifle"] = plasma
	_weapon_pivot.add_child(plasma)

	# LANCA-FOGUETES
	var launcher := _make_gun_mesh(Vector3(0.64, 0.20, 0.18), Vector3(0.24, 0.14, 0.14), metal_mat, Color(1.0, 0.34, 0.16))
	_tool_meshes["launcher"] = launcher
	_weapon_pivot.add_child(launcher)


func _make_gun_mesh(body_size: Vector3, barrel_size: Vector3, metal_mat: Material, glow_color: Color) -> Node3D:
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = body_size
	body.mesh = bm
	body.material_override = metal_mat
	body.position = Vector3(body_size.x * 0.45, 0.0, 0.0)
	root.add_child(body)

	var barrel := MeshInstance3D.new()
	var br := BoxMesh.new()
	br.size = barrel_size
	barrel.mesh = br
	var dark_mat := StandardMaterial3D.new()
	dark_mat.albedo_color = Color(0.18, 0.20, 0.24)
	dark_mat.metallic = 0.8
	dark_mat.roughness = 0.28
	barrel.material_override = dark_mat
	barrel.position = Vector3(body_size.x * 0.88, 0.02, 0.0)
	root.add_child(barrel)

	var core := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(body_size.x * 0.42, 0.05, body_size.z + 0.02)
	core.mesh = cm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = glow_color
	gm.emission_enabled = true
	gm.emission = glow_color
	gm.emission_energy_multiplier = 2.0
	core.material_override = gm
	core.position = Vector3(body_size.x * 0.50, 0.02, 0.0)
	root.add_child(core)
	return root


func set_stage(stage: int) -> void:
	_current_stage = clampi(stage, 1, 3)
	_combatant_gear.visible = _current_stage >= 2
	_veteran_gear.visible = _current_stage >= 3


func set_equipped_item(item_id: String) -> void:
	_current_item = item_id
	for key in _tool_meshes.keys():
		_tool_meshes[key].visible = (key == item_id)


func update_visuals(delta: float, move_speed_x: float, aim_dir: Vector2, hp_ratio: float, shield_ratio: float, swing_phase: float, alive: bool) -> void:
	visible = alive
	if not alive:
		_hook_line.visible = false
		_hook_tip.visible = false
		return

	_anim_time += delta * (2.5 + absf(move_speed_x) * 1.4)
	if aim_dir.length_squared() > 0.01:
		_facing = 1.0 if aim_dir.x >= 0.0 else -1.0
	elif absf(move_speed_x) > 0.2:
		_facing = 1.0 if move_speed_x > 0.0 else -1.0

	_body_root.scale.x = _facing
	var bob := sin(_anim_time) * 0.025
	_body_root.position.y = bob

	# Mira 360 da ferramenta/arma e do facho da lanterna
	var angle := aim_dir.angle() if aim_dir.length_squared() > 0.01 else (0.0 if _facing > 0 else PI)
	_weapon_pivot.rotation.z = angle if _facing > 0 else (PI - angle)
	_weapon_pivot.position.x = 0.04 + sin(swing_phase * PI) * 0.22

	if _lantern_spot != null:
		var look_target := _head_pivot.global_position + Vector3(cos(angle) * 6.0, sin(angle) * 6.0, -0.35)
		if look_target.distance_to(_lantern_spot.global_position) > 0.2:
			_lantern_spot.look_at(look_target, Vector3.UP)

	var clamped_hp := clampf(hp_ratio, 0.0, 1.0)
	_hp_bar_fill.scale.x = maxf(clamped_hp, 0.001)
	_hp_bar_fill.position.x = -0.44 * (1.0 - clamped_hp)

	var show_shield := shield_ratio > 0.001
	_shield_bar_fill.visible = show_shield
	if show_shield:
		var cs := clampf(shield_ratio, 0.0, 1.0)
		_shield_bar_fill.scale.x = maxf(cs, 0.001)
		_shield_bar_fill.position.x = -0.44 * (1.0 - cs)


func set_hook_state(active: bool, anchor_world: Vector3) -> void:
	_hook_line.visible = active
	_hook_tip.visible = active
	if not active:
		return
	var start_world := global_position + Vector3(0.0, 0.14, 0.22)
	var diff := anchor_world - start_world
	var length := maxf(diff.length(), 0.05)
	_hook_line.global_position = (start_world + anchor_world) * 0.5
	_hook_line.scale.x = length
	_hook_line.rotation = Vector3(0.0, 0.0, atan2(diff.y, diff.x))
	_hook_tip.global_position = anchor_world
	_hook_tip.rotation = Vector3(0.0, 0.0, atan2(diff.y, diff.x) - PI * 0.5)
