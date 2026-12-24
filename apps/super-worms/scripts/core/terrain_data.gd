class_name TerrainData
extends RefCounted

enum Cell {
	AIR = 0,
	DIRT = 1,
	HARD_ROCK = 2,
	BEDROCK = 3,
}

enum Ore {
	NONE = 0,
	COPPER = 1,
	GOLD = 2,
	GEM = 3,
}

var width: int = GameConfig.MAP_WIDTH
var height: int = GameConfig.MAP_HEIGHT
var chunk_size: int = GameConfig.CHUNK_SIZE
var chunks_x: int = 0
var chunks_y: int = 0

var cells: PackedByteArray = PackedByteArray()
var ores: PackedByteArray = PackedByteArray()
var dirt_version: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(w: int = GameConfig.MAP_WIDTH, h: int = GameConfig.MAP_HEIGHT, c_size: int = GameConfig.CHUNK_SIZE) -> void:
	width = w
	height = h
	chunk_size = c_size
	chunks_x = ceili(float(width) / float(chunk_size))
	chunks_y = ceili(float(height) / float(chunk_size))
	cells.resize(width * height)
	ores.resize(width * height)
	cells.fill(Cell.DIRT)
	ores.fill(Ore.NONE)


func generate(world_seed: int) -> void:
	_rng.seed = world_seed
	cells.fill(Cell.DIRT)
	ores.fill(Ore.NONE)

	var noise_rock := FastNoiseLite.new()
	noise_rock.seed = world_seed + 17
	noise_rock.frequency = 0.055
	noise_rock.fractal_octaves = 2

	var noise_ore := FastNoiseLite.new()
	noise_ore.seed = world_seed + 91
	noise_ore.frequency = 0.11
	noise_ore.fractal_octaves = 2

	var border := GameConfig.BORDER_THICKNESS
	for y in range(height):
		for x in range(width):
			var idx := y * width + x
			if x < border or y < border or x >= width - border or y >= height - border:
				cells[idx] = Cell.BEDROCK
				continue

			# Mais pedra dura em bolsões espalhados para dar utilidade à picareta e à bazuca
			var n := noise_rock.get_noise_2d(float(x), float(y))
			var depth_bias := float(height - y) / float(height) * 0.08
			if n + depth_bias > 0.42:
				cells[idx] = Cell.HARD_ROCK

			var on := noise_ore.get_noise_2d(float(x), float(y))
			if cells[idx] == Cell.HARD_ROCK:
				if on > 0.56:
					ores[idx] = Ore.GEM
				elif on > 0.34:
					ores[idx] = Ore.GOLD
			else:
				if on > 0.52:
					ores[idx] = Ore.GOLD
				elif on > 0.30:
					ores[idx] = Ore.COPPER

	dirt_version += 1


