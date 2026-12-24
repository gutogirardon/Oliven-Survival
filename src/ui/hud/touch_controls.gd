class_name TouchControls
extends Control
## Joystick de toque. Aparece em telas de toque e some ao usar teclado ou gamepad.

const MOVE_ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]


func _ready() -> void:
	visible = DisplayServer.is_touchscreen_available()


func _exit_tree() -> void:
	_release_actions()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_release_actions()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		visible = true
	elif visible and event.is_pressed() and (event is InputEventKey or event is InputEventJoypadButton):
		visible = false


## Evita que o personagem continue andando se o toque for interrompido.
func _release_actions() -> void:
	for action: StringName in MOVE_ACTIONS:
		Input.action_release(action)
