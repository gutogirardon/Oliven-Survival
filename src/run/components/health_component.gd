class_name HealthComponent
extends Node
## Vida de uma entidade. died é emitido uma única vez.

signal health_changed(current: float, maximum: float)
signal damaged(amount: float)
signal died

var current: float = 1.0
var maximum: float = 1.0
var is_dead: bool = false


func setup(p_maximum: float) -> void:
	maximum = p_maximum
	current = p_maximum
	is_dead = false
	health_changed.emit(current, maximum)


## Ao ganhar vida máxima, a vida atual sobe junto; ao perder, é limitada.
func set_maximum(value: float) -> void:
	if is_equal_approx(value, maximum):
		return
	current = clampf(current + maxf(0.0, value - maximum), 0.0, value)
	maximum = value
	health_changed.emit(current, maximum)


func take_damage(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	current = maxf(0.0, current - amount)
	health_changed.emit(current, maximum)
	damaged.emit(amount)
	if current <= 0.0:
		is_dead = true
		died.emit()


func heal(amount: float) -> void:
	if is_dead or amount <= 0.0 or current >= maximum:
		return
	current = minf(maximum, current + amount)
	health_changed.emit(current, maximum)
