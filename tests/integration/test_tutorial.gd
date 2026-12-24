extends GutTest
## Tutorial: do convite à primeira caçada, e pular em qualquer passo.

const VILLAGE_SCENE: PackedScene = preload("res://src/village/village.tscn")
const HUNT_SCENE: PackedScene = preload("res://src/run/hunt/hunt.tscn")
const TITLE_SCENE: PackedScene = preload("res://src/ui/title/title_screen.tscn")

var _village: Village
var _guide: TutorialGuide


func before_each() -> void:
	App.character_repository = LocalCharacterRepository.new("user://test_tutorial")
	await App.start_session()
	for old: CharacterData in App.characters.duplicate():
		await App.delete_character(old)


func after_each() -> void:
	get_tree().paused = false
	App.end_session()
	App.character_repository = LocalCharacterRepository.new()


func test_new_character_is_offered_the_tutorial() -> void:
	var title: TitleScreen = TITLE_SCENE.instantiate() as TitleScreen
	add_child_autofree(title)
	await title.sign_in()
	await title.create_character("Mira")
	var dialog: AskDialog = title.get_node("%TutorialDialog") as AskDialog
	assert_true(dialog.visible)
	(dialog.get_node("%Cancel") as Button).pressed.emit()
	assert_false(dialog.visible)
	assert_eq(App.characters[0].tutorial_step, CharacterData.TUTORIAL_DONE)
	assert_eq(title.mode, TitleScreen.Mode.ROSTER)


func test_steps_are_written_and_point_to_real_things() -> void:
	await _enter_village(0)
	for step: TutorialStep in TutorialGuide.DEFINITION.steps:
		for key: StringName in [step.title_key, step.text_key]:
			assert_ne(tr(key), String(key))
		if step.where == TutorialStep.Where.VILLAGE:
			for path: NodePath in step.controls:
				assert_true(_village.get_node_or_null(path) is Control, str(path))


func test_whole_village_tour() -> void:
	await _enter_village(0)
	assert_true(_guide.visible)
	assert_false(_village.hero.is_physics_processing(), "parado enquanto explica")
	_village.interact()
	_guide.advance()
	assert_eq(_guide.step.goal, TutorialStep.Goal.MOVE)
	assert_true(_village.hero.is_physics_processing())
	Input.action_press(&"move_right")
	for _index: int in 180:
		if _guide.step.goal != TutorialStep.Goal.MOVE:
			break
		await wait_physics_frames(1)
	Input.action_release(&"move_right")
	var seen: Array[int] = []
	while _guide.is_blocking():
		if _guide.step.place >= 0:
			seen.append(_guide.step.place)
		_guide.advance()
	assert_eq(seen.size(), 6, "os seis lugares")
	assert_eq(_guide.step.goal, TutorialStep.Goal.OPEN_PLACE)
	_village.hero.global_position = _village._get_tutorial_target(_guide.step)
	await wait_physics_frames(4)
	_village.interact()
	assert_eq(_guide.step.goal, TutorialStep.Goal.ACCEPT_QUEST)
	(_village.get_node("%HuntPanel").get_node("%OpenQuests") as Button).pressed.emit()
	await (_village.get_node("%QuestPanel") as QuestPanel)._accept(ContentDB.get_quest(&"story_1"))
	assert_eq(_guide.step.goal, TutorialStep.Goal.DEPART)
	assert_eq(App.character.tutorial_step, 12)


func test_skip_ends_it_for_good_and_can_be_replayed() -> void:
	await _enter_village(3)
	(_guide.get_node("%TutorialSkip") as Button).pressed.emit()
	assert_false(_guide.visible)
	assert_true(_village.hero.is_physics_processing())
	assert_eq(App.character.tutorial_step, CharacterData.TUTORIAL_DONE)
	await _village._replay_tutorial()
	assert_true(_guide.visible)
	assert_eq(_guide.step, TutorialGuide.DEFINITION.steps[0])


func test_hunt_steps_teach_combat_and_loot() -> void:
	await App.create_character(0, "Mira", &"knight")
	App.character = App.characters[0]
	App.character.tutorial_step = 13
	var state: HuntState = HuntState.new()
	state.area_id = &"meadow"
	App.prepare_hunt(state)
	var hunt: HuntController = HUNT_SCENE.instantiate() as HuntController
	add_child_autofree(hunt)
	await wait_physics_frames(20)
	_guide = hunt.get_node("%TutorialGuide") as TutorialGuide
	assert_eq(_guide.step.goal, TutorialStep.Goal.KILL)
	assert_ne(hunt._get_tutorial_target(_guide.step), Vector2.INF, "aponta um monstro")
	for _index: int in 5:
		hunt.enemies.damage_flat(hunt.enemies.spawn(ContentDB.get_enemy(&"common"), hunt.player.position + Vector2(400, 0)), 1.0e9)
	assert_eq(_guide.step.goal, TutorialStep.Goal.PICK_UP)
	assert_ne(hunt._get_tutorial_target(_guide.step), Vector2.INF)
	hunt.loot.collect_all()
	assert_true(_guide.is_blocking())
	assert_true(get_tree().paused)
	_guide.advance()
	assert_false(get_tree().paused)
	assert_eq(App.character.tutorial_step, CharacterData.TUTORIAL_DONE)


func test_old_characters_never_see_it() -> void:
	await _enter_village(CharacterData.TUTORIAL_DONE)
	assert_false(_guide.visible)
	assert_eq(CharacterData.from_dictionary({"id": "a", "slot": 0, "name": "Velha", "class_id": "knight"}).tutorial_step, -1)


func _enter_village(step: int) -> void:
	await App.create_character(0, "Mira", &"knight")
	App.character = App.characters[0]
	App.character.tutorial_step = step
	_village = VILLAGE_SCENE.instantiate() as Village
	add_child_autofree(_village)
	_guide = _village.get_node("%TutorialGuide") as TutorialGuide
	await wait_physics_frames(3)
