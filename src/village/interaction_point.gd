class_name InteractionPoint
extends Area2D
## Área em frente a um lugar da vila que pode ser aberto.

signal reached(point: InteractionPoint)
signal left(point: InteractionPoint)

enum Place { LIBRARY, MERCHANT, MONUMENT, PORTAL, FORGE, HUNT }

@export var place: Place = Place.LIBRARY
## Texto do botão que aparece ao chegar perto.
@export var prompt_key: StringName = &""


func _ready() -> void:
	add_to_group(&"interaction")
	body_entered.connect(func(_body: Node2D) -> void: reached.emit(self))
	body_exited.connect(func(_body: Node2D) -> void: left.emit(self))
