class_name GameRules
extends Resource
## Regras globais configuráveis. Valores em data/config/game_rules.tres.

@export_group("Conta")
@export_range(1, 5) var character_slots: int = 3

@export_group("Deck")
## Cartas equipadas ao mesmo tempo no nível 1.
@export_range(1, 100) var deck_base_slots: int = 12
## Um espaço a mais a cada tantos níveis do personagem.
@export_range(1, 100) var levels_per_deck_slot: int = 5
@export_range(1, 100) var deck_max_slots: int = 20
## A coleção nunca fica com menos cartas do que isto.
@export_range(1, 100) var collection_min_cards: int = 12
## Cópias iguais gastas para subir cada nível de carta.
@export var card_copies: Array[int] = [1, 2, 3, 5, 8]
@export var card_upgrade_coins: Array[int] = [20, 45, 110, 260]
@export_range(1, 20) var max_decks: int = 6

@export_group("Olivas")
@export_range(0, 1000) var starting_coins: int = 50
@export_range(0, 100) var coins_per_wave: int = 4
@export_range(1, 1000) var kills_per_coin: int = 10
@export_range(0, 1000) var victory_coins: int = 40
## 0,25 = cada ponto de dificuldade do mapa rende 25% a mais.
@export_range(0.0, 2.0) var difficulty_coin_bonus: float = 0.25
## Por raridade da carta: comum, rara, épica e lendária.
@export var card_break_values: Array[int] = [10, 25, 60, 150]

@export_group("Nível do personagem")
@export_range(1, 200) var max_level: int = 60
@export var health_per_level: float = 4.0
@export var damage_per_level: float = 0.02

@export_group("Masmorra")
@export_range(1, 200) var max_dungeon_level: int = 60
## Vencer no nível N libera até N + isto.
@export_range(1, 20) var dungeon_unlock_step: int = 3
## Vida: 1 + linear x n + cubic x n^3, com n = nível - 1.
@export_range(0.0, 1.0) var monster_health_linear: float = 0.14
@export_range(0.0, 0.01, 0.0001) var monster_health_cubic: float = 0.0005
@export_range(0.0, 1.0) var monster_damage_linear: float = 0.12
## Áreas de caça: quanto os monstros são mais fortes que a curva, no nível 1 e no fim.
@export var hunt_health: Vector2 = Vector2(1.2, 2.0)
@export var hunt_damage: Vector2 = Vector2(1.3, 2.7)
## Nível em que chegam ao valor final.
@export_range(2, 100) var hunt_full_level: int = 30
## Vida extra das masmorras de waves, por nível.
@export_range(0.0, 1.0) var dungeon_challenge: float = 0.04
## Masmorra: multiplicador no nível 1 e em dungeon_full_level.
@export var dungeon_health: Vector2 = Vector2(1.25, 1.8)
@export var dungeon_damage: Vector2 = Vector2(1.5, 2.6)
@export_range(2, 200) var dungeon_full_level: int = 20
@export_range(0.0, 1.0) var dungeon_reward_growth: float = 0.08

@export_group("Partida")
@export_range(1, 1000) var max_active_enemies: int = 150

@export_group("Combate")
@export_range(0.0, 1.0) var max_resistance: float = 0.75
@export_range(0.0, 0.95) var max_cooldown_reduction: float = 0.6
@export_range(0.0, 0.95) var max_damage_reduction: float = 0.8
## Vida recuperada antes da luta com o boss.
@export_range(0.0, 1.0) var boss_heal_ratio: float = 0.3
