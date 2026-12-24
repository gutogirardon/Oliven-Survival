class_name ItemRarityTable
extends Resource
## Chance, cor, atributos e força de cada raridade de equipamento.

enum Rarity { COMMON, UNCOMMON, RARE, EPIC, LEGENDARY, MYTHIC }

const COUNT: int = 6
const NAME_KEYS: Array[StringName] = [
	&"ITEM_COMMON", &"ITEM_UNCOMMON", &"ITEM_RARE", &"ITEM_EPIC", &"ITEM_LEGENDARY", &"ITEM_MYTHIC",
]

@export var weights: PackedFloat32Array = PackedFloat32Array([50.0, 28.0, 15.0, 5.0, 1.8, 0.2])
@export var affix_counts: PackedInt32Array = PackedInt32Array([1, 2, 3, 4, 5, 6])
## Multiplica o atributo principal.
@export var quality: PackedFloat32Array = PackedFloat32Array([1.0, 1.06, 1.13, 1.28, 1.45, 1.7])
@export var colors: PackedColorArray = PackedColorArray()


func get_color(rarity: int) -> Color:
	return colors[rarity]


## luck multiplica as chances de raro em diante; minimum corta as de baixo.
func roll(rng: RandomNumberGenerator, luck: float = 1.0, minimum: int = 0) -> int:
	var adjusted: PackedFloat32Array = PackedFloat32Array()
	for index: int in COUNT:
		var value: float = weights[index] if index >= minimum else 0.0
		adjusted.append(value * (luck if index >= Rarity.RARE else 1.0))
	return rng.rand_weighted(adjusted)
