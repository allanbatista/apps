class_name GameConfigAutoload
extends Node

## Parametros centrais do mapa e do jogo. Personagem = 1.0 unidade.
const CHARACTER_SIZE: float = 1.0
const CHARACTER_RADIUS: float = 0.44
const MAP_WIDTH: int = 200
const MAP_HEIGHT: int = 200
const CHUNK_SIZE: int = 25
const BORDER_THICKNESS: int = 3
const SPAWN_CAVITY_RADIUS: float = 3.2

## Profundidade 2.5D (mantendo fundo do tunel liso e escuro, sem cavernas).
const TERRAIN_FRONT_Z: float = 0.55
const TERRAIN_BACK_Z: float = -1.65
const BACKGROUND_WALL_Z: float = -1.72

## Fisica 2D (X/Y)
const GRAVITY: float = 24.0
const MOVE_SPEED: float = 6.2
const JUMP_SPEED: float = 10.6
const COYOTE_TIME: float = 0.12
const MAX_STEP_HEIGHT: float = 0.48
const GRAPPLE_MAX_LENGTH: float = 14.0
const GRAPPLE_PULL_ACCEL: float = 28.0
const GRAPPLE_REEL_SPEED: float = 8.2

## Regras padrao de partida
const DEFAULT_MATCH_TIME_SEC: float = 300.0
const DEFAULT_KILL_LIMIT: int = 10
const RESPAWN_DELAY_SEC: float = 2.6
const INITIAL_CRATE_COUNT: int = 22
const MAX_ACTIVE_CRATES: int = 26
const CRATE_RESPAWN_INTERVAL: float = 16.0
const DEFAULT_NET_PORT: int = 24560

## Paleta de equipes/jogadores
const TEAM_COLORS: Dictionary = {
	0: Color(0.32, 0.85, 0.42), # Verde
	1: Color(0.95, 0.42, 0.34), # Coral
	2: Color(0.30, 0.72, 0.96), # Ciano/Azul
	3: Color(0.96, 0.78, 0.28), # Ambar
}

## Recompensas de moedas
const COIN_DIRT_NUGGET_CHANCE: float = 0.08
const COIN_DIRT_NUGGET_MIN: int = 1
const COIN_DIRT_NUGGET_MAX: int = 2
const COIN_ORE_COPPER: int = 3
const COIN_ORE_GOLD: int = 8
const COIN_ORE_GEM: int = 15
const COIN_HARD_ROCK: int = 4
const COIN_CRATE_BONUS: int = 10
const COIN_KILL_REWARD: int = 25
const COIN_KILL_DROP_MIN: int = 10
const COIN_KILL_DROP_MAX: int = 18

## Utilitarios loja
const SHOP_COST_AMMO: int = 20
const SHOP_COST_MEDKIT: int = 25
const SHOP_MEDKIT_HEAL: float = 50.0
