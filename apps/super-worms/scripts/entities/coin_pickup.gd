class_name CoinPickup
extends Node3D

var pos: Vector2 = Vector2.ZERO
var value: int = 1
var vel: Vector2 = Vector2.ZERO
var life: float = 18.0
var _t: float = 0.0


func setup(p_pos: Vector2, p_value: int, ore_type: int = 0) -> void:
	pos = p_pos
	value = p_value
	vel = Vector2(randf_range(-2.2, 2.2), randf_range(2.2, 4.8))
	global_position = Vector3(pos.x, pos.y, 0.28)

	var col := Color(1.0, 0.82, 0.20)
	if ore_type == TerrainData.Ore.GEM or p_value >= 12:
		col = Color(0.22, 0.94, 1.0)
	elif ore_type == TerrainData.Ore.COPPER:
		col = Color(0.90, 0.52, 0.24)

	var mesh := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.16
	cm.bottom_radius = 0.16
	cm.height = 0.06
	mesh.mesh = cm
	mesh.rotation_degrees = Vector3(90, 0, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.metallic = 0.85
	mat.roughness = 0.22
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 1.6
	mesh.material_override = mat
	add_child(mesh)


func step_coin(delta: float, terrain: TerrainData) -> bool:
	life -= delta
	if life <= 0.0:
		return true
	_t += delta * 5.0
	vel.y -= GameConfig.GRAVITY * 0.6 * delta
	var next_y := pos.y + vel.y * delta
	if terrain.is_solid(pos.x, next_y - 0.18):
		vel.y = 0.0
		vel.x = move_toward(vel.x, 0.0, 8.0 * delta)
	else:
		pos.y = next_y
	var next_x := pos.x + vel.x * delta
	if not terrain.is_solid(next_x, pos.y):
		pos.x = next_x
	else:
		vel.x = -vel.x * 0.4
	global_position = Vector3(pos.x, pos.y + sin(_t) * 0.05, 0.28)
	rotation.y = _t * 0.6
	return false
