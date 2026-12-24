class_name VillageHero
extends CharacterBody2D
## O personagem na vila: anda, mas não luta.

@export var definition: PlayerDefinition

@onready var _visual: PlayerVisual = %Visual
@onready var _name: Label = %NameTag


func setup(class_definition: ClassDefinition, character_name: String) -> void:
	_visual.setup(definition, class_definition)
	_name.text = character_name


func stop() -> void:
	velocity = Vector2.ZERO
	_visual.update_motion(Vector2.ZERO, 0.0, 0.0)


func _physics_process(delta: float) -> void:
	var input: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	velocity = input * definition.move_speed
	move_and_slide()
	_visual.update_motion(input, input.length(), delta)
