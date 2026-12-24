class_name TitleScreen
extends Control
## Acampamento: login, personagens da conta e criação, na mesma cena.
## Coordena o cenário e os heróis; cada interface cuida dos próprios controles.

const MUSIC: String = "res://assets/audio/music/camp.ogg"
const AMBIENCE: String = "res://assets/audio/ambience/camp.ogg"
const RUN_SCENE: String = "res://src/run/run.tscn"
const VILLAGE_SCENE: String = "res://src/village/village.tscn"
const HERO_SCENE: PackedScene = preload("res://src/ui/title/hero_actor.tscn")
const CAMERA_TIME: float = 1.15
const PANEL_TIME: float = 0.7
const SWITCH_TIME: float = 0.3
const LINE_Y: float = 835.0
const LINE_CENTER_X: float = 1250.0
const CLASS_SPACING: float = 208.0
const SLOT_SPACING: float = 320.0
const SELECTED_STEP: float = 26.0
## Lugar de cada classe em volta da fogueira.
const CAMP_PLACES: Dictionary[StringName, Vector2] = {
	&"druid": Vector2(985, 850),
	&"sorcerer": Vector2(1092, 782),
	&"paladin": Vector2(1410, 782),
	&"knight": Vector2(1518, 850),
	&"monk": Vector2(1250, 748),
}

enum Mode { LOGIN, ROSTER, CREATION }

static var _last_slot: int = 0

var mode: Mode = Mode.LOGIN
var selected_slot: int = 0
var selected_class: int = 0

var _classes: Array[ClassDefinition] = []
var _class_heroes: Array[HeroActor] = []
var _slot_heroes: Array[HeroActor] = []
var _is_busy: bool = false
var _camera: Tween

@onready var _stage: CampStage = %Stage
@onready var _hero_layer: Node2D = %Heroes
@onready var _login: LoginPanel = %Login
@onready var _roster: RosterPanel = %Roster
@onready var _creation: CreationPanel = %Creation
@onready var _sound: SoundDialog = %SoundDialog
@onready var _tutorial_dialog: AskDialog = %TutorialDialog
@onready var _fade: ColorRect = %Fade


func _ready() -> void:
	_classes = ContentDB.get_all_classes()
	_create_heroes()
	_login.submitted.connect(sign_in)
	_login.benchmark_requested.connect(_start_benchmark)
	_roster.play_requested.connect(play)
	_roster.create_requested.connect(open_creation)
	_roster.delete_confirmed.connect(delete_selected)
	_roster.exit_requested.connect(sign_out)
	_creation.create_requested.connect(create_character)
	_creation.cancel_requested.connect(open_roster)
	_login.sound_requested.connect(_sound.open)
	_roster.sound_requested.connect(_sound.open)
	SceneRouter.back_requested.connect(go_back)
	Audio.play_music(MUSIC)
	Audio.play_ambience(AMBIENCE)
	App.character = null
	# Quem volta da vila já entrou: abre direto nos personagens.
	if App.account != null:
		selected_slot = _find_slot_to_show(_last_slot)
		_enter_mode(Mode.ROSTER, true)
	else:
		_enter_mode(Mode.LOGIN, true)


func _input(event: InputEvent) -> void:
	if _is_busy or _sound.visible or _tutorial_dialog.visible:
		return
	if mode == Mode.LOGIN:
		return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()
		return
	if _roster.is_dialog_open() or _creation.is_typing():
		return
	var step: int = 0
	if event.is_action_pressed(&"ui_left", true) or event.is_action_pressed(&"move_left"):
		step = -1
	elif event.is_action_pressed(&"ui_right", true) or event.is_action_pressed(&"move_right"):
		step = 1
	else:
		return
	get_viewport().set_input_as_handled()
	Audio.play(&"ui_move")
	if mode == Mode.ROSTER:
		select_slot(wrapi(selected_slot + step, 0, _slot_heroes.size()))
	else:
		select_class(wrapi(selected_class + step, 0, _class_heroes.size()))


