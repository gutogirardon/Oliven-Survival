extends GutTest
## Fluxo completo da tela inicial, com saves em uma pasta só dos testes.

const TITLE_SCENE: PackedScene = preload("res://src/ui/title/title_screen.tscn")
const ROOT: String = "user://test_accounts"
const Mode = TitleScreen.Mode

var _screen: TitleScreen
var _real_repository: CharacterRepository


func before_all() -> void:
	_real_repository = App.character_repository


func before_each() -> void:
	_erase(ROOT)
	App.character_repository = LocalCharacterRepository.new(ROOT)
	App.end_session()


func after_all() -> void:
	_erase(ROOT)
	App.end_session()
	App.character_repository = _real_repository


func test_first_login_goes_to_creation_then_roster() -> void:
	await _open()
	assert_eq(_screen.mode, Mode.LOGIN)
	assert_true(_is_shown("%Login"))
	(_screen.get_node("%Enter") as Button).pressed.emit()
	await wait_seconds(1.6)
	assert_eq(_screen.mode, Mode.CREATION)
	assert_true(_is_shown("%Creation"))
	assert_false(_is_shown("%Login"))
	_screen.select_class(3)
	_type_name("Aldric")
	(_screen.get_node("%Create") as Button).pressed.emit()
	await wait_seconds(1.2)
	assert_eq(_screen.mode, Mode.ROSTER)
	assert_true(_is_shown("%Roster"))
	assert_false(_is_shown("%Creation"))
	assert_eq(App.characters.size(), 1)
	assert_eq(App.characters[0].name, "Aldric")
	assert_eq(App.characters[0].class_id, &"knight")
	assert_eq((_screen.get_node("%CharacterName") as Label).text, "Aldric")


func test_next_login_opens_the_roster_with_saved_characters() -> void:
	await App.start_session()
	await App.create_character(1, "Mira", &"druid")
	App.end_session()
	await _open()
	await _screen.sign_in()
	assert_eq(_screen.mode, Mode.ROSTER)
	assert_eq(_screen.selected_slot, 1)
	assert_eq((_screen.get_node("%CharacterName") as Label).text, "Mira")


func test_three_slots_and_no_more() -> void:
	await App.start_session()
	assert_eq(await App.create_character(0, "Um Dois", &"druid"), OK)
	assert_eq(await App.create_character(1, "Tres", &"monk"), OK)
	assert_eq(await App.create_character(2, "Quatro", &"paladin"), OK)
	assert_ne(await App.create_character(3, "Cinco", &"knight"), OK)
	assert_ne(await App.create_character(0, "Seis", &"knight"), OK, "vaga ocupada")
	assert_eq(App.characters.size(), 3)
	await _open()
	assert_eq(_screen.mode, Mode.ROSTER)
	_screen.open_creation()
	assert_eq(_screen.mode, Mode.ROSTER, "vaga ocupada não abre criação")


func test_invalid_name_stays_on_creation_with_a_message() -> void:
	await App.start_session()
	await App.create_character(0, "Mira", &"druid")
	await _open()
	_screen.select_slot(1)
	_screen.open_creation()
	for bad: String in ["", "  ", "ab", "<b>x</b>", "mira"]:
		_type_name(bad)
		(_screen.get_node("%Create") as Button).pressed.emit()
		await wait_physics_frames(1)
		assert_eq(_screen.mode, Mode.CREATION, bad)
		assert_gt((_screen.get_node("%NameError") as Label).text.length(), 5, bad)
	assert_eq(App.characters.size(), 1)


func test_play_takes_the_selected_character_to_the_village() -> void:
	await App.start_session()
	await App.create_character(0, "Mira", &"druid")
	await App.create_character(2, "Bento", &"paladin")
	await _open()
	assert_null(App.character)
	_screen.select_slot(2)
	_screen.play()
	assert_eq(App.character, App.get_character_in_slot(2))
	# Remove antes de a transição trocar a cena do executor de testes.
	_screen.free()


