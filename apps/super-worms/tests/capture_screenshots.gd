extends Node

## Helper para capturar screenshots reais do jogo em execucao (via xvfb-run).
## Executar com: res://tests/capture.tscn -- --capture-dir=/caminho/tmp

var _capture_dir: String = ""
var _tree: SceneTree


func _ready() -> void:
	_tree = get_tree()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-dir="):
			_capture_dir = arg.trim_prefix("--capture-dir=")
	if _capture_dir.is_empty():
		_capture_dir = "/tmp/super-worms-captures"
	DirAccess.make_dir_recursive_absolute(_capture_dir)
	call_deferred("_run_captures")


func _swap_scene(scene_path: String, current: Node) -> Node:
	if current != null:
		current.queue_free()
		await _wait_frames(2)
	var packed: PackedScene = load(scene_path)
	var inst := packed.instantiate()
	_tree.root.add_child(inst)
	return inst


func _run_captures() -> void:
	var active: Node = null
	# 1. Menu principal
	active = await _swap_scene("res://scenes/main_menu.tscn", active)
	await _wait_frames(8)
	await _save("01_menu.png")

	# 2. Inicio da partida (cavidade circular isolada, apenas pa)
	MatchState.configure_match(MatchStateAutoload.GameMode.TEAMS, 3, 1337)
	active = await _swap_scene("res://scenes/arena.tscn", active)
	await _wait_frames(12)
	await _save("02_start_cavity.png")

	# 3. Tunel escavado + descoberta de caixa ciano + moedas
	if active != null and active.get("player_actor") != null:
		var p: WormActor = active.player_actor
		var t: TerrainData = active.terrain
		var mb: TerrainMeshBuilder = active.mesh_builder
		var dirty: Array[Vector2i] = []
		for i in range(1, 13):
			var r := t.carve_circle(p.pos.x + float(i) * 1.1, p.pos.y + sin(float(i) * 0.4) * 0.4, 1.95, 3, false)
			for ch in r["dirty_chunks"]:
				dirty.append(ch)
		p.pos += Vector2(8.8, 0.2)
		p.global_position = Vector3(p.pos.x, p.pos.y, 0.0)
		p.aim_dir = Vector2.RIGHT
		p.add_coins(45)
		mb.rebuild_chunks(dirty)
		active.call("_update_camera", 1.0)
		active.call("_refresh_hud")
		await _wait_frames(10)
		await _save("03_tunnel_crate.png")

		# 4. Combate avancado: Veteran + corda ninja + rifle de plasma + explosao + inimigo
		p.grant_item("pickaxe", false)
		p.grant_item("plasma_rifle", false)
		p._apply_stage_stats(3, true)
		p.kills = 4
		p.add_coins(140)
		p.hook_active = true
		p.hook_anchor = p.pos + Vector2(-2.2, 2.5)
		p.aim_dir = Vector2(1.0, -0.05).normalized()

		var d2: Array[Vector2i] = []
		var rr := t.carve_circle(p.pos.x + 7.5, p.pos.y, 3.2, 3, false)
		for ch in rr["dirty_chunks"]:
			d2.append(ch)
		var rr2 := t.carve_circle(p.pos.x - 1.5, p.pos.y + 1.4, 2.6, 3, false)
		for ch in rr2["dirty_chunks"]:
			d2.append(ch)
		mb.rebuild_chunks(d2)

		var actors_arr: Array = active.actors
		if actors_arr.size() > 1:
			var enemy: WormActor = actors_arr[1]
			enemy.pos = p.pos + Vector2(8.0, 0.0)
			enemy.aim_dir = Vector2.LEFT
			enemy.grant_item("plasma_rifle", false)
			enemy._apply_stage_stats(2, true)
			enemy.global_position = Vector3(enemy.pos.x, enemy.pos.y, 0.0)

		var vfx: VFXManager = active.vfx
		vfx.spawn_explosion(p.pos + Vector2(4.2, -0.3), 2.5)
		active.call("_update_camera", 1.0)
		active.call("_refresh_hud")
		await _wait_frames(8)
		await _save("04_combat_late.png")

	print("Capturas salvas em: ", _capture_dir)
	_tree.quit(0)


func _wait_frames(n: int) -> void:
	for i in range(n):
		await _tree.process_frame


func _save(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img := _tree.root.get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(_capture_dir.path_join(filename))
		print("[CAPTURE] ", filename, " ", img.get_width(), "x", img.get_height())