func sign_in() -> void:
	if mode != Mode.LOGIN or _is_busy:
		return
	_is_busy = true
	await App.start_session()
	_is_busy = false
	selected_slot = _find_slot_to_show(0)
	# Sem personagens, não há o que escolher: vai direto para a criação.
	_enter_mode(Mode.CREATION if App.characters.is_empty() else Mode.ROSTER)


func sign_out() -> void:
	App.end_session()
	_enter_mode(Mode.LOGIN)


func open_roster() -> void:
	_enter_mode(Mode.ROSTER)


func open_creation() -> void:
	if App.get_character_in_slot(selected_slot) == null:
		_enter_mode(Mode.CREATION)


func go_back() -> void:
	if _tutorial_dialog.visible:
		_tutorial_dialog.cancel()
		return
	if _sound.visible:
		_sound.close()
		return
	Audio.play(&"ui_back")
	match mode:
		Mode.LOGIN:
			get_tree().quit()
		Mode.ROSTER:
			if _roster.is_dialog_open():
				_roster.close_dialog()
			else:
				sign_out()
		Mode.CREATION:
			open_roster()


func create_character(character_name: String) -> void:
	if _is_busy:
		return
	_is_busy = true
	var error: Error = await App.create_character(
		selected_slot, character_name, _classes[selected_class].id
	)
	_is_busy = false
	if error != OK:
		push_error("Falha ao criar personagem: %s" % error_string(error))
		_creation.show_error(&"SAVE_FAILED")
		return
	open_roster()
	_offer_tutorial(App.get_character_in_slot(selected_slot))


## Aceitar já leva à vila, com o guia no primeiro passo.
func _offer_tutorial(character: CharacterData) -> void:
	var reply: Variant = await _tutorial_dialog.ask(tr(&"TUTORIAL_QUESTION"), &"TUTORIAL_START", false, &"TUTORIAL_LATER")
	if reply == null or not is_inside_tree():
		return
	await App.progress.set_tutorial_step(character, 0)
	play()


func delete_selected() -> void:
	var character: CharacterData = App.get_character_in_slot(selected_slot)
	if character == null or _is_busy:
		return
	_is_busy = true
	var error: Error = await App.delete_character(character)
	_is_busy = false
	if error != OK:
		push_error("Falha ao excluir personagem: %s" % error_string(error))
	_refresh_slots()
	select_slot(selected_slot)


## O personagem escolhido acorda na praça da vila.
func play() -> void:
	var character: CharacterData = App.get_character_in_slot(selected_slot)
	if character == null or _is_busy:
		return
	_last_slot = selected_slot
	App.character = character
	Village.arrives_at_portal = false
	_leave_to(VILLAGE_SCENE)


func select_slot(slot: int, duration: float = SWITCH_TIME) -> void:
	_select(_slot_heroes, slot, SLOT_SPACING, duration, slot != selected_slot)
	selected_slot = slot
	_roster.show_slot(App.get_character_in_slot(slot))


func select_class(index: int, duration: float = SWITCH_TIME) -> void:
	_select(_class_heroes, index, CLASS_SPACING, duration, index != selected_class)
	selected_class = index
	_creation.show_class(_classes[index], duration)


func _select(heroes: Array[HeroActor], chosen: int, spacing: float, duration: float, hops: bool) -> void:
	for index: int in heroes.size():
		var is_chosen: bool = index == chosen
		heroes[index].set_selected(is_chosen, duration)
		heroes[index].move_to(_get_line_place(index, heroes.size(), spacing, is_chosen), duration)
	if hops and duration == SWITCH_TIME:
		heroes[chosen].hop()


