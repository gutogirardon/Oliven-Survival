class_name RunResult
extends RefCounted
## O que uma partida devolve ao terminar, por vitória, derrota ou abandono.

## Trecho de caça: não conta como partida de masmorra.
var is_hunt: bool = false
## Último trecho: o personagem saiu da área.
var is_last: bool = true
var floor_number: int = 0
## Nova carga do world boss desta área; -1 não altera.
var boss_charge: int = -1
var events: Dictionary[StringName, int] = {}
var run_id: String = ""
var arena_id: StringName = &""
var is_victory: bool = false
var wave: int = 0
var waves_cleared: int = 0
## Nível permanente do personagem ao terminar.
var level: int = 1
var dungeon_level: int = 1
var experience: int = 0
var kills: int = 0
var kills_by_enemy: Dictionary[StringName, int] = {}
var damage: int = 0
var seconds: int = 0
var coins: int = 0
## Cartas encontradas, novas ou não.
var cards: Array[StringName] = []
var items: Array[ItemData] = []
var materials: Dictionary[StringName, int] = {}
## Preenchidos ao gravar: cartas inéditas e itens que não couberam no inventário.
var new_cards: Array[StringName] = []
var recycled: int = 0


static func from_run(state: RunState, config: RunConfig, won: bool, total_waves: int) -> RunResult:
	var result: RunResult = RunResult.new()
	result.run_id = config.run_id
	result.arena_id = config.arena_id
	result.is_victory = won
	result.wave = state.wave
	result.waves_cleared = total_waves if won else maxi(0, state.wave - 1)
	result.level = state.level
	result.events = state.events.duplicate()
	result.dungeon_level = config.dungeon_level
	result.experience = state.experience
	result.cards = state.found_cards.duplicate()
	result.items = state.found_items.duplicate()
	result.materials = state.found_materials.duplicate()
	result.coins = state.found_coins
	result.kills = state.kills
	result.kills_by_enemy = state.kills_by_enemy.duplicate()
	result.damage = roundi(state.damage_dealt)
	result.seconds = int(state.elapsed)
	return result
