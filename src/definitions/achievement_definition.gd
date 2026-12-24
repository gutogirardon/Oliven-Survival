class_name AchievementDefinition
extends ContentDefinition
## Conquista: uma medida do personagem que precisa chegar a um valor.

@export var sort_order: int = 0
## Medida de CharacterData.get_metric: kills, victories, wins_ruins, cards_owned...
@export var metric: StringName = &""
@export_range(1, 100000000) var target: int = 1
@export_range(0, 10000) var reward_coins: int = 0
