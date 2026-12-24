class_name MinimapView
extends Control

## Radar/minimapa quadrado no canto superior direito com grade azulada,
## tuneis escavados em tempo real, caixas ciano, aliados e inimigos.

var terrain: TerrainData
var _map_image: Image
var _map_texture: ImageTexture
var _last_dirt_version: int = -1
var _player_pos: Vector2 = Vector2.ZERO
var _actors_data: Array[Dictionary] = []
var _crates_data: Array[Vector2] = []


func setup(p_terrain: TerrainData) -> void:
	terrain = p_terrain
	_map_image = Image.create(terrain.width, terrain.height, false, Image.FORMAT_RGBA8)
	_map_texture = ImageTexture.create_from_image(_map_image)
	_last_dirt_version = -1
	refresh_terrain()


func update_radar(player_pos: Vector2, actors: Array[WormActor], crates: Array[Vector2], player_team: int) -> void:
	_player_pos = player_pos
	_crates_data = crates
	_actors_data.clear()
	for a in actors:
		if not a.alive:
			continue
		var is_ally := (a.is_player) or (MatchState.mode == MatchState.GameMode.TEAMS and a.team_id == player_team)
		_actors_data.append({
			"pos": a.pos,
			"is_player": a.is_player,
			"is_ally": is_ally,
			"color": GameConfig.TEAM_COLORS.get(a.team_id % 4, Color(1, 0.4, 0.3)),
		})
	if terrain != null and terrain.dirt_version != _last_dirt_version:
		refresh_terrain()
	queue_redraw()


func refresh_terrain() -> void:
	if terrain == null or _map_image == null:
		return
	_last_dirt_version = terrain.dirt_version
	var col_air := Color(0.28, 0.20, 0.14, 0.92)
	var col_dirt := Color(0.05, 0.10, 0.14, 0.88)
	var col_rock := Color(0.16, 0.22, 0.28, 0.94)
	var col_ore := Color(0.68, 0.56, 0.22, 0.95)
	var col_gem := Color(0.20, 0.88, 1.0, 0.96)
	for y in range(terrain.height):
		var img_y := terrain.height - 1 - y
		for x in range(terrain.width):
			var c := terrain.get_cell(x, y)
			if c == TerrainData.Cell.AIR:
				_map_image.set_pixel(x, img_y, col_air)
			else:
				var ore := terrain.get_ore(x, y)
				if ore == TerrainData.Ore.GEM:
					_map_image.set_pixel(x, img_y, col_gem)
				elif ore == TerrainData.Ore.GOLD:
					_map_image.set_pixel(x, img_y, col_ore)
				elif c == TerrainData.Cell.HARD_ROCK or c == TerrainData.Cell.BEDROCK:
					_map_image.set_pixel(x, img_y, col_rock)
				else:
					_map_image.set_pixel(x, img_y, col_dirt)
	_map_texture.update(_map_image)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Color(0.04, 0.09, 0.13, 0.88))
	if _map_texture != null:
		draw_texture_rect(_map_texture, r.grow(-2.0), false)

	# Grade azulada sutil (como nas artes de referencia)
	var grid_col := Color(0.36, 0.64, 0.82, 0.18)
	for i in range(1, 5):
		var gx := size.x * float(i) / 5.0
		var gy := size.y * float(i) / 5.0
		draw_line(Vector2(gx, 0.0), Vector2(gx, size.y), grid_col, 1.0)
		draw_line(Vector2(0.0, gy), Vector2(size.x, gy), grid_col, 1.0)

	if terrain == null:
		return

	var sx := size.x / float(terrain.width)
	var sy := size.y / float(terrain.height)

	# Caixas ciano
	for cp in _crates_data:
		var px := Vector2(cp.x * sx, (float(terrain.height) - cp.y) * sy)
		draw_rect(Rect2(px - Vector2(2.5, 2.5), Vector2(5, 5)), Color(0.22, 0.94, 1.0))

	# Jogadores e bots
	for ad in _actors_data:
		var p: Vector2 = ad["pos"]
		var px := Vector2(p.x * sx, (float(terrain.height) - p.y) * sy)
		if bool(ad["is_player"]):
			draw_circle(px, 4.5, Color(1.0, 0.98, 0.88))
			draw_arc(px, 7.0, 0.0, TAU, 16, Color(0.36, 0.96, 0.56, 0.78), 1.4)
		else:
			var col: Color = ad["color"]
			draw_circle(px, 3.2, col)

	draw_rect(r, Color(0.42, 0.70, 0.86, 0.62), false, 1.8)
