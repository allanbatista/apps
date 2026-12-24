extends Node3D

## Arena principal 2.5D de Super Worms.
## Logica/fisica/colisao/balistica 100% em 2D (X/Y). Visual 3D estilizado com corte transversal limpo.

var terrain: TerrainData
var mesh_builder: TerrainMeshBuilder
var vfx: VFXManager
var hud: HudOverlay
var camera: Camera3D

var actors: Array[WormActor] = []
var player_actor: WormActor
var projectiles: Array[Projectile] = []
var crates: Array[SupplyCrate] = []
var coins: Array[CoinPickup] = []

var time_left: float = GameConfig.DEFAULT_MATCH_TIME_SEC
var match_ended: bool = false
var _crate_timer: float = GameConfig.CRATE_RESPAWN_INTERVAL
var _hud_timer: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = MatchState.world_seed
	_setup_environment()
	_setup_world()
	_setup_hud()
	_spawn_combatants()
	_spawn_initial_crates()
	_update_camera(1.0)
	_refresh_hud()


func _setup_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.04, 0.03)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.68, 0.58, 0.50)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	# Luz frontal para ler estratos de terra estilizados e bordas chanfradas 2.5D
	var dir_light := DirectionalLight3D.new()
	dir_light.rotation_degrees = Vector3(-12, 16, 0)
	dir_light.light_color = Color(1.0, 0.92, 0.82)
	dir_light.light_energy = 0.62
	dir_light.shadow_enabled = false
	add_child(dir_light)

	camera = Camera3D.new()
	camera.fov = 38.0
	camera.near = 0.5
	camera.far = 120.0
	add_child(camera)
	camera.current = true


func _setup_world() -> void:
	terrain = TerrainData.new(GameConfig.MAP_WIDTH, GameConfig.MAP_HEIGHT, GameConfig.CHUNK_SIZE)
	terrain.generate(MatchState.world_seed)

	mesh_builder = TerrainMeshBuilder.new()
	add_child(mesh_builder)
	mesh_builder.setup(terrain)

	vfx = VFXManager.new()
	add_child(vfx)


func _setup_hud() -> void:
	hud = HudOverlay.new()
	add_child(hud)
	hud.minimap.setup(terrain)
	hud.weapon_cycle_requested.connect(func():
		if player_actor != null and player_actor.alive:
			player_actor.cycle_item()
			_refresh_hud()
	)
	hud.shop_buy_item.connect(func(item_id: String):
		if player_actor != null and player_actor.buy_item(item_id):
			_refresh_hud()
	)
	hud.shop_buy_ammo.connect(func():
		if player_actor != null and player_actor.buy_ammo():
			_refresh_hud()
	)
	hud.shop_buy_medkit.connect(func():
		if player_actor != null and player_actor.buy_medkit():
			_refresh_hud()
	)
	hud.shop_buy_evolution.connect(func():
		if player_actor != null and player_actor.buy_evolution():
			_refresh_hud()
	)
	hud.rematch_requested.connect(func():
		MatchState.configure_match(MatchState.mode, MatchState.bot_count)
		get_tree().reload_current_scene()
	)
	hud.menu_requested.connect(func():
		NetworkManager.disconnect_game()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)


func _spawn_combatants() -> void:
	var total := MatchState.total_combatants_target()
	var sectors := _build_spawn_positions(total)
	var dirty_all: Array[Vector2i] = []

	for i in range(total):
		var sp: Vector2 = sectors[i]
		for ch in terrain.carve_initial_cavity(sp.x, sp.y, GameConfig.SPAWN_CAVITY_RADIUS):
			dirty_all.append(ch)

		var is_local_player := (i == 0)
		var team := (i % 2) if MatchState.mode == MatchState.GameMode.TEAMS else i
		var name_str := ("WORM_01" if is_local_player else "BOT_%02d" % i)
		if MatchState.mode == MatchState.GameMode.TEAMS:
			name_str = ("P1_%s" % I18n.t("hud_team_green").substr(0, 1)) if is_local_player else ("BOT_%02d" % i)

		var actor := WormActor.new()
		add_child(actor)
		actor.setup(i, name_str, team, is_local_player, not is_local_player, sp, terrain, self)
		actor.terrain_modified.connect(_on_terrain_modified)
		actor.shot_requested.connect(_on_shot_requested)
		actor.died.connect(_on_actor_died)
		actor.notice_emitted.connect(_on_actor_notice)
		actor.stats_changed.connect(func(a: WormActor):
			if a.is_player:
				_refresh_hud()
		)
		actors.append(actor)
		if is_local_player:
			player_actor = actor

	if not dirty_all.is_empty():
		mesh_builder.rebuild_chunks(dirty_all)


