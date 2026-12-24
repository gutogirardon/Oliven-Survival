class_name LoginPanel
extends TitlePanel
## Ainda não verifica nada: qualquer entrada é aceita e o que foi digitado é descartado.

signal submitted
signal benchmark_requested
signal sound_requested

@onready var _email: LineEdit = %Email
@onready var _password: LineEdit = %Password
@onready var _show_password: Button = %ShowPassword
@onready var _enter: Button = %Enter


func _ready() -> void:
	_enter.pressed.connect(_submit)
	(%CreateAccount as Button).pressed.connect(_submit)
	(%Benchmark as Button).pressed.connect(benchmark_requested.emit)
	(%LoginSound as Button).pressed.connect(sound_requested.emit)
	_email.text_submitted.connect(func(_text: String) -> void: _password.grab_focus())
	_password.text_submitted.connect(func(_text: String) -> void: _submit())
	_show_password.toggled.connect(_on_show_password_toggled)


func get_first_focus() -> Control:
	return _enter


func _submit() -> void:
	_password.clear()
	submitted.emit()


func _on_show_password_toggled(is_visible_text: bool) -> void:
	_password.secret = not is_visible_text
	_show_password.text = &"LOGIN_HIDE_PASSWORD" if is_visible_text else &"LOGIN_SHOW_PASSWORD"