func test_delete_asks_first_and_frees_the_slot() -> void:
	await App.start_session()
	await App.create_character(0, "Mira", &"druid")
	await _open()
	(_screen.get_node("%DeleteCharacter") as Button).pressed.emit()
	assert_true(_is_shown("%DeleteDialog"))
	assert_eq(App.characters.size(), 1)
	for hero: Node in _screen.get_node("%Heroes").get_children():
		assert_eq((hero as CanvasItem).z_index, 0, "nada pode cobrir a pergunta")
	_screen.go_back()
	assert_false(_is_shown("%DeleteDialog"))
	assert_eq(_screen.mode, Mode.ROSTER, "voltar fecha só a pergunta")
	(_screen.get_node("%DeleteCharacter") as Button).pressed.emit()
	(_screen.get_node("%ConfirmDelete") as Button).pressed.emit()
	await wait_physics_frames(2)
	assert_eq(App.characters.size(), 0)
	assert_eq((await App.character_repository.load_all(App.account.id)).size(), 0)
	assert_eq((_screen.get_node("%RosterAction") as Button).text, "ROSTER_CREATE")


func test_sound_dialog_closes_with_back() -> void:
	await _open()
	(_screen.get_node("%LoginSound") as Button).pressed.emit()
	assert_true(_is_shown("%SoundDialog"))
	_screen.go_back()
	assert_false(_is_shown("%SoundDialog"))
	assert_eq(_screen.mode, Mode.LOGIN)


func test_typing_does_not_change_the_class() -> void:
	await App.start_session()
	await _open()
	_screen.open_creation()
	await wait_seconds(0.9)
	var before: int = _screen.selected_class
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_D
	key.pressed = true
	(_screen.get_node("%NameField") as LineEdit).grab_focus()
	_screen._input(key)
	assert_eq(_screen.selected_class, before)
	(_screen.get_node("%Create") as Button).grab_focus()
	_screen._input(key)
	assert_eq(_screen.selected_class, before + 1)


func test_back_goes_creation_roster_login() -> void:
	await App.start_session()
	await _open()
	_screen.open_creation()
	_screen.go_back()
	assert_eq(_screen.mode, Mode.ROSTER)
	_screen.go_back()
	assert_eq(_screen.mode, Mode.LOGIN)
	assert_null(App.account)
	await wait_seconds(1.6)
	assert_true(_is_shown("%Login"))
	assert_false(_is_shown("%Roster"))


func test_scenery_covers_the_view_in_both_framings() -> void:
	await _open()
	var stage: CampStage = _screen.get_node("%Stage") as CampStage
	for view: float in [0.0, 0.5, 1.0]:
		stage.view = view
		var area: Rect2 = Rect2(stage.position, CampStage.ART_SIZE * stage.scale)
		assert_true(area.grow(0.5).encloses(_screen.get_viewport_rect()), str(view))


func test_password_is_hidden_until_asked_and_never_kept() -> void:
	await _open()
	var password: LineEdit = _screen.get_node("%Password") as LineEdit
	assert_true(password.secret)
	(_screen.get_node("%ShowPassword") as Button).button_pressed = true
	assert_false(password.secret)
	password.text = "abc"
	(_screen.get_node("%Enter") as Button).pressed.emit()
	assert_eq(password.text, "")


func _open() -> void:
	_screen = TITLE_SCENE.instantiate() as TitleScreen
	add_child_autofree(_screen)
	await wait_physics_frames(2)


func _type_name(text: String) -> void:
	(_screen.get_node("%NameField") as LineEdit).text = text


func _is_shown(path: NodePath) -> bool:
	return (_screen.get_node(path) as Control).visible


func _erase(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for folder: String in DirAccess.get_directories_at(path):
		_erase(path.path_join(folder))
	for file: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)