func _build_spawn_positions(count: int) -> Array[Vector2]:
	var result: Array[Vector2] = []
	var cx := float(terrain.width) * 0.5
	var cy := float(terrain.height) * 0.5
	var ring_r := minf(float(terrain.width), float(terrain.height)) * 0.30
	for i in range(count):
		if i == 0:
			result.append(Vector2(cx, cy))
		else:
			var angle := (TAU * float(i - 1) / float(maxi(1, count - 1))) + 0.45
			var px := clampf(cx + cos(angle) * ring_r, 18.0, float(terrain.width) - 18.0)
			var py := clampf(cy + sin(angle) * ring_r, 18.0, float(terrain.height) - 18.0)
			result.append(Vector2(px, py))
	return result


func _spawn_initial_crates() -> void:
	var dirty_all: Array[Vector2i] = []
	# Uma caixa relativamente perto do spawn inicial para descoberta satisfatoria
	if player_actor != null:
		var near_pos := player_actor.pos + Vector2(14.5, 0.5)
		near_pos.x = clampf(near_pos.x, 12.0, float(terrain.width) - 12.0)
		for ch in terrain.carve_circle(near_pos.x, near_pos.y, 2.3, 3, false)["dirty_chunks"]:
			dirty_all.append(ch)
		_add_crate(near_pos, "pistol")

	for i in range(GameConfig.INITIAL_CRATE_COUNT - 1):
		var cpos := Vector2(
			_rng.randf_range(12.0, float(terrain.width) - 12.0),
			_rng.randf_range(12.0, float(terrain.height) - 12.0)
		)
		for ch in terrain.carve_circle(cpos.x, cpos.y, 2.1, 3, false)["dirty_chunks"]:
			dirty_all.append(ch)
		var loot: String = WeaponCatalog.CRATE_LOOT_POOL[_rng.randi_range(0, WeaponCatalog.CRATE_LOOT_POOL.size() - 1)]
		_add_crate(cpos, loot)

	if not dirty_all.is_empty():
		mesh_builder.rebuild_chunks(dirty_all)


func _add_crate(cpos: Vector2, loot: String) -> void:
	var crate := SupplyCrate.new()
	add_child(crate)
	crate.setup(cpos, loot)
	crates.append(crate)


func _unhandled_input(event: InputEvent) -> void:
	if match_ended or player_actor == null:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		if ke.keycode == KEY_Q:
			player_actor.cycle_item()
		elif ke.keycode == KEY_B:
			hud.toggle_shop(not hud.is_shop_open())
		elif ke.keycode == KEY_ESCAPE:
			if hud.is_shop_open():
				hud.toggle_shop(false)
			else:
				NetworkManager.disconnect_game()
				get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	elif event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			player_actor.cycle_item()


func _process(delta: float) -> void:
	if match_ended:
		return

	time_left -= delta
	if time_left <= 0.0:
		time_left = 0.0
		_finish_match()
		return

	# Respawn periodico de caixas
	_crate_timer -= delta
	if _crate_timer <= 0.0 and crates.size() < GameConfig.MAX_ACTIVE_CRATES:
		_crate_timer = GameConfig.CRATE_RESPAWN_INTERVAL
		var cpos := Vector2(
			_rng.randf_range(12.0, float(terrain.width) - 12.0),
			_rng.randf_range(12.0, float(terrain.height) - 12.0)
		)
		var res := terrain.carve_circle(cpos.x, cpos.y, 2.1, 3, false)
		mesh_builder.rebuild_chunks(res["dirty_chunks"])
		var loot: String = WeaponCatalog.CRATE_LOOT_POOL[_rng.randi_range(0, WeaponCatalog.CRATE_LOOT_POOL.size() - 1)]
		_add_crate(cpos, loot)

	var crate_positions: Array[Vector2] = []
	for cr in crates:
		crate_positions.append(cr.pos)

	# Passo de atores
	for actor in actors:
		if not actor.alive:
			actor.step_actor(delta, {})
			if actor.respawn_timer <= 0.0:
				var rpos := _find_safe_respawn()
				var dchunks := terrain.carve_initial_cavity(rpos.x, rpos.y, 2.6)
				mesh_builder.rebuild_chunks(dchunks)
				actor.respawn_at(rpos)
			continue

		if actor.is_player:
			var p_in := {} if hud.is_shop_open() else _read_player_input()
			actor.step_actor(delta, p_in)
		else:
			var b_in := actor.compute_bot_input(delta, actors, crate_positions)
			actor.step_actor(delta, b_in)

		_check_crate_pickup(actor)

	# Passo de projeteis
	var pi := projectiles.size() - 1
	while pi >= 0:
		var pr := projectiles[pi]
		if pr.step_projectile(delta, actors):
			projectiles.remove_at(pi)
			pr.queue_free()
		pi -= 1

	# Passo de moedas/pepitas
	var ci := coins.size() - 1
	while ci >= 0:
		var coin := coins[ci]
		var expired := coin.step_coin(delta, terrain)
		var collected := false
		for actor in actors:
			if actor.alive and actor.pos.distance_to(coin.pos) <= 1.15:
				actor.add_coins(coin.value)
				collected = true
				break
		if expired or collected:
			coins.remove_at(ci)
			coin.queue_free()
		ci -= 1

	_update_camera(delta)

	_hud_timer += delta
	if _hud_timer >= 0.08:
		_hud_timer = 0.0
		_refresh_hud()


