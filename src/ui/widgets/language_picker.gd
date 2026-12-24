class_name LanguagePicker
extends HBoxContainer
## Um botão por idioma. A troca vale na hora e fica gravada.

var _buttons: Dictionary[String, Button] = {}


func _ready() -> void:
	var group: ButtonGroup = ButtonGroup.new()
	for locale: String in GameLanguage.NAMES:
		var button: Button = Button.new()
		button.text = GameLanguage.NAMES[locale]
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.toggle_mode = true
		button.button_group = group
		button.theme_type_variation = &"FilterButton"
		button.custom_minimum_size = Vector2(180, 60)
		button.pressed.connect(GameLanguage.choose.bind(locale))
		add_child(button)
		_buttons[locale] = button
	_show_current()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_show_current()


func _show_current() -> void:
	for locale: String in _buttons:
		_buttons[locale].set_pressed_no_signal(locale == GameLanguage.get_current())
