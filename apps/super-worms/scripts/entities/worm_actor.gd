class_name WormActor
extends Node3D

signal terrain_modified(dirty_chunks: Array[Vector2i], ore_drops: Array[Dictionary])
signal shot_requested(shooter: WormActor, origin: Vector2, dir: Vector2, item_id: String)
signal died(victim: WormActor, killer: WormActor)
signal notice_emitted(actor: WormActor, text_key: String, arg: String)
signal stats_changed(actor: WormActor)

var actor_id: int = 0
var display_name: String = "WORM_01"
var team_id: int = 0
var is_player: bool = false
var is_bot: bool = false
var peer_id: int = 1

var pos: Vector2 = Vector2.ZERO
var vel: Vector2 = Vector2.ZERO
var aim_dir: Vector2 = Vector2.RIGHT
var on_ground: bool = false
var coyote_timer: float = 0.0

var hp: float = 100.0
var max_hp: float = 100.0
var shield: float = 0.0
var max_shield: float = 0.0
var alive: bool = true
var respawn_timer: float = 0.0

var coins: int = 0
var kills: int = 0
var deaths: int = 0
var crates_collected: int = 0
var stage: int = 1
var owned_items: Array[String] = ["shovel"]
var equipped_item: String = "shovel"
var ammo_mag: Dictionary = {}
var ammo_reserve: Dictionary = {}

var hook_active: bool = false
var hook_anchor: Vector2 = Vector2.ZERO
var hook_length: float = 0.0

var _action_cooldown: float = 0.0
var _swing_phase: float = 0.0
var _bot_decision_timer: float = 0.0
var _bot_target_pos: Vector2 = Vector2.ZERO
var _bot_move_x: float = 0.0
var _bot_jump: bool = false
var _bot_dig: bool = false
var _bot_hook: bool = false
var _bot_fire: bool = false
var _warn_cooldown: float = 0.0

var terrain: TerrainData
var visual: WormVisual
var arena_ref: Node


func setup(p_id: int, p_name: String, p_team: int, p_is_player: bool, p_is_bot: bool, spawn_pos: Vector2, p_terrain: TerrainData, p_arena: Node) -> void:
	actor_id = p_id
	display_name = p_name
	team_id = p_team
	is_player = p_is_player
	is_bot = p_is_bot
	terrain = p_terrain
	arena_ref = p_arena
	pos = spawn_pos
	global_position = Vector3(pos.x, pos.y, 0.0)

	visual = WormVisual.new()
	add_child(visual)
	var col: Color = GameConfig.TEAM_COLORS.get(team_id % 4, Color(0.32, 0.85, 0.42))
	visual.setup(display_name, col)
	_apply_stage_stats(1, true)
	visual.set_equipped_item(equipped_item)


func _apply_stage_stats(new_stage: int, heal_full: bool = false) -> void:
	stage = clampi(new_stage, 1, 3)
	var sd := WeaponCatalog.get_stage_data(stage)
	max_hp = float(sd["max_hp"])
	max_shield = float(sd["max_shield"])
	if heal_full:
		hp = max_hp
		shield = max_shield
	else:
		hp = minf(hp + 30.0, max_hp)
		shield = max_shield
	if visual != null:
		visual.set_stage(stage)
	stats_changed.emit(self)


func grant_item(item_id: String, add_ammo_if_owned: bool = true) -> void:
	if not WeaponCatalog.ITEMS.has(item_id):
		return
	var data := WeaponCatalog.get_item(item_id)
	if not owned_items.has(item_id):
		owned_items.append(item_id)
		if WeaponCatalog.is_weapon(item_id):
			ammo_mag[item_id] = int(data["mag_size"])
			ammo_reserve[item_id] = int(data["reserve_ammo"])
	elif add_ammo_if_owned and WeaponCatalog.is_weapon(item_id):
		ammo_reserve[item_id] = int(ammo_reserve.get(item_id, 0)) + int(data["mag_size"])
	equip_item(item_id)
	stats_changed.emit(self)


func equip_item(item_id: String) -> void:
	if not owned_items.has(item_id):
		return
	equipped_item = item_id
	if visual != null:
		visual.set_equipped_item(equipped_item)
	stats_changed.emit(self)


func cycle_item() -> void:
	if owned_items.is_empty():
		return
	var idx := owned_items.find(equipped_item)
	var next_idx := (idx + 1) % owned_items.size()
	equip_item(owned_items[next_idx])


func best_dig_tool() -> String:
	if owned_items.has("drill"):
		return "drill"
	if owned_items.has("pickaxe"):
		return "pickaxe"
	return "shovel"


func add_coins(amount: int) -> void:
	if amount <= 0:
		return
	coins += amount
	stats_changed.emit(self)


