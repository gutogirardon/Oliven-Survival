class_name Village
extends Node2D
## Vila: o personagem anda livremente e abre cada lugar ao chegar perto.
## Para mudar o cenário, edite village.tscn; os objetos estão em props/.

const TITLE_SCENE: String = "res://src/ui/title/title_screen.tscn"
const RUN_SCENE: String = "res://src/run/run.tscn"
const HUNT_SCENE: String = "res://src/run/hunt/hunt.tscn"
const MUSIC: String = "res://assets/audio/music/village.ogg"
const AMBIENCE: String = "res://assets/audio/ambience/village.ogg"
const FADE_TIME: float = 0.35

## Quem volta de uma partida reaparece ao lado do portal.
static var arrives_at_portal: bool = false
## Quem volta da caça reaparece ao lado da caçadora.
static var arrives_from_hunt: bool = false

var _nearby: Array[InteractionPoint] = []
var _open_panel: VillagePanel
var _is_leaving: bool = false
var _walked_from: Vector2
var _sounds: WorldSounds = WorldSounds.new()

@onready var hero: VillageHero = %Hero
@onready var _camera: ArenaCamera = %Camera
@onready var _hud: VillageHud = %VillageHud
@onready var _pause_panel: PausePanel = %PausePanel
@onready var _touch: TouchControls = %TouchControls
@onready var _fade: ColorRect = %Fade
@onready var _portal: PortalPanel = %PortalPanel
@onready var _character_panel: CharacterPanel = %CharacterPanel
@onready var _hunt_panel: HuntPanel = %HuntPanel
@onready var _quest_panel: QuestPanel = %QuestPanel
@onready var _journal: JournalPanel = %JournalPanel
@onready var _tutorial: TutorialGuide = %TutorialGuide
@onready var _panels: Dictionary[InteractionPoint.Place, VillagePanel] = {
	InteractionPoint.Place.LIBRARY: %LibraryPanel as VillagePanel,
	InteractionPoint.Place.MERCHANT: %MerchantPanel as VillagePanel,
	InteractionPoint.Place.MONUMENT: %MonumentPanel as VillagePanel,
	InteractionPoint.Place.PORTAL: _portal,
	InteractionPoint.Place.FORGE: %ForgePanel as VillagePanel,
	InteractionPoint.Place.HUNT: _hunt_panel,
}


func _ready() -> void:
	var character: CharacterData = App.character
	hero.setup(ContentDB.get_class_definition(character.class_id), character.name)
	hero.global_position = (
		%PortalSpawn if arrives_at_portal else %HuntSpawn if arrives_from_hunt else %PlazaSpawn
	).global_position
	arrives_at_portal = false
	arrives_from_hunt = false
	hero.reset_physics_interpolation()
	_camera.setup(Rect2(Vector2.ZERO, (%Ground as Sprite2D).get_rect().size * (%Ground as Sprite2D).scale))
	(%Atmosphere as AtmosphereParticles).setup(ArenaDefinition.Atmosphere.LEAVES)
	for point: Node in get_tree().get_nodes_in_group(&"interaction"):
		(point as InteractionPoint).reached.connect(_on_point_reached)
		(point as InteractionPoint).left.connect(_on_point_left)
	for panel: VillagePanel in _panels.values() + [_character_panel, _quest_panel, _journal]:
		panel.closed.connect(_on_panel_closed)
	_hud.character_requested.connect(open_character)
	_hud.setup(character)
	_hud.interact_requested.connect(interact)
	_hud.menu_requested.connect(_pause_panel.open)
	_pause_panel.leave_requested.connect(_leave_to.bind(TITLE_SCENE))
	_portal.departed.connect(_depart)
	_hunt_panel.departed.connect(_depart_hunt)
	_hunt_panel.quests_requested.connect(func() -> void:
		_hunt_panel.close()
		_open_giver()
	)
	_hud.journal_requested.connect(open_journal)
	App.progress.changed.connect(_refresh_news)
	_refresh_news(character)
	SceneRouter.back_requested.connect(_go_back)
	Audio.play_music(MUSIC)
	Audio.play_ambience(AMBIENCE)
	_sounds.configure(hero, &"step_grass", [&"amb_bird", &"amb_bird", &"amb_gust"] as Array[StringName])
	add_child(_sounds)
	_fade.color.a = 1.0
	create_tween().tween_property(_fade, ^"color:a", 0.0, FADE_TIME)
	_tutorial.step_changed.connect(_on_tutorial_step)
	_tutorial.finished.connect(_on_tutorial_finished)
	_pause_panel.tutorial_requested.connect(_replay_tutorial)
	_quest_panel.accepted.connect(_tutorial.notify.bind(TutorialStep.Goal.ACCEPT_QUEST))
	_tutorial.setup(character, TutorialStep.Where.VILLAGE, self, _get_tutorial_target)


func _unhandled_input(event: InputEvent) -> void:
	if _open_panel != null or _is_leaving:
		return
	if _tutorial.is_blocking() and not event.is_action_pressed(&"pause"):
		return
	if event.is_action_pressed(&"interact"):
		get_viewport().set_input_as_handled()
		interact()
	elif event.is_action_pressed(&"inventory"):
		get_viewport().set_input_as_handled()
		open_character()
	elif event.is_action_pressed(&"journal"):
		get_viewport().set_input_as_handled()
		open_journal()
	elif event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		_pause_panel.open()


