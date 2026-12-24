class_name RarityTable
extends Resource
## Peso de cada raridade, na ordem de CardDefinition.Rarity, e sua cor.

@export var appear_weights: PackedFloat32Array = PackedFloat32Array([50, 35, 25, 10])
@export var colors: PackedColorArray = PackedColorArray()


func get_appear_weight(rarity: CardDefinition.Rarity) -> float:
	return appear_weights[rarity]


func get_color(rarity: CardDefinition.Rarity) -> Color:
	return colors[rarity]
