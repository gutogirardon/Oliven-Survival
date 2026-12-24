class_name Crystal
extends Node2D
## Alvo da wave de proteção.

const RADIUS: float = 26.0

@onready var health: HealthComponent = %Health
@onready var _sprite: Sprite2D = %Sprite


func setup(maximum: float) -> void:
	health.setup(maximum)
	health.damaged.connect(func(_amount: float) -> void:
		_sprite.modulate = Color(1.0, 0.5, 0.45)
		create_tween().tween_property(_sprite, ^"modulate", Color.WHITE, 0.2)
		queue_redraw()
	)


func leave() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(self, ^"modulate:a", 0.0, 0.5)
	tween.tween_callback(queue_free)


func _draw() -> void:
	var ratio: float = health.current / health.maximum
	draw_rect(Rect2(-36, 12, 72, 9), Color(0.05, 0.07, 0.08, 0.9))
	draw_rect(Rect2(-34, 14, 68 * ratio, 5), Color(0.5, 0.86, 1.0))
