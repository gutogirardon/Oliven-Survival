class_name ExperienceTrack
extends RefCounted
## Nível permanente do personagem. Um ganho grande pode subir vários níveis.

signal changed(level: int, current: int, required: int)
signal leveled_up(level: int)

var level: int = 1
var current: int = 0

var _curve: ExperienceCurve
var _max_level: int


func _init(curve: ExperienceCurve, p_level: int = 1, p_current: int = 0, max_level: int = 1000) -> void:
	_curve = curve
	level = p_level
	current = p_current
	_max_level = max_level


func get_required() -> int:
	return _curve.get_required(level)


func add(amount: int) -> void:
	if amount <= 0 or level >= _max_level:
		return
	current += amount
	var reached: Array[int] = []
	while current >= get_required() and level < _max_level:
		current -= get_required()
		level += 1
		reached.append(level)
	changed.emit(level, current, get_required())
	for new_level: int in reached:
		leveled_up.emit(new_level)