## Abre o lugar mais próximo.
func interact() -> void:
	var point: InteractionPoint = _get_nearest()
	if point == null or _open_panel != null or _is_leaving:
		return
	Audio.play(&"portal" if point.place == InteractionPoint.Place.PORTAL else &"page")
	_open(_panels[point.place])


## Personagem e inventário, de qualquer lugar da vila.
func open_character() -> void:
	if _open_panel == null and not _is_leaving:
		_open(_character_panel)


func open_journal() -> void:
	if _open_panel == null and not _is_leaving:
		_open(_journal)


func _open_giver() -> void:
	_quest_panel.giver = &"village"
	_open(_quest_panel)


## "!" sobre a caçadora quando há quest nova ou pronta.
func _refresh_news(character: CharacterData) -> void:
	(%HuntNews as Label).visible = App.quests.has_news(character, &"village")


func _open(panel: VillagePanel) -> void:
	_open_panel = panel
	_set_walking(false)
	panel.open()
	for place: InteractionPoint.Place in _panels:
		if _panels[place] == panel:
			_tutorial.notify(TutorialStep.Goal.OPEN_PLACE, 1, place)


func get_open_panel() -> VillagePanel:
	return _open_panel


func _physics_process(_delta: float) -> void:
	_hud.show_prompt(null if _open_panel != null or _tutorial.is_blocking() else _get_nearest())
	if _tutorial.step != null and _tutorial.step.goal == TutorialStep.Goal.MOVE:
		_tutorial.notify(TutorialStep.Goal.MOVE, floori(hero.global_position.distance_to(_walked_from)))
		_walked_from = hero.global_position if hero.global_position.distance_to(_walked_from) >= 1.0 else _walked_from


func _get_nearest() -> InteractionPoint:
	var nearest: InteractionPoint = null
	for point: InteractionPoint in _nearby:
		if nearest == null or (
			point.global_position.distance_squared_to(hero.global_position)
			< nearest.global_position.distance_squared_to(hero.global_position)
		):
			nearest = point
	return nearest


func _set_walking(can_walk: bool) -> void:
	hero.set_physics_process(can_walk)
	_sounds.is_active = can_walk
	hero.stop()
	_touch.process_mode = Node.PROCESS_MODE_ALWAYS if can_walk else Node.PROCESS_MODE_DISABLED
	_touch.modulate.a = 1.0 if can_walk else 0.0


func _on_point_reached(point: InteractionPoint) -> void:
	_nearby.append(point)


func _on_point_left(point: InteractionPoint) -> void:
	_nearby.erase(point)


func _on_panel_closed() -> void:
	_open_panel = null
	if not _is_leaving:
		_set_walking(not _tutorial.is_blocking())


func _go_back() -> void:
	if _open_panel != null:
		_open_panel.go_back()
	elif not _pause_panel.visible:
		_pause_panel.open()


## Explicações param o personagem e levam a câmera até o lugar.
func _on_tutorial_step(step: TutorialStep) -> void:
	_walked_from = hero.global_position
	# Um pouco abaixo do lugar: a caixa de texto ocupa o pé da tela.
	_camera.showcase = _get_tutorial_target(step) + Vector2(0, 60) if _tutorial.is_blocking() else Vector2.INF
	if _open_panel == null:
		_set_walking(not _tutorial.is_blocking())


func _on_tutorial_finished() -> void:
	_camera.showcase = Vector2.INF
	if _open_panel == null and not _is_leaving:
		_set_walking(true)


func _get_tutorial_target(step: TutorialStep) -> Vector2:
	if step.place < 0 or _open_panel != null:
		return Vector2.INF
	for point: Node in get_tree().get_nodes_in_group(&"interaction"):
		if (point as InteractionPoint).place == step.place:
			return (point as InteractionPoint).global_position
	return Vector2.INF


func _replay_tutorial() -> void:
	await App.progress.set_tutorial_step(App.character, 0)
	_tutorial.resume()


func _depart(arena_id: StringName, dungeon_level: int, starts_at_boss: bool) -> void:
	if _is_leaving:
		return
	App.prepare_run(arena_id, dungeon_level, starts_at_boss)
	arrives_at_portal = true
	Audio.play(&"portal")
	_leave_to(RUN_SCENE)


func _depart_hunt(area_id: StringName, floor_number: int) -> void:
	if _is_leaving:
		return
	var hunt: HuntState = HuntState.new()
	hunt.area_id = area_id
	hunt.floor_number = floor_number
	_tutorial.notify(TutorialStep.Goal.DEPART)
	App.prepare_hunt(hunt)
	arrives_from_hunt = true
	Audio.play(&"portal")
	_leave_to(HUNT_SCENE)


func _leave_to(scene_path: String) -> void:
	if _is_leaving:
		return
	_is_leaving = true
	_set_walking(false)
	var tween: Tween = create_tween()
	tween.tween_property(_fade, ^"color:a", 1.0, FADE_TIME)
	tween.tween_callback(SceneRouter.go_to.bind(scene_path))
