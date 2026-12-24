class_name CreationPanel
extends TitlePanel
## Criação de personagem: nome no alto, classe no cenário, detalhes embaixo.
## O campo fica no alto para o teclado do celular não o cobrir.

signal create_requested(character_name: String)
signal cancel_requested

var _taken_names: Array[String] = []

@onready var _name: LineEdit = %NameField
@onready var _error: Label = %NameError
@onready var _create: Button = %Create
@onready var _class_name: Label = %ClassName
@onready var _class_description: Label = %ClassDescription
@onready var _weapon_name: Label = %WeaponName
@onready var _weapon_description: Label = %WeaponDescription
@onready var _damage_bar: StatBar = %DamageBar
@onready var _speed_bar: StatBar = %SpeedBar
@onready var _range_bar: StatBar = %RangeBar


func _ready() -> void:
	_name.max_length = CharacterNameRules.MAX_LENGTH
	_name.text_changed.connect(func(_text: String) -> void: show_error(&""))
	_name.text_submitted.connect(func(_text: String) -> void: submit())
	_create.pressed.connect(submit)
	(%CancelCreation as Button).pressed.connect(cancel_requested.emit)


func get_first_focus() -> Control:
	return _create


## Digitando o nome, setas e letras pertencem ao campo, não à escolha de classe.
func is_typing() -> bool:
	return _name.has_focus()


func start(taken_names: Array[String]) -> void:
	_taken_names = taken_names
	_name.clear()
	show_error(&"")


func submit() -> void:
	var problem: CharacterNameRules.Problem = CharacterNameRules.check(_name.text, _taken_names)
	if problem != CharacterNameRules.Problem.NONE:
		show_error(CharacterNameRules.MESSAGE_KEYS[problem])
		_name.grab_focus()
		Audio.play(&"ui_error")
		return
	create_requested.emit(CharacterNameRules.normalize(_name.text))


func show_error(key: StringName) -> void:
	# Mantém a linha ocupada para o campo não mudar de lugar.
	_error.text = tr(key).format({
		"min": CharacterNameRules.MIN_LENGTH, "max": CharacterNameRules.MAX_LENGTH,
	}) if not key.is_empty() else " "


func show_class(definition: ClassDefinition, duration: float) -> void:
	var weapon: WeaponDefinition = definition.starting_weapon
	_class_name.text = definition.name_key
	_class_name.add_theme_color_override(&"font_color", definition.color.lightened(0.25))
	_class_description.text = definition.description_key
	_weapon_name.text = weapon.name_key
	_weapon_description.text = weapon.description_key
	_damage_bar.show_ratio(_get_ratio(weapon, _get_damage), definition.color, duration)
	_speed_bar.show_ratio(_get_ratio(weapon, _get_speed), definition.color, duration)
	_range_bar.show_ratio(_get_ratio(weapon, _get_range), definition.color, duration)


## Proporção em relação à maior entre as armas iniciais.
func _get_ratio(weapon: WeaponDefinition, getter: Callable) -> float:
	var best: float = 0.0
	for definition: ClassDefinition in ContentDB.get_all_classes():
		best = maxf(best, getter.call(definition.starting_weapon))
	return getter.call(weapon) / best


static func _get_damage(weapon: WeaponDefinition) -> float:
	return weapon.base_damage


static func _get_speed(weapon: WeaponDefinition) -> float:
	return 1.0 / weapon.interval


static func _get_range(weapon: WeaponDefinition) -> float:
	return weapon.attack_range
