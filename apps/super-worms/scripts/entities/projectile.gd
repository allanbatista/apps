class_name Projectile
extends Node3D

signal impacted(proj: Projectile, hit_pos: Vector2, hit_actor: WormActor, blast_radius: float, damage: float)

var shooter: WormActor
var pos: Vector2 = Vector2.ZERO
var vel: Vector2 = Vector2.ZERO
var damage: float = 14.0
var blast_radius: float = 0.0
var color: Color = Color(1.0, 0.85, 0.3)
var life: float = 2.6
var gravity_scale: float = 0.08
var terrain: TerrainData


func setup(p_shooter: WormActor, p_origin: Vector2, p_vel: Vector2, p_damage: float, p_blast: float, p_color: Color, p_terrain: TerrainData) -> void:
	shooter = p_shooter
	pos = p_origin
	vel = p_vel
	damage = p_damage
	blast_radius = p_blast
	color = p_color
	terrain = p_terrain
	global_position = Vector3(pos.x, pos.y, 0.25)

	var mesh_inst := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	var r := 0.20 if blast_radius > 1.0 else 0.11
	sphere.radius = r
	sphere.height = r * 2.0
	mesh_inst.mesh = sphere

	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 3.5
	mesh_inst.material_override = mat
	add_child(mesh_inst)

	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 3.0 if blast_radius > 1.0 else 1.8
	light.omni_range = 6.5 if blast_radius > 1.0 else 3.8
	add_child(light)


func step_projectile(delta: float, actors: Array[WormActor]) -> bool:
	life -= delta
	if life <= 0.0:
		impacted.emit(self, pos, null, blast_radius, damage)
		return true

	vel.y -= GameConfig.GRAVITY * gravity_scale * delta
	var prev := pos
	var next := pos + vel * delta
	var dist := prev.distance_to(next)
	var steps := maxi(1, ceili(dist / 0.3))

	for i in range(1, steps + 1):
		var t := float(i) / float(steps)
		var sample := prev.lerp(next, t)

		for actor in actors:
			if not actor.alive or actor == shooter:
				continue
			if MatchState.mode == MatchState.GameMode.TEAMS and shooter != null and actor.team_id == shooter.team_id:
				continue
			if sample.distance_to(actor.pos) <= GameConfig.CHARACTER_RADIUS + 0.18:
				impacted.emit(self, sample, actor, blast_radius, damage)
				return true

		if terrain.is_solid(sample.x, sample.y):
			impacted.emit(self, sample, null, blast_radius, damage)
			return true

	pos = next
	global_position = Vector3(pos.x, pos.y, 0.25)
	return false