func on_crate_collected(loot_item: String) -> void:
	crates_collected += 1
	add_coins(GameConfig.COIN_CRATE_BONUS)
	grant_item(loot_item, true)
	notice_emitted.emit(self, "hud_crate_found", loot_item)
	_check_auto_evolution()


func _check_auto_evolution() -> void:
	var next_stage := Economy.next_evolution_stage(stage, crates_collected, kills)
	if next_stage > stage:
		_apply_stage_stats(next_stage, false)
		var name_key := str(WeaponCatalog.get_stage_data(stage)["name_key"])
		notice_emitted.emit(self, "hud_evolved", I18n.t(name_key))


func buy_item(item_id: String) -> bool:
	if not Economy.can_buy_item(coins, owned_items, item_id):
		return false
	var cost := int(WeaponCatalog.ITEMS[item_id]["cost"])
	coins -= cost
	grant_item(item_id, true)
	stats_changed.emit(self)
	return true


func buy_ammo() -> bool:
	if not WeaponCatalog.is_weapon(equipped_item):
		return false
	if coins < GameConfig.SHOP_COST_AMMO:
		return false
	var data := WeaponCatalog.get_item(equipped_item)
	coins -= GameConfig.SHOP_COST_AMMO
	ammo_mag[equipped_item] = int(data["mag_size"])
	ammo_reserve[equipped_item] = int(ammo_reserve.get(equipped_item, 0)) + int(data["mag_size"])
	stats_changed.emit(self)
	return true


func buy_medkit() -> bool:
	if coins < GameConfig.SHOP_COST_MEDKIT or hp >= max_hp:
		return false
	coins -= GameConfig.SHOP_COST_MEDKIT
	hp = minf(hp + GameConfig.SHOP_MEDKIT_HEAL, max_hp)
	stats_changed.emit(self)
	return true


func buy_evolution() -> bool:
	if not Economy.can_buy_evolution(coins, stage):
		return false
	var next_data := WeaponCatalog.get_stage_data(stage + 1)
	coins -= int(next_data["coin_cost"])
	_apply_stage_stats(stage + 1, false)
	notice_emitted.emit(self, "hud_evolved", I18n.t(str(next_data["name_key"])))
	return true


func step_actor(delta: float, input_state: Dictionary) -> void:
	if not alive:
		respawn_timer -= delta
		if visual != null:
			visual.update_visuals(delta, 0.0, aim_dir, 0.0, 0.0, 0.0, false)
		return

	_action_cooldown = maxf(0.0, _action_cooldown - delta)
	_swing_phase = maxf(0.0, _swing_phase - delta * 4.5)
	_warn_cooldown = maxf(0.0, _warn_cooldown - delta)

	var move_x := float(input_state.get("move_x", 0.0))
	var jump_pressed := bool(input_state.get("jump", false))
	var dig_pressed := bool(input_state.get("dig", false))
	var hook_pressed := bool(input_state.get("hook", false))
	var fire_pressed := bool(input_state.get("fire", false))
	var in_aim: Vector2 = input_state.get("aim", aim_dir)
	if in_aim.length_squared() > 0.04:
		aim_dir = in_aim.normalized()

	var sd := WeaponCatalog.get_stage_data(stage)
	var speed_mult := float(sd["speed_mult"])

	# Movimento horizontal
	var target_vx := move_x * GameConfig.MOVE_SPEED * speed_mult
	var accel := 42.0 if on_ground else (18.0 if not hook_active else 12.0)
	vel.x = move_toward(vel.x, target_vx, accel * delta)

	# Gravidade e coyote time
	if on_ground:
		coyote_timer = GameConfig.COYOTE_TIME
	else:
		coyote_timer = maxf(0.0, coyote_timer - delta)

	if jump_pressed and coyote_timer > 0.0:
		vel.y = GameConfig.JUMP_SPEED
		on_ground = false
		coyote_timer = 0.0

	vel.y -= GameConfig.GRAVITY * delta

	# Corda ninja (Grappling Hook)
	if hook_pressed:
		if not hook_active:
			_try_attach_hook()
		if hook_active:
			_apply_hook_physics(delta)
	else:
		hook_active = false

	_move_and_collide_2d(delta)

	# Escavacao explicita (botao DIG) usa sempre a melhor ferramenta possuida
	if dig_pressed and _action_cooldown <= 0.0:
		perform_dig(best_dig_tool())

	# Disparo / acao do stick direito
	if fire_pressed and _action_cooldown <= 0.0:
		if WeaponCatalog.is_dig_tool(equipped_item):
			perform_dig(equipped_item)
		else:
			_perform_fire()

	global_position = Vector3(pos.x, pos.y, 0.0)
	if visual != null:
		var sh_ratio := (shield / max_shield) if max_shield > 0.0 else 0.0
		visual.update_visuals(delta, vel.x, aim_dir, hp / max_hp, sh_ratio, _swing_phase, alive)
		visual.set_hook_state(hook_active, Vector3(hook_anchor.x, hook_anchor.y, 0.12))


