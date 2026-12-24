class_name StatBar
extends HBoxContainer
## Barra comparativa de um atributo entre as classes.

@export var label_key: StringName = &""

@onready var _label: Label = $Label
@onready var _bar: ProgressBar = $Bar


func _ready() -> void:
	_label.text = label_key


func show_ratio(ratio: float, color: Color, duration: float) -> void:
	_bar.self_modulate = color
	if duration <= 0.0:
		_bar.value = ratio
		return
	create_tween().tween_property(_bar, ^"value", ratio, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
