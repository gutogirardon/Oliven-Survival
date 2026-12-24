class_name AffixDefinition
extends ContentDefinition
## Atributo que pode ser sorteado em um item.

@export var stat: StatBlock.Stat = StatBlock.Stat.MAX_HEALTH
@export var operation: StatModifier.Operation = StatModifier.Operation.FLAT
## Faixa sorteada em um item de nível 1.
@export var min_value: float = 1.0
@export var max_value: float = 2.0
## 0,1 = +10% da faixa por nível do item.
@export var growth: float = 0.05
@export_range(0.0, 100.0) var weight: float = 1.0
## Vazio: qualquer peça.
@export var slots: Array[ItemDefinition.Slot] = []


## roll de 0 a 1 é a qualidade do sorteio, guardada no item.
func get_value(roll: float, item_level: int) -> float:
	return lerpf(min_value, max_value, roll) * (1.0 + growth * (item_level - 1))


func allows(slot: ItemDefinition.Slot) -> bool:
	return slots.is_empty() or slot in slots
