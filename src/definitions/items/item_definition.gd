class_name ItemDefinition
extends ContentDefinition
## Modelo de equipamento. Cada item encontrado é um ItemData que aponta para cá.

enum Slot { HELMET, ARMOR, GLOVES, WEAPON, AMULET, BOOTS, RING, BELT }

const SLOT_COUNT: int = 8
const SLOT_KEYS: Array[StringName] = [
	&"SLOT_HELMET", &"SLOT_ARMOR", &"SLOT_GLOVES", &"SLOT_WEAPON",
	&"SLOT_AMULET", &"SLOT_BOOTS", &"SLOT_RING", &"SLOT_BELT",
]

@export var slot: Slot = Slot.HELMET
@export var icon: Texture2D
## Só cai para esta classe. Vazio: qualquer uma.
@export var class_id: StringName = &""
## Só cai de masmorras deste nível em diante.
@export_range(1, 100) var min_level: int = 1
@export_range(0.0, 100.0) var weight: float = 1.0

@export_group("Atributo principal")
@export var stat: StatBlock.Stat = StatBlock.Stat.ARMOR
@export var base_value: float = 8.0
@export var value_per_level: float = 2.0

@export_group("Conjunto")
@export var set_id: StringName = &""
## Só cai nesta masmorra. Vazio: em todas.
@export var arena_id: StringName = &""
@export_range(0, 5) var min_rarity: int = 0