func _read_player_input() -> Dictionary:
	var ls: Vector2 = hud.left_stick.stick_value
	var rs: Vector2 = hud.right_stick.stick_value

	var move_x: float = ls.x
	var jump: bool = (ls.y > 0.65) or hud.jump_held
	var dig: bool = hud.dig_held
	var hook: bool = hud.hook_held
	var fire: bool = false
	var aim: Vector2 = player_actor.aim_dir

	# Fallback desktop (teclado/mouse)
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		move_x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		move_x += 1.0
	move_x = clampf(move_x, -1.0, 1.0)
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_SPACE):
		jump = true
	if Input.is_key_pressed(KEY_F):
		dig = true
	if Input.is_key_pressed(KEY_E) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		hook = true

	if rs.length() > 0.35:
		aim = rs.normalized()
		fire = true
	elif Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not _mouse_over_ui():
		var m_aim := _mouse_aim_direction()
		if m_aim.length_squared() > 0.01:
			aim = m_aim
		fire = true
	elif ls.length() > 0.25:
		aim = ls.normalized()

	return {
		"move_x": move_x,
		"jump": jump,
		"dig": dig,
		"hook": hook,
		"fire": fire,
		"aim": aim,
	}


func _mouse_over_ui() -> bool:
	return hud.is_shop_open()


func _mouse_aim_direction() -> Vector2:
	if camera == null or player_actor == null:
		return Vector2.RIGHT
	var mouse_pos := get_viewport().get_mouse_position()
	var ray_orig := camera.project_ray_origin(mouse_pos)
	var ray_dir := camera.project_ray_normal(mouse_pos)
	if absf(ray_dir.z) < 0.001:
		return player_actor.aim_dir
	var t := -ray_orig.z / ray_dir.z
	var hit := ray_orig + ray_dir * t
	var delta_v := Vector2(hit.x, hit.y) - player_actor.pos
	if delta_v.length_squared() < 0.04:
		return player_actor.aim_dir
	return delta_v.normalized()


func _check_crate_pickup(actor: WormActor) -> void:
	var i := crates.size() - 1
	while i >= 0:
		var cr := crates[i]
		if cr.pos.distance_to(actor.pos) <= 1.25:
			actor.on_crate_collected(cr.loot_item)
			vfx.spawn_dirt_burst(cr.pos, 8, Color(0.24, 0.92, 1.0))
			crates.remove_at(i)
			cr.queue_free()
		i -= 1


func _on_terrain_modified(dirty_chunks: Array[Vector2i], ore_drops: Array[Dictionary]) -> void:
	mesh_builder.rebuild_chunks(dirty_chunks)
	for drop in ore_drops:
		var dp: Vector2 = drop["pos"]
		var val := int(drop["value"])
		var ore_t := int(drop["ore"])
		_spawn_coin(dp, val, ore_t)


func _spawn_coin(pos: Vector2, value: int, ore_type: int = 0) -> void:
	var c := CoinPickup.new()
	add_child(c)
	c.setup(pos, value, ore_type)
	coins.append(c)


func _on_shot_requested(shooter: WormActor, origin: Vector2, dir: Vector2, item_id: String) -> void:
	var item := WeaponCatalog.get_item(item_id)
	var pellets := int(item.get("pellets", 1))
	var spread := float(item.get("spread", 0.02))
	var speed := float(item.get("projectile_speed", 26.0))
	var dmg := float(item.get("damage", 14.0))
	var blast := float(item.get("blast_radius", 0.0))
	var col: Color = item.get("color", Color(1.0, 0.85, 0.3))

	for i in range(pellets):
		var angle := dir.angle() + _rng.randf_range(-spread, spread)
		var pvel := Vector2(cos(angle), sin(angle)) * speed
		var proj := Projectile.new()
		add_child(proj)
		proj.setup(shooter, origin, pvel, dmg, blast, col, terrain)
		proj.impacted.connect(_on_projectile_impacted)
		projectiles.append(proj)


