class_name ShopRules
extends Resource
## Loja do mercador. Valores em data/config/shop_rules.tres.
## Vende só peças simples: as boas vêm das masmorras e da ferreira.

## Melhor raridade à venda (0 comum, 1 incomum).
@export_range(0, 5) var maximum_rarity: int = 1
## Preço por raridade à venda.
@export var prices: Array[int] = [25, 60]
## Quanto o mercador paga, por raridade do item.
@export var sell_values: Array[int] = [4, 10, 25, 70, 200, 600]
## Preço e venda sobem com o nível do item.
@export_range(0.0, 1.0) var growth_per_level: float = 0.05


func get_price(item: ItemData) -> int:
	return _scale(prices[mini(item.rarity, prices.size() - 1)], item)


func get_sell_value(item: ItemData) -> int:
	return _scale(sell_values[item.rarity], item)


func _scale(value: int, item: ItemData) -> int:
	return roundi(value * (1.0 + growth_per_level * (item.level - 1)))
