class_name EnchantDefinition
extends ContentDefinition
## Efeito especial aplicado pela ferreira. Um por item.

@export var sort_order: int = 0
@export var power: ItemPower
@export var slots: Array[ItemDefinition.Slot] = []


func allows(slot: ItemDefinition.Slot) -> bool:
	return slots.is_empty() or slot in slots