func _try_attach_hook() -> void:
	var hit := terrain.raycast_2d(pos + Vector2(0.0, 0.15), aim_dir, GameConfig.GRAPPLE_MAX_LENGTH)
	if bool(hit.get("hit", false)):
		hook_active = true
		hook_anchor = hit["position"]
		hook_length = maxf(1.2, pos.distance_to(hook_anchor))


func _apply_hook_physics(delta: float) -> void:
	var to_anchor := hook_anchor - pos
	var dist := to_anchor.length()
	if dist < 0.8:
		return
	var dir := to_anchor / dist
	# Tracao continua + restricao pendular
	vel += dir * GameConfig.GRAPPLE_PULL_ACCEL * delta
	hook_length = maxf(1.3, hook_length - GameConfig.GRAPPLE_REEL_SPEED * delta)
	if dist > hook_length:
		var radial := vel.dot(dir)
		if radial < 0.0:
			vel -= dir * radial


func _move_and_collide_2d(delta: float) -> void:
	var r := GameConfig.CHARACTER_RADIUS

	# Eixo X
	var next_x := pos.x + vel.x * delta
	if _collides_at(next_x, pos.y, r):
		# Tenta subir pequeno degrau para tuneis suaves
		if not _collides_at(next_x, pos.y + GameConfig.MAX_STEP_HEIGHT, r):
			pos.x = next_x
			pos.y += GameConfig.MAX_STEP_HEIGHT * 0.65
		else:
			vel.x = 0.0
	else:
		pos.x = next_x

	# Eixo Y
	var next_y := pos.y + vel.y * delta
	on_ground = false
	if _collides_at(pos.x, next_y, r):
		if vel.y < 0.0:
			on_ground = true
		vel.y = 0.0
	else:
		pos.y = next_y

	# Limite de seguranca
	pos.x = clampf(pos.x, float(GameConfig.BORDER_THICKNESS) + 0.6, float(terrain.width - GameConfig.BORDER_THICKNESS) - 0.6)
	pos.y = clampf(pos.y, float(GameConfig.BORDER_THICKNESS) + 0.6, float(terrain.height - GameConfig.BORDER_THICKNESS) - 0.6)


func _collides_at(cx: float, cy: float, r: float) -> bool:
	var samples: Array[Vector2] = [
		Vector2(-r, -r), Vector2(r, -r),
		Vector2(-r, 0.0), Vector2(r, 0.0),
		Vector2(-r, r), Vector2(r, r),
		Vector2(0.0, -r), Vector2(0.0, r),
	]
	for s in samples:
		if terrain.is_solid(cx + s.x, cy + s.y):
			return true
	return false


func perform_dig(tool_id: String) -> Dictionary:
	var item := WeaponCatalog.get_item(tool_id)
	var dig_center := pos + aim_dir.normalized() * 1.15
	var radius := float(item.get("dig_radius", 1.35))
	var power := int(item.get("dig_power", 1))
	var res := terrain.carve_circle(dig_center.x, dig_center.y, radius, power, true)

	_action_cooldown = float(item.get("dig_cooldown", 0.24))
	_swing_phase = 1.0

	if int(res["dug"]) > 0:
		terrain_modified.emit(res["dirty_chunks"], res["ore_drops"])
	elif int(res["blocked_rock"]) > 0 and _warn_cooldown <= 0.0:
		_warn_cooldown = 1.4
		notice_emitted.emit(self, "hud_need_pickaxe", "")

	# Tambem permite dano corpo a corpo se inimigo estiver no alcance
	if arena_ref != null and arena_ref.has_method("apply_melee_hit"):
		arena_ref.apply_melee_hit(self, dig_center, radius + 0.25, float(item.get("damage", 14.0)))

	return res


func _perform_fire() -> void:
	var item := WeaponCatalog.get_item(equipped_item)
	var mag := int(ammo_mag.get(equipped_item, 0))
	if mag <= 0:
		var reserve := int(ammo_reserve.get(equipped_item, 0))
		if reserve > 0:
			var reload_amt := mini(reserve, int(item["mag_size"]))
			ammo_mag[equipped_item] = reload_amt
			ammo_reserve[equipped_item] = reserve - reload_amt
			mag = reload_amt
			_action_cooldown = 0.45
			stats_changed.emit(self)
			return
		# Sem municao: volta para a melhor ferramenta
		equip_item(best_dig_tool())
		return

	ammo_mag[equipped_item] = mag - 1
	var sd := WeaponCatalog.get_stage_data(stage)
	_action_cooldown = float(item["fire_cooldown"]) / float(sd["fire_rate_mult"])
	_swing_phase = 0.65
	var muzzle := pos + aim_dir.normalized() * 0.72 + Vector2(0.0, 0.06)
	shot_requested.emit(self, muzzle, aim_dir.normalized(), equipped_item)
	stats_changed.emit(self)


