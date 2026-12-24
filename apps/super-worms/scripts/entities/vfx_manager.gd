class_name VFXManager
extends Node3D

## VFX 3D estilizados: explosoes volumetricas e particulas de terra/pedra.

var _effects: Array[Dictionary] = []


func spawn_explosion(world_pos: Vector2, radius: float) -> void:
	var root := Node3D.new()
	root.position = Vector3(world_pos.x, world_pos.y, 0.55)
	add_child(root)

	# Explosao estilizada em camadas (sem estourar para branco puro)
	var puffs := [
		{"off": Vector3(0.0, 0.0, 0.08), "r": 0.34, "col": Color(1.0, 0.82, 0.24), "em": 0.78},
		{"off": Vector3(-0.38, 0.20, 0.02), "r": 0.38, "col": Color(0.96, 0.44, 0.10), "em": 0.55},
		{"off": Vector3(0.40, 0.16, 0.02), "r": 0.36, "col": Color(0.95, 0.38, 0.08), "em": 0.55},
		{"off": Vector3(-0.24, -0.28, 0.0), "r": 0.34, "col": Color(0.86, 0.26, 0.08), "em": 0.42},
		{"off": Vector3(0.26, -0.26, 0.0), "r": 0.32, "col": Color(0.86, 0.28, 0.08), "em": 0.42},
		{"off": Vector3(0.02, 0.38, -0.02), "r": 0.30, "col": Color(0.94, 0.50, 0.14), "em": 0.48},
	]
	for p in puffs:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = p["col"]
		mat.emission_enabled = true
		mat.emission = p["col"]
		mat.emission_energy_multiplier = float(p["em"])
		mat.roughness = 0.85
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = maxf(0.28, radius * float(p["r"]))
		sm.height = sm.radius * 2.0
		mi.mesh = sm
		mi.material_override = mat
		mi.position = p["off"] * maxf(0.8, radius * 0.65)
		root.add_child(mi)

	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.58, 0.18)
	light.light_energy = 5.5
	light.omni_range = radius * 4.5 + 3.0
	root.add_child(light)

	_effects.append({
		"node": root,
		"core": root,
		"light": light,
		"age": 0.0,
		"life": 0.55,
		"max_scale": 1.15,
	})

	spawn_dirt_burst(world_pos, 14, Color(0.58, 0.38, 0.22))


func spawn_dirt_burst(world_pos: Vector2, count: int, color: Color) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9

	for i in range(count):
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var s := randf_range(0.10, 0.24)
		bm.size = Vector3(s, s, s)
		mi.mesh = bm
		mi.material_override = mat
		mi.position = Vector3(world_pos.x, world_pos.y, 0.45)
		add_child(mi)
		var vel := Vector3(randf_range(-5.5, 5.5), randf_range(1.0, 6.2), randf_range(-0.6, 1.2))
		_effects.append({
			"node": mi,
			"vel": vel,
			"age": 0.0,
			"life": randf_range(0.32, 0.68),
		})


func _process(delta: float) -> void:
	var i := _effects.size() - 1
	while i >= 0:
		var e: Dictionary = _effects[i]
		var age := float(e["age"]) + delta
		var life := float(e["life"])
		var node: Node3D = e["node"]
		if age >= life:
			node.queue_free()
			_effects.remove_at(i)
		else:
			e["age"] = age
			var t := age / life
			if e.has("core"):
				var sc := lerpf(0.5, float(e["max_scale"]), sin(t * PI * 0.65))
				(e["core"] as Node3D).scale = Vector3.ONE * sc
				(e["light"] as OmniLight3D).light_energy = lerpf(8.0, 0.0, t)
			else:
				var v: Vector3 = e["vel"]
				v.y -= 16.0 * delta
				e["vel"] = v
				node.position += v * delta
				node.rotation += Vector3(4.0, 5.0, 3.0) * delta
		i -= 1
