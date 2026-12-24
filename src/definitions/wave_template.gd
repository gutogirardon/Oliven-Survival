class_name WaveTemplate
extends ContentDefinition
## Molde de wave: quais monstros e em que proporção.

## A partir de qual wave pode ser sorteado.
@export_range(1, 100) var min_wave: int = 1
@export_range(0.0, 100.0) var weight: float = 1.0
## Quantos monstros surgem juntos.
@export_range(1, 50) var group_size: int = 4
@export var enemies: Array[EnemyDefinition] = []
## Peso de cada monstro, na mesma ordem.
@export var enemy_weights: PackedFloat32Array = PackedFloat32Array()
