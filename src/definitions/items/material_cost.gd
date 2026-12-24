class_name MaterialCost
extends Resource

@export var coins: int = 0
@export var scrap: int = 0
@export var essence: int = 0
@export var core: int = 0


static func create(p_coins: int, p_scrap: int = 0, p_essence: int = 0, p_core: int = 0) -> MaterialCost:
	var cost: MaterialCost = MaterialCost.new()
	cost.coins = p_coins
	cost.scrap = p_scrap
	cost.essence = p_essence
	cost.core = p_core
	return cost


## Moeda e materiais por id, só os que têm quantidade.
func get_amounts() -> Dictionary[StringName, int]:
	var result: Dictionary[StringName, int] = {}
	for entry: Array in [[&"coins", coins], [&"scrap", scrap], [&"essence", essence], [&"core", core]]:
		if entry[1] > 0:
			result[entry[0]] = entry[1]
	return result
