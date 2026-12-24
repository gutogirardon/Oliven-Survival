class_name BestiaryRules
extends Resource
## O que cada marca de abates de um mesmo monstro libera.

enum Tier { NONE, INFO, LOOT, CARD, BONUS, TITLE }

## Abates para INFO, LOOT, CARD, BONUS e TITLE.
@export var kills: PackedInt32Array = PackedInt32Array([50, 250, 500, 1000, 5000])
## World bosses pedem bem menos.
@export var boss_kills: PackedInt32Array = PackedInt32Array([1, 2, 3, 5, 15])
@export_range(0.0, 1.0) var damage_bonus: float = 0.1
@export_range(0.0, 1.0) var title_damage_bonus: float = 0.2


func get_marks(is_boss: bool) -> PackedInt32Array:
	return boss_kills if is_boss else kills


func get_tier(count: int, is_boss: bool = false) -> int:
	var tier: int = Tier.NONE
	for mark: int in get_marks(is_boss):
		if count >= mark:
			tier += 1
	return tier


func get_damage_bonus(tier: int) -> float:
	return title_damage_bonus if tier >= Tier.TITLE else damage_bonus if tier >= Tier.BONUS else 0.0