func _enter_mode(new_mode: Mode, is_instant: bool = false) -> void:
	var previous: Mode = mode
	mode = new_mode
	var moves_camera: bool = previous == Mode.LOGIN or mode == Mode.LOGIN
	var duration: float = 0.0
	if not is_instant:
		duration = CAMERA_TIME if moves_camera else PANEL_TIME
	_move_camera(0.0 if mode == Mode.LOGIN else 1.0, duration)
	var shows_classes: bool = mode == Mode.LOGIN or mode == Mode.CREATION
	for hero: HeroActor in _class_heroes:
		hero.set_present(shows_classes, duration * 0.4)
		hero.set_clickable(mode == Mode.CREATION)
	for hero: HeroActor in _slot_heroes:
		hero.set_present(mode == Mode.ROSTER, duration * 0.5)
	match mode:
		Mode.LOGIN:
			for index: int in _class_heroes.size():
				_class_heroes[index].move_to(CAMP_PLACES[_classes[index].id], duration)
				_class_heroes[index].rest(duration)
		Mode.ROSTER:
			_refresh_slots()
			select_slot(selected_slot, 0.0)
		Mode.CREATION:
			_creation.start(App.get_character_names())
			# Vindo do login os heróis caminham; vindo dos personagens já surgem em fila.
			select_class(selected_class, duration if moves_camera else 0.0)
	_login.set_present(mode == Mode.LOGIN, duration)
	_roster.set_present(mode == Mode.ROSTER, duration)
	_creation.set_present(mode == Mode.CREATION, duration)


func _move_camera(target: float, duration: float) -> void:
	if _camera != null:
		_camera.kill()
	if duration <= 0.0:
		_stage.view = target
		return
	_camera = create_tween()
	_camera.tween_property(_stage, ^"view", target, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func _create_heroes() -> void:
	for index: int in _classes.size():
		var hero: HeroActor = _add_hero()
		hero.show_class(_classes[index])
		hero.position = CAMP_PLACES[_classes[index].id]
		hero.chosen.connect(_on_class_chosen.bind(index))
		_class_heroes.append(hero)
	selected_class = floori(_classes.size() / 2.0)
	for slot: int in ContentDB.rules.character_slots:
		var hero: HeroActor = _add_hero()
		hero.chosen.connect(_on_slot_chosen.bind(slot))
		_slot_heroes.append(hero)


func _add_hero() -> HeroActor:
	var hero: HeroActor = HERO_SCENE.instantiate() as HeroActor
	_hero_layer.add_child(hero)
	return hero


func _refresh_slots() -> void:
	for slot: int in _slot_heroes.size():
		var character: CharacterData = App.get_character_in_slot(slot)
		if character == null:
			_slot_heroes[slot].show_empty(&"ROSTER_EMPTY_CAPTION")
		else:
			_slot_heroes[slot].show_character(character)


func _on_class_chosen(index: int) -> void:
	if index != selected_class:
		select_class(index)


## Tocar em uma vaga livre já abre a criação.
func _on_slot_chosen(slot: int) -> void:
	if _roster.is_dialog_open() or _is_busy:
		return
	if slot != selected_slot:
		select_slot(slot)
	if App.get_character_in_slot(slot) == null:
		open_creation()


## O nome da classe e a vaga livre são montados no código, e não por chave.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and mode == Mode.ROSTER:
		_refresh_slots()
		select_slot(selected_slot, 0.0)


## A vaga preferida, se ocupada; senão, a do primeiro personagem.
func _find_slot_to_show(preferred: int) -> int:
	if App.get_character_in_slot(preferred) != null or App.characters.is_empty():
		return preferred
	return App.characters[0].slot


func _get_line_place(index: int, count: int, spacing: float, is_chosen: bool) -> Vector2:
	var middle: float = (count - 1) / 2.0
	return Vector2(
		LINE_CENTER_X + (index - middle) * spacing, LINE_Y + (SELECTED_STEP if is_chosen else 0.0)
	)


func _start_benchmark() -> void:
	App.run_config = RunConfig.new(&"sorcerer", 1)
	App.run_config.is_benchmark = true
	_leave_to(RUN_SCENE)


func _leave_to(scene_path: String) -> void:
	_is_busy = true
	var tween: Tween = create_tween()
	tween.tween_property(_fade, ^"color:a", 1.0, 0.35)
	tween.tween_callback(SceneRouter.go_to.bind(scene_path))
