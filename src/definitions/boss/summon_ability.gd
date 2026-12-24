class_name SummonAbility
extends BossAbility
## Chama monstros comuns em volta do boss.

@export var enemy: EnemyDefinition
@export_range(1, 30) var count: int = 4
@export_range(0.0, 600.0, 1.0, "suffix:px") var distance: float = 150.0
## Não chama se já houver este número de monstros vivos.
@export_range(1, 100) var max_alive: int = 14
