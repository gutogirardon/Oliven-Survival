class_name ForgeRules
extends Resource
## Custos e ganhos da ferreira. Valores em data/config/forge_rules.tres.

@export_range(1, 20) var max_upgrade: int = 10
## Ganho no atributo principal e nos sorteados, por aprimoramento.
@export var main_per_upgrade: float = 0.1
@export var affix_per_upgrade: float = 0.04
@export var base_inventory: int = 30
@export var max_inventory: int = 60
@export var inventory_step: int = 10
@export var expand_cost: MaterialCost
## Por raridade do item.
@export var recycle: Array[MaterialCost] = []
@export var craft_cost: MaterialCost
## Com núcleo, a peça fabricada é épica ou melhor.
@export var craft_core_cost: MaterialCost
@export var enchant_cost: MaterialCost


func get_upgrade_cost(upgrade: int, rarity: int) -> MaterialCost:
	return MaterialCost.create(
		10 * (upgrade + 1) + 5 * rarity * (upgrade + 1), 2 + 2 * upgrade,
		maxi(0, upgrade - 2), maxi(0, upgrade - 7)
	)


func get_reforge_cost(rarity: int) -> MaterialCost:
	return MaterialCost.create(25 * (rarity + 1), 2, 1 + rarity)
