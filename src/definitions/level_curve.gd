class_name LevelCurve
extends Resource
## Valor total em cada nível. Depois do último, soma step_beyond_last por nível.

@export var values: PackedFloat32Array = PackedFloat32Array()
@export var step_beyond_last: float = 0.0


func at(level: int) -> float:
	if values.is_empty() or level < 1:
		return 0.0
	if level <= values.size():
		return values[level - 1]
	return values[values.size() - 1] + step_beyond_last * (level - values.size())
