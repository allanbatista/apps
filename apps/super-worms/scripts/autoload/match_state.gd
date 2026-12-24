class_name MatchStateAutoload
extends Node

enum GameMode {
	SOLO_BOTS = 0,
	PVP_FFA = 1,
	TEAMS = 2,
}

var mode: GameMode = GameMode.SOLO_BOTS
var bot_count: int = 3
var world_seed: int = 1337
var kill_limit: int = GameConfig.DEFAULT_KILL_LIMIT
var time_limit: float = GameConfig.DEFAULT_MATCH_TIME_SEC
var is_network_match: bool = false


func configure_match(new_mode: GameMode, new_bots: int, new_seed: int = 0) -> void:
	mode = new_mode
	bot_count = clampi(new_bots, 1, 5)
	if new_seed == 0:
		world_seed = randi_range(1000, 999999)
	else:
		world_seed = new_seed


func total_combatants_target() -> int:
	if mode == GameMode.TEAMS:
		# Equipes equilibradas: 2v2 ou 3v3
		return clampi(bot_count + 1, 4, 6)
	return clampi(bot_count + 1, 2, 6)
