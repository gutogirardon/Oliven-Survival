class_name FadingObstacle
extends StaticBody2D
## Obstáculo alto, como uma árvore: fica translúcido quando o personagem passa por trás.

const FADED_ALPHA: float = 0.42
const FADE_SPEED: float = 5.0

## Área encoberta pela copa, em relação à base.
@export var cover: Rect2 = Rect2(-72, -150, 144, 138)

var _player: Node2D

@onready var _sprite: Sprite2D = $Sprite


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group(&"player") as Node2D
		return
	var is_behind: bool = cover.has_point(_player.global_position - global_position)
	_sprite.modulate.a = move_toward(_sprite.modulate.a, FADED_ALPHA if is_behind else 1.0, delta * FADE_SPEED)
