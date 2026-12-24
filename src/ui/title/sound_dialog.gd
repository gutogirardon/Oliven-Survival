class_name SoundDialog
extends Control
## Configurações da tela inicial: volumes e idioma.

var _previous_focus: Control

@onready var _close: Button = %CloseSound


func _ready() -> void:
	_close.pressed.connect(close)


func open() -> void:
	_previous_focus = get_viewport().gui_get_focus_owner()
	show()
	_close.grab_focus()


func close() -> void:
	hide()
	if is_instance_valid(_previous_focus):
		_previous_focus.grab_focus()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
