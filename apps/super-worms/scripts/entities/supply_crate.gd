class_name SupplyCrate
extends Node3D

var pos: Vector2 = Vector2.ZERO
var loot_item: String = "pistol"
var active: bool = true
var _anim_t: float = 0.0
var _holo: MeshInstance3D


func setup(p_pos: Vector2, p_loot: String) -> void:
	pos = p_pos
	loot_item = p_loot
	global_position = Vector3(pos.x, pos.y, 0.15)

	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.95, 0.68, 0.68)
	body.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.26, 0.36, 0.42)
	mat.roughness = 0.48
	mat.metallic = 0.42
	body.material_override = mat
	add_child(body)

	var strip := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.98, 0.14, 0.72)
	strip.mesh = sm
	var em := StandardMaterial3D.new()
	em.albedo_color = Color(0.10, 0.84, 0.98)
	em.emission_enabled = true
	em.emission = Color(0.08, 0.82, 0.96)
	em.emission_energy_multiplier = 1.6
	strip.material_override = em
	strip.position = Vector3(0.0, 0.08, 0.0)
	add_child(strip)

	# Holograma flutuante ciano (como na concept art 02)
	_holo = MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.62, 0.20, 0.08)
	_holo.mesh = hm
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color(0.14, 0.90, 1.0, 0.78)
	hmat.emission_enabled = true
	hmat.emission = Color(0.10, 0.85, 1.0)
	hmat.emission_energy_multiplier = 1.4
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_holo.material_override = hmat
	_holo.position = Vector3(0.0, 0.78, 0.05)
	add_child(_holo)

	# Brilho dinamico ciano na cavidade ao redor da caixa
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.12, 0.88, 1.0)
	glow.light_energy = 2.8
	glow.omni_range = 7.5
	glow.position = Vector3(0.0, 0.45, 0.65)
	add_child(glow)


func _process(delta: float) -> void:
	if not active or _holo == null:
		return
	_anim_t += delta * 2.4
	_holo.position.y = 0.76 + sin(_anim_t) * 0.10
	_holo.rotation.y = _anim_t * 0.8
