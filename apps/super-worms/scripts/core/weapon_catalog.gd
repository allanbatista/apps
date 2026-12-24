class_name WeaponCatalog
extends RefCounted

enum Kind {
	TOOL = 0,
	WEAPON = 1,
}

const EVOLUTION_STAGES: Dictionary = {
	1: {
		"stage": 1,
		"name_key": "stage_1",
		"max_hp": 100.0,
		"max_shield": 0.0,
		"speed_mult": 1.0,
		"fire_rate_mult": 1.0,
		"coin_cost": 0,
		"crates_needed": 0,
		"kills_needed": 0,
	},
	2: {
		"stage": 2,
		"name_key": "stage_2",
		"max_hp": 130.0,
		"max_shield": 30.0,
		"speed_mult": 1.08,
		"fire_rate_mult": 1.05,
		"coin_cost": 90,
		"crates_needed": 2,
		"kills_needed": 0,
	},
	3: {
		"stage": 3,
		"name_key": "stage_3",
		"max_hp": 170.0,
		"max_shield": 60.0,
		"speed_mult": 1.15,
		"fire_rate_mult": 1.22,
		"coin_cost": 200,
		"crates_needed": 4,
		"kills_needed": 2,
	},
}

const ITEMS: Dictionary = {
	"shovel": {
		"id": "shovel",
		"kind": Kind.TOOL,
		"name_key": "item_shovel",
		"desc_key": "item_desc_shovel",
		"cost": 0,
		"dig_power": 1, # 1 = apenas terra comum; 2 = quebra pedra dura
		"dig_radius": 1.35,
		"dig_cooldown": 0.24,
		"damage": 14.0,
		"range": 1.9,
		"color": Color(0.68, 0.72, 0.78),
	},
	"pickaxe": {
		"id": "pickaxe",
		"kind": Kind.TOOL,
		"name_key": "item_pickaxe",
		"desc_key": "item_desc_pickaxe",
		"cost": 35,
		"dig_power": 2,
		"dig_radius": 1.55,
		"dig_cooldown": 0.20,
		"damage": 20.0,
		"range": 2.0,
		"color": Color(0.85, 0.68, 0.34),
	},
	"drill": {
		"id": "drill",
		"kind": Kind.TOOL,
		"name_key": "item_drill",
		"desc_key": "item_desc_drill",
		"cost": 110,
		"dig_power": 3,
		"dig_radius": 1.95,
		"dig_cooldown": 0.13,
		"damage": 24.0,
		"range": 2.3,
		"color": Color(0.24, 0.88, 1.0),
	},
	"pistol": {
		"id": "pistol",
		"kind": Kind.WEAPON,
		"name_key": "item_pistol",
		"desc_key": "item_desc_pistol",
		"cost": 30,
		"damage": 16.0,
		"fire_cooldown": 0.26,
		"projectile_speed": 28.0,
		"pellets": 1,
		"spread": 0.03,
		"mag_size": 12,
		"reserve_ammo": 48,
		"blast_radius": 0.0,
		"color": Color(0.95, 0.86, 0.42),
	},
	"shotgun": {
		"id": "shotgun",
		"kind": Kind.WEAPON,
		"name_key": "item_shotgun",
		"desc_key": "item_desc_shotgun",
		"cost": 65,
		"damage": 10.0,
		"fire_cooldown": 0.68,
		"projectile_speed": 24.0,
		"pellets": 5,
		"spread": 0.24,
		"mag_size": 6,
		"reserve_ammo": 24,
		"blast_radius": 0.0,
		"color": Color(1.0, 0.56, 0.24),
	},
	"plasma_rifle": {
		"id": "plasma_rifle",
		"kind": Kind.WEAPON,
		"name_key": "item_plasma_rifle",
		"desc_key": "item_desc_plasma_rifle",
		"cost": 75,
		"damage": 14.0,
		"fire_cooldown": 0.14,
		"projectile_speed": 33.0,
		"pellets": 1,
		"spread": 0.04,
		"mag_size": 30,
		"reserve_ammo": 90,
		"blast_radius": 0.45,
		"color": Color(0.22, 0.94, 1.0),
	},
	"launcher": {
		"id": "launcher",
		"kind": Kind.WEAPON,
		"name_key": "item_launcher",
		"desc_key": "item_desc_launcher",
		"cost": 120,
		"damage": 58.0,
		"fire_cooldown": 1.05,
		"projectile_speed": 18.0,
		"pellets": 1,
		"spread": 0.01,
		"mag_size": 3,
		"reserve_ammo": 12,
		"blast_radius": 3.4,
		"color": Color(1.0, 0.36, 0.18),
	},
}

const ORDERED_SHOP_ITEMS: Array[String] = [
	"pickaxe",
	"drill",
	"pistol",
	"shotgun",
	"plasma_rifle",
	"launcher",
]

const CRATE_LOOT_POOL: Array[String] = [
	"pickaxe",
	"pistol",
	"shotgun",
	"plasma_rifle",
	"launcher",
	"drill",
]


static func get_item(item_id: String) -> Dictionary:
	return ITEMS.get(item_id, ITEMS["shovel"])


static func is_dig_tool(item_id: String) -> bool:
	var item := get_item(item_id)
	return int(item.get("kind", Kind.TOOL)) == Kind.TOOL


static func is_weapon(item_id: String) -> bool:
	return not is_dig_tool(item_id)


static func get_stage_data(stage: int) -> Dictionary:
	return EVOLUTION_STAGES.get(clampi(stage, 1, 3), EVOLUTION_STAGES[1])
