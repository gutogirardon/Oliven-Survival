class_name CardDefinition
extends ContentDefinition
## Definição de uma carta. Nunca muda durante o jogo; o nível fica em RunCardState.

enum Category { ATTRIBUTE, WEAPON, SKILL, MODIFIER }
enum Rarity { COMMON, RARE, EPIC, LEGENDARY }

const CATEGORY_KEYS: Array[StringName] = [
	&"CATEGORY_ATTRIBUTE", &"CATEGORY_WEAPON", &"CATEGORY_SKILL", &"CATEGORY_MODIFIER",
]
const RARITY_KEYS: Array[StringName] = [
	&"RARITY_COMMON", &"RARITY_RARE", &"RARITY_EPIC", &"RARITY_LEGENDARY",
]

@export var icon: Texture2D
@export var category: Category = Category.ATTRIBUTE
@export var rarity: Rarity = Rarity.COMMON
## 0 = sem limite.
@export_range(0, 20) var max_level: int = 5
## Só aparece se algum ataque do personagem tiver uma destas etiquetas.
@export var required_tags: Array[StringName] = []
## Só cai de um boss: não é vendida pelo mercador.
@export var is_exclusive: bool = false
@export var effects: Array[CardEffect] = []


## O efeito total da carta neste nível.
func get_output(level: int) -> CardOutput:
	var output: CardOutput = CardOutput.new()
	for effect: CardEffect in effects:
		if level >= effect.from_level:
			effect.apply(level, output)
	return output


## O que se ganha ao subir para este nível.
func describe_level(level: int) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	for effect: CardEffect in effects:
		if level >= effect.from_level:
			lines.append_array(effect.describe(level))
	return lines