func take_damage(amount: float, attacker: WormActor) -> void:
	if not alive or amount <= 0.0:
		return
	var remaining := amount
	if shield > 0.0:
		var absorbed := minf(shield, remaining)
		shield -= absorbed
		remaining -= absorbed
	hp -= remaining
	stats_changed.emit(self)
	if hp <= 0.0:
		hp = 0.0
		alive = false
		hook_active = false
		deaths += 1
		respawn_timer = GameConfig.RESPAWN_DELAY_SEC
		if attacker != null and attacker != self and not _is_same_team(attacker):
			attacker.kills += 1
			attacker.add_coins(GameConfig.COIN_KILL_REWARD)
			attacker._check_auto_evolution()
		died.emit(self, attacker)


func respawn_at(new_pos: Vector2) -> void:
	pos = new_pos
	vel = Vector2.ZERO
	hook_active = false
	alive = true
	hp = max_hp
	shield = max_shield
	global_position = Vector3(pos.x, pos.y, 0.0)
	stats_changed.emit(self)


func _is_same_team(other: WormActor) -> bool:
	return MatchState.mode == MatchState.GameMode.TEAMS and other.team_id == team_id


func compute_bot_input(delta: float, enemies: Array[WormActor], crates: Array[Vector2]) -> Dictionary:
	_bot_decision_timer -= delta
	if _bot_decision_timer <= 0.0:
		_bot_decision_timer = randf_range(0.35, 0.75)

		# Compra automatica se tiver moedas suficientes
		if coins >= 35 and not owned_items.has("pickaxe"):
			buy_item("pickaxe")
		elif coins >= 30 and not owned_items.has("pistol"):
			buy_item("pistol")
		elif coins >= 75 and not owned_items.has("plasma_rifle"):
			buy_item("plasma_rifle")
		elif Economy.can_buy_evolution(coins, stage):
			buy_evolution()
		elif hp < max_hp * 0.45:
			buy_medkit()

		var nearest_enemy: WormActor = null
		var best_enemy_dist := 9999.0
		for e in enemies:
			if not e.alive or e == self or _is_same_team(e):
				continue
			var d := pos.distance_to(e.pos)
			if d < best_enemy_dist:
				best_enemy_dist = d
				nearest_enemy = e

		var nearest_crate := Vector2(-1, -1)
		var best_crate_dist := 9999.0
		for cpos in crates:
			var d := pos.distance_to(cpos)
			if d < best_crate_dist:
				best_crate_dist = d
				nearest_crate = cpos

		var has_gun := owned_items.has("plasma_rifle") or owned_items.has("launcher") or owned_items.has("shotgun") or owned_items.has("pistol")
		if has_gun and nearest_enemy != null and best_enemy_dist < 28.0:
			_bot_target_pos = nearest_enemy.pos
			var los := terrain.raycast_2d(pos, (nearest_enemy.pos - pos).normalized(), best_enemy_dist)
			var clear_line := (not bool(los.get("hit", false))) or float(los.get("distance", 0.0)) >= best_enemy_dist - 1.0
			_bot_fire = clear_line
			_bot_dig = not clear_line
			if clear_line and WeaponCatalog.is_dig_tool(equipped_item):
				for w in ["launcher", "plasma_rifle", "shotgun", "pistol"]:
					if owned_items.has(w):
						equip_item(w)
						break
		elif nearest_crate.x >= 0.0:
			_bot_target_pos = nearest_crate
			_bot_fire = false
			_bot_dig = true
		elif nearest_enemy != null:
			_bot_target_pos = nearest_enemy.pos
			_bot_fire = false
			_bot_dig = true
		else:
			_bot_target_pos = pos + Vector2(randf_range(-10.0, 10.0), randf_range(-8.0, 8.0))
			_bot_fire = false
			_bot_dig = true

		var dir := (_bot_target_pos - pos)
		if dir.length_squared() > 0.1:
			aim_dir = dir.normalized()
		_bot_move_x = signf(dir.x) if absf(dir.x) > 0.6 else 0.0
		_bot_jump = dir.y > 1.8 and on_ground
		_bot_hook = dir.y > 4.5 and not on_ground and randf() < 0.35

	return {
		"move_x": _bot_move_x,
		"jump": _bot_jump,
		"dig": _bot_dig,
		"hook": _bot_hook,
		"fire": _bot_fire,
		"aim": aim_dir,
	}
