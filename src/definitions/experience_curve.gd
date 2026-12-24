class_name ExperienceCurve
extends Resource
## Experiência para sair de cada nível: base + step * n + square * n², com n = nível - 1.

@export_range(1.0, 1000.0) var base: float = 4.0
@export_range(0.0, 1000.0) var step: float = 1.1
@export_range(0.0, 1000.0) var square: float = 0.0


func get_required(level: int) -> int:
	return maxi(1, roundi(base + step * (level - 1) + square * (level - 1) * (level - 1)))