func _on_projectile_impacted(proj: Projectile, hit_pos: Vector2, hit_actor: WormActor, blast_radius: float, damage: float) -> void:
	if blast_radius > 0.1:
		var dig_power := 3 if blast_radius > 1.5 else 1
		var res := terrain.carve_circle(hit_pos.x, hit_pos.y, blast_radius, dig_power, true)
		_on_terrain_modified(res["dirty_chunks"], res["ore_drops"])
		vfx.spawn_explosion(hit_pos, blast_radius)
		for actor in actors:
			if not actor.alive:
				continue
			var d := actor.pos.distance_to(hit_pos)
			if d <= blast_radius + 0.8:
				var falloff := clampf(1.0 - (d / (blast_radius + 0.9)), 0.25, 1.0)
				actor.take_damage(damage * falloff, proj.shooter)
	else:
		vfx.spawn_dirt_burst(hit_pos, 4, proj.color)
		if hit_actor != null:
			hit_actor.take_damage(damage, proj.shooter)


func apply_melee_hit(attacker: WormActor, center: Vector2, radius: float, damage: float) -> void:
	for actor in actors:
		if not actor.alive or actor == attacker:
			continue
		if MatchState.mode == MatchState.GameMode.TEAMS and actor.team_id == attacker.team_id:
			continue
		if actor.pos.distance_to(center) <= radius:
			actor.take_damage(damage, attacker)


func _on_actor_died(victim: WormActor, killer: WormActor) -> void:
	vfx.spawn_explosion(victim.pos, 1.6)
	var drop_val := _rng.randi_range(GameConfig.COIN_KILL_DROP_MIN, GameConfig.COIN_KILL_DROP_MAX)
	_spawn_coin(victim.pos, drop_val, TerrainData.Ore.GOLD)
	if victim.is_player:
		hud.show_notice(I18n.t("hud_respawning"), GameConfig.RESPAWN_DELAY_SEC, Color(1.0, 0.45, 0.35))
	_check_win_condition(killer)


func _on_actor_notice(actor: WormActor, text_key: String, arg: String) -> void:
	if not actor.is_player:
		return
	var msg := I18n.t(text_key)
	if text_key == "hud_evolved":
		msg = msg % arg
	hud.show_notice(msg, 2.2, Color(0.28, 0.95, 1.0) if text_key != "hud_need_pickaxe" else Color(1.0, 0.72, 0.24))


func _find_safe_respawn() -> Vector2:
	return Vector2(
		_rng.randf_range(16.0, float(terrain.width) - 16.0),
		_rng.randf_range(16.0, float(terrain.height) - 16.0)
	)


func _team_kills(team: int) -> int:
	var total := 0
	for a in actors:
		if a.team_id == team:
			total += a.kills
	return total


func _check_win_condition(_last_killer: WormActor) -> void:
	if MatchState.mode == MatchState.GameMode.TEAMS:
		if _team_kills(0) >= MatchState.kill_limit or _team_kills(1) >= MatchState.kill_limit:
			_finish_match()
	else:
		for a in actors:
			if a.kills >= MatchState.kill_limit:
				_finish_match()
				return


func _finish_match() -> void:
	match_ended = true
	var title := I18n.t("hud_draw")
	var score_str := ""
	if MatchState.mode == MatchState.GameMode.TEAMS:
		var g := _team_kills(0)
		var c := _team_kills(1)
		score_str = "%s %d : %d %s" % [I18n.t("hud_team_green"), g, c, I18n.t("hud_team_coral")]
		if g > c:
			title = I18n.t("hud_victory") if player_actor.team_id == 0 else I18n.t("hud_defeat")
		elif c > g:
			title = I18n.t("hud_victory") if player_actor.team_id == 1 else I18n.t("hud_defeat")
	else:
		var best_kills := -1
		var winner: WormActor = null
		for a in actors:
			if a.kills > best_kills:
				best_kills = a.kills
				winner = a
		score_str = "%s: %d" % [I18n.t("hud_kills"), player_actor.kills]
		if winner != null:
			title = I18n.t("hud_victory") if winner.is_player else I18n.t("hud_defeat")
	hud.show_match_end(title, score_str)


func _update_camera(delta: float) -> void:
	if player_actor == null or camera == null:
		return
	var target := Vector3(player_actor.pos.x + player_actor.aim_dir.x * 1.1, player_actor.pos.y + player_actor.aim_dir.y * 0.45, 17.5)
	if delta >= 1.0:
		camera.global_position = target
	else:
		camera.global_position = camera.global_position.lerp(target, clampf(delta * 6.0, 0.0, 1.0))
	camera.look_at(Vector3(camera.global_position.x, camera.global_position.y, 0.0), Vector3.UP)


func _refresh_hud() -> void:
	if player_actor == null or hud == null:
		return
	var g := _team_kills(0)
	var c := _team_kills(1)
	hud.update_player_hud(player_actor, time_left, g, c)
	var crate_positions: Array[Vector2] = []
	for cr in crates:
		crate_positions.append(cr.pos)
	hud.minimap.update_radar(player_actor.pos, actors, crate_positions, player_actor.team_id)
