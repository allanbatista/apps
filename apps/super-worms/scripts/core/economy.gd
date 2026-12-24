class_name Economy
extends RefCounted


static func reward_for_cell(cell: int, ore: int, rng: RandomNumberGenerator) -> int:
	if ore == TerrainData.Ore.GEM:
		return GameConfig.COIN_ORE_GEM
	if ore == TerrainData.Ore.GOLD:
		return GameConfig.COIN_ORE_GOLD
	if ore == TerrainData.Ore.COPPER:
		return GameConfig.COIN_ORE_COPPER
	if cell == TerrainData.Cell.HARD_ROCK:
		return GameConfig.COIN_HARD_ROCK
	if cell == TerrainData.Cell.DIRT and rng.randf() < GameConfig.COIN_DIRT_NUGGET_CHANCE:
		return rng.randi_range(GameConfig.COIN_DIRT_NUGGET_MIN, GameConfig.COIN_DIRT_NUGGET_MAX)
	return 0


static func can_buy_item(coins: int, owned_items: Array, item_id: String) -> bool:
	if not WeaponCatalog.ITEMS.has(item_id):
		return false
	if owned_items.has(item_id):
		return false
	var cost := int(WeaponCatalog.ITEMS[item_id].get("cost", 0))
	return coins >= cost


static func next_evolution_stage(current_stage: int, crates_collected: int, kills: int) -> int:
	if current_stage < 2:
		var s2 := WeaponCatalog.get_stage_data(2)
		if crates_collected >= int(s2["crates_needed"]):
			return 2
	if current_stage < 3:
		var s3 := WeaponCatalog.get_stage_data(3)
		if crates_collected >= int(s3["crates_needed"]) and kills >= int(s3["kills_needed"]):
			return 3
	return current_stage


static func can_buy_evolution(coins: int, current_stage: int) -> bool:
	if current_stage >= 3:
		return false
	var next_data := WeaponCatalog.get_stage_data(current_stage + 1)
	return coins >= int(next_data["coin_cost"])
