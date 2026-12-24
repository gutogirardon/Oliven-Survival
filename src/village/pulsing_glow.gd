class_name PulsingGlow
extends Sprite2D
## Brilho que respira, para o portal e as lanternas.

@export var speed: float = 1.4
@export_range(0.0, 1.0) var depth: float = 0.35

var _time: float = 0.0
var _base_alpha: float = 1.0


func _ready() -> void:
	_base_alpha = modulate.a
	_time = position.x * 0.37


func _process(delta: float) -> void:
	_time += delta * speed
	modulate.a = _base_alpha * (1.0 - depth * (0.5 + 0.5 * sin(_time)))
