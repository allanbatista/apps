extends SceneTree

## Suite deterministica headless para validar o nucleo de Super Worms.

var _passed: int = 0
var _failed: int = 0


func _assert_true(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] ", msg)
	else:
		_failed += 1
		push_error("[FAIL] " + msg)


func _init() -> void:
	print("=== Super Worms Core Tests ===")
	_test_map_dimensions()
	_test_shovel_vs_hard_rock()
	_test_economy_and_evolution()
	_test_i18n_locales()
	_test_raycast_and_cavity()
	_test_team_mode_target()
	print("=== Result: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_map_dimensions() -> void:
	var t := TerrainData.new(GameConfig.MAP_WIDTH, GameConfig.MAP_HEIGHT, GameConfig.CHUNK_SIZE)
	t.generate(4242)
	_assert_true(t.width == 200 and t.height == 200, "Mapa deve ter 200x200 (personagem=1.0)")
	_assert_true(t.chunks_x == 8 and t.chunks_y == 8, "Chunks 25x25 devem formar grade 8x8")
	_assert_true(t.get_cell(0, 0) == TerrainData.Cell.BEDROCK, "Borda deve ser BEDROCK indestrutivel")
	_assert_true(t.get_cell(100, 100) != TerrainData.Cell.AIR, "Interior do mapa comeca preenchido")


func _test_shovel_vs_hard_rock() -> void:
	var t := TerrainData.new(40, 40, 20)
	t.set_cell(20, 20, TerrainData.Cell.DIRT, TerrainData.Ore.NONE)
	t.set_cell(25, 25, TerrainData.Cell.HARD_ROCK, TerrainData.Ore.GOLD)

	var shovel_on_dirt := t.carve_circle(20.5, 20.5, 0.9, 1, false)
	_assert_true(int(shovel_on_dirt["dug"]) >= 1, "Pa escava terra comum")
	_assert_true(t.get_cell(20, 20) == TerrainData.Cell.AIR, "Celula de terra vira AIR apos escavacao")

	var shovel_on_rock := t.carve_circle(25.5, 25.5, 0.8, 1, false)
	_assert_true(int(shovel_on_rock["blocked_rock"]) >= 1, "Pa e bloqueada por pedra dura")
	_assert_true(t.get_cell(25, 25) == TerrainData.Cell.HARD_ROCK, "Pedra dura permanece intacta contra a pa")

	var pick_on_rock := t.carve_circle(25.5, 25.5, 0.8, 2, false)
	_assert_true(int(pick_on_rock["dug"]) >= 1, "Picareta quebra pedra dura")
	_assert_true(int(pick_on_rock["coins"]) >= GameConfig.COIN_ORE_GOLD, "Ouro em pedra dura concede recompensa")
	_assert_true(t.get_cell(25, 25) == TerrainData.Cell.AIR, "Pedra dura vira AIR apos picareta")


func _test_economy_and_evolution() -> void:
	var owned: Array = ["shovel"]
	_assert_true(not Economy.can_buy_item(20, owned, "pickaxe"), "Nao compra picareta com moedas insuficientes")
	_assert_true(Economy.can_buy_item(40, owned, "pickaxe"), "Compra picareta com 40 moedas")
	owned.append("pickaxe")
	_assert_true(not Economy.can_buy_item(100, owned, "pickaxe"), "Nao permite recomprar item ja obtido")

	_assert_true(Economy.next_evolution_stage(1, 1, 0) == 1, "1 caixa nao evolui para Combatant")
	_assert_true(Economy.next_evolution_stage(1, 2, 0) == 2, "2 caixas evoluem para Combatant")
	_assert_true(Economy.next_evolution_stage(2, 4, 2) == 3, "4 caixas e 2 abates evoluem para Veteran")
	_assert_true(Economy.can_buy_evolution(90, 1), "90 moedas permitem comprar Combatant")
	_assert_true(not Economy.can_buy_evolution(150, 2), "150 moedas nao bastam para Veteran")
	_assert_true(Economy.can_buy_evolution(200, 2), "200 moedas permitem comprar Veteran")


func _test_i18n_locales() -> void:
	var i18n := I18nAutoload.new()
	for loc in ["pt_BR", "en_US", "es"]:
		i18n.set_locale(loc)
		_assert_true(i18n.current_locale == loc, "Locale ativo: " + loc)
		_assert_true(i18n.t("btn_play") != "btn_play", "Chave btn_play traduzida em " + loc)
		_assert_true(i18n.t("item_shovel") != "item_shovel", "Chave item_shovel traduzida em " + loc)
		_assert_true(i18n.t("item_pickaxe") != "item_pickaxe", "Chave item_pickaxe traduzida em " + loc)
	i18n.free()


func _test_raycast_and_cavity() -> void:
	var t := TerrainData.new(60, 60, 20)
	t.generate(99)
	t.carve_initial_cavity(30.0, 30.0, 3.2)
	_assert_true(not t.is_solid(30.0, 30.0), "Centro da cavidade inicial e vazio")
	var hit := t.raycast_2d(Vector2(30.0, 30.0), Vector2.UP, 10.0)
	_assert_true(bool(hit.get("hit", false)), "Raycast da corda ninja encontra teto solido")
	_assert_true(float(hit["distance"]) >= 2.5 and float(hit["distance"]) <= 4.5, "Teto da cavidade inicial na distancia correta")


func _test_team_mode_target() -> void:
	var ms := MatchStateAutoload.new()
	ms.configure_match(MatchStateAutoload.GameMode.TEAMS, 3, 123)
	_assert_true(ms.total_combatants_target() == 4, "Modo equipes gera times completos (2v2)")
	ms.configure_match(MatchStateAutoload.GameMode.SOLO_BOTS, 3, 123)
	_assert_true(ms.total_combatants_target() == 4, "Modo solo vs 3 bots gera 4 combatentes")
	ms.free()