func in_bounds(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < width and y < height


func get_cell(x: int, y: int) -> int:
	if not in_bounds(x, y):
		return Cell.BEDROCK
	return cells[y * width + x]


func get_ore(x: int, y: int) -> int:
	if not in_bounds(x, y):
		return Ore.NONE
	return ores[y * width + x]


func set_cell(x: int, y: int, value: int, ore_value: int = Ore.NONE) -> void:
	if not in_bounds(x, y):
		return
	var idx := y * width + x
	cells[idx] = value
	ores[idx] = ore_value


func is_solid(wx: float, wy: float) -> bool:
	var ix := int(floor(wx))
	var iy := int(floor(wy))
	return get_cell(ix, iy) != Cell.AIR


func is_solid_cell(ix: int, iy: int) -> bool:
	return get_cell(ix, iy) != Cell.AIR


## Escava um circulo respeitando dig_power (1=pa, 2=picareta, 3=broca/explosao).
## Retorna { "dug": int, "blocked_rock": int, "coins": int, "dirty_chunks": Array[Vector2i], "ore_drops": Array[Dictionary] }
func carve_circle(cx: float, cy: float, radius: float, dig_power: int, spawn_ore_drops: bool = true) -> Dictionary:
	var min_x := maxi(0, int(floor(cx - radius - 1.0)))
	var max_x := mini(width - 1, int(ceil(cx + radius + 1.0)))
	var min_y := maxi(0, int(floor(cy - radius - 1.0)))
	var max_y := mini(height - 1, int(ceil(cy + radius + 1.0)))
	var r2 := radius * radius

	var dug := 0
	var blocked_rock := 0
	var coins := 0
	var dirty_map: Dictionary = {}
	var ore_drops: Array[Dictionary] = []

	for y in range(min_y, max_y + 1):
		var dy := (float(y) + 0.5) - cy
		for x in range(min_x, max_x + 1):
			var dx := (float(x) + 0.5) - cx
			if dx * dx + dy * dy > r2:
				continue
			var idx := y * width + x
			var c := cells[idx]
			if c == Cell.AIR:
				continue
			if c == Cell.BEDROCK:
				continue
			if c == Cell.HARD_ROCK and dig_power < 2:
				blocked_rock += 1
				continue
			var o := ores[idx]
			cells[idx] = Cell.AIR
			ores[idx] = Ore.NONE
			dug += 1

			var reward := Economy.reward_for_cell(c, o, _rng)
			if reward > 0:
				coins += reward
				if spawn_ore_drops:
					ore_drops.append({
						"pos": Vector2(float(x) + 0.5, float(y) + 0.5),
						"value": reward,
						"ore": o,
					})

			_mark_dirty_chunks(x, y, dirty_map)

	if dug > 0:
		dirt_version += 1

	var dirty_chunks: Array[Vector2i] = []
	for key in dirty_map.keys():
		dirty_chunks.append(key)

	return {
		"dug": dug,
		"blocked_rock": blocked_rock,
		"coins": coins,
		"dirty_chunks": dirty_chunks,
		"ore_drops": ore_drops,
	}


func carve_initial_cavity(cx: float, cy: float, radius: float = GameConfig.SPAWN_CAVITY_RADIUS) -> Array[Vector2i]:
	# Remove tambem qualquer pedra dura perto do spawn para nunca prender o jogador iniciante.
	var res := carve_circle(cx, cy, radius, 3, false)
	# Garante um anel de terra comum ao redor da cavidade inicial.
	var min_x := maxi(GameConfig.BORDER_THICKNESS, int(floor(cx - radius - 2.5)))
	var max_x := mini(width - GameConfig.BORDER_THICKNESS - 1, int(ceil(cx + radius + 2.5)))
	var min_y := maxi(GameConfig.BORDER_THICKNESS, int(floor(cy - radius - 2.5)))
	var max_y := mini(height - GameConfig.BORDER_THICKNESS - 1, int(ceil(cy + radius + 2.5)))
	var dirty_map: Dictionary = {}
	for ch in res["dirty_chunks"]:
		dirty_map[ch] = true
	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			var idx := y * width + x
			if cells[idx] == Cell.HARD_ROCK:
				cells[idx] = Cell.DIRT
				_mark_dirty_chunks(x, y, dirty_map)
	var dirty_chunks: Array[Vector2i] = []
	for key in dirty_map.keys():
		dirty_chunks.append(key)
	return dirty_chunks


func _mark_dirty_chunks(x: int, y: int, dirty_map: Dictionary) -> void:
	var cx := int(floor(float(x) / float(chunk_size)))
	var cy := int(floor(float(y) / float(chunk_size)))
	dirty_map[Vector2i(cx, cy)] = true
	# Se tocar borda do chunk, atualiza vizinhos para evitar costura no Marching Squares.
	var lx := x % chunk_size
	var ly := y % chunk_size
	if lx == 0 and cx > 0:
		dirty_map[Vector2i(cx - 1, cy)] = true
	if lx == chunk_size - 1 and cx < chunks_x - 1:
		dirty_map[Vector2i(cx + 1, cy)] = true
	if ly == 0 and cy > 0:
		dirty_map[Vector2i(cx, cy - 1)] = true
	if ly == chunk_size - 1 and cy < chunks_y - 1:
		dirty_map[Vector2i(cx, cy + 1)] = true


## Raycast 2D simples (DDA / passos curtos) para balistica e corda ninja.
func raycast_2d(origin: Vector2, direction: Vector2, max_dist: float, step: float = 0.22) -> Dictionary:
	var dir := direction.normalized()
	if dir.length_squared() < 0.001:
		return {"hit": false}
	var dist := 0.0
	while dist <= max_dist:
		var p := origin + dir * dist
		var ix := int(floor(p.x))
		var iy := int(floor(p.y))
		var cell := get_cell(ix, iy)
		if cell != Cell.AIR:
			return {
				"hit": true,
				"position": p,
				"cell_pos": Vector2i(ix, iy),
				"cell": cell,
				"distance": dist,
			}
		dist += step
	return {"hit": false}
