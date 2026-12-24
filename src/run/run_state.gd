class_name RunState
extends RefCounted
## Estado temporário da partida. Descartado no fim: nada precisa ser resetado.

signal kills_changed(count: int)

var wave: int = 0
var level: int = 1
## Experiência ganha nesta partida.
var experience: int = 0
var found_cards: Array[StringName] = []
var found_items: Array[ItemData] = []
var found_materials: Dictionary[StringName, int] = {}
var found_coins: int = 0
## Acontecimentos que contam para quests; ver QuestEvent.
var events: Dictionary[StringName, int] = {}
var wave_seed: int = 0
var elapsed: float = 0.0
var damage_dealt: float = 0.0
var kills: int = 0:
	set(value):
		kills = value
		kills_changed.emit(kills)
## Abates por tipo de monstro.
var kills_by_enemy: Dictionary[StringName, int] = {}
var is_over: bool = false
var combat_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var spawn_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var loot_rng: RandomNumberGenerator = RandomNumberGenerator.new()


## Geradores separados: o combate não altera o sorteio de monstros.
func _init(run_seed: int) -> void:
	wave_seed = hash([run_seed, "waves"])
	combat_rng.seed = hash([run_seed, "combat"])
	spawn_rng.seed = hash([run_seed, "spawn"])
	loot_rng.seed = hash([run_seed, "loot"])


func add_event(event: StringName, amount: int = 1) -> void:
	events[event] = events.get(event, 0) + amount


## Esvazia o que já foi para um RunResult, sem parar a partida.
func clear_gains() -> void:
	found_cards.clear()
	found_items.clear()
	found_materials.clear()
	kills_by_enemy.clear()
	events.clear()
	found_coins = 0
	experience = 0
	damage_dealt = 0.0
	elapsed = 0.0
	kills = 0
