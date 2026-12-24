class_name HuntController
extends RunController
## Uma ida à área de caça: mesma luta das masmorras, sem waves nem fim. O que se
## ganha é gravado de tempos em tempos; sair ou fechar o jogo não perde nada.

const MAP_SCENE: PackedScene = preload("res://src/run/hunt/hunt_map.tscn")
const SAVE_INTERVAL: float = 45.0
const RIFT_WAIT: Vector2 = Vector2(150.0, 260.0)
const RIFT_OPEN: float = 75.0
const RIFT_CHANCE_SKILLS: Array[StringName] = [
	&"fireball", &"poison_cloud", &"holy_nova", &"whirlwind", &"palm_wave",
]
const TEXTURES: Dictionary[HuntObject.Kind, String] = {
	HuntObject.Kind.EXIT: "res://assets/hunt/exit.png",
	HuntObject.Kind.STAIRS_DOWN: "res://assets/hunt/stairs_down.png",
	HuntObject.Kind.STAIRS_UP: "res://assets/hunt/stairs_up.png",
	HuntObject.Kind.RIFT: "res://assets/hunt/rift.png",
	HuntObject.Kind.NPC: "res://assets/village/npc_hunter.png",
	HuntObject.Kind.LOST: "res://assets/village/npc_lost.png",
}

var area: HuntAreaDefinition
var hunt: HuntState
var map: HuntMap
var rift: RiftDefinition
## Segundos que restam na fenda.
var rift_left: float = 0.0
var objects: Array[HuntObject] = []

var _save_wait: float = SAVE_INTERVAL
var _rift_object: HuntObject
var _rift_offer: RiftDefinition
var _is_leaving: bool = false
var _is_saving: bool = false
## Trechos que ainda não foram gravados.
var _unsaved: Array[RunResult] = []

@onready var director: HuntDirector = %Director
@onready var _tutorial: TutorialGuide = %TutorialGuide
@onready var _hunt_hud: HuntHud = %HuntHud
@onready var _quest_panel: QuestPanel = %QuestPanel


func _create_arena(_definition: ArenaDefinition) -> void:
	map = MAP_SCENE.instantiate() as HuntMap
	map.build(area, hunt.floor_number, rift != null, config.run_seed)
	arena = map
	arena.name = "Arena"
	add_child(arena)
	move_child(arena, 0)
	(%Tint as CanvasModulate).color = area.tint
	(%Atmosphere as AtmosphereParticles).setup(area.atmosphere)


func _get_arena_definition() -> ArenaDefinition:
	hunt = config.hunt
	area = ContentDB.get_hunt(hunt.area_id)
	if not hunt.rift_id.is_empty():
		rift = ContentDB.get_rift(hunt.rift_id)
		rift_left = rift.duration
	return area


func _start_mode(_definition: ArenaDefinition) -> void:
	waves.process_mode = Node.PROCESS_MODE_DISABLED
	player.global_position = _get_arrival()
	player.reset_physics_interpolation()
	player.health.setup(player.health.maximum)
	player.health.current = maxf(1.0, player.health.maximum * hunt.health_ratio)
	camera.reset_smoothing()
	director.charge = App.character.get_metric(area.get_boss_charge_stat()) if App.character != null else 0
	director.setup(self, area, rift)
	director.boss_arrived.connect(_on_boss_arrived)
	director.boss_arrived.connect(waves.boss_arrived.emit)
	director.boss_defeated.connect(_on_hunt_boss_defeated)
	enemies.slayer = config.slayer
	if rift == null:
		_place_objects()
		state.add_event(QuestEvent.reach(area.id, hunt.floor_number))
	else:
		_start_rift()
	_quest_panel.closed.connect(_on_quests_closed)
	_quest_panel.experience_gained.connect(experience.add)
	_hunt_hud.setup(self)
	_hunt_hud.interact_requested.connect(interact)
	loot.collected.connect(func(drop: LootManager.Drop) -> void:
		if drop.kind == LootManager.Kind.QUEST:
			state.add_event(drop.quest.get_event())
	)
	if rift == null and App.character != null:
		_tutorial.step_changed.connect(_on_tutorial_step)
		_tutorial.finished.connect(_on_tutorial_finished)
		_tutorial.setup(App.character, TutorialStep.Where.HUNT, self, _get_tutorial_target)
		loot.collected.connect(func(drop: LootManager.Drop) -> void:
			if drop.kind == LootManager.Kind.ITEM:
				_tutorial.notify(TutorialStep.Goal.PICK_UP)
		)
	_banner.show_text(tr(rift.name_key if rift != null else area.name_key), 2.0)
	_banner.set_detail(tr(rift.description_key) if rift != null else tr(&"HUNT_FLOOR").format({
		"floor": hunt.floor_number, "level": config.dungeon_level,
	}))


func _get_arrival() -> Vector2:
	if rift != null:
		return map.camp
	match hunt.arrival:
		HuntState.Arrival.STAIRS_BOTTOM:
			return map.stairs_up + Vector2(0, 90)
		HuntState.Arrival.STAIRS_TOP:
			return map.stairs_down + Vector2(0, 90)
		HuntState.Arrival.RIFT_EXIT:
			return hunt.rift_position
	return map.camp + Vector2(0, 40)


func _place_objects() -> void:
	if hunt.floor_number == 1:
		_add_object(HuntObject.Kind.EXIT, map.camp + Vector2(-150, -40))
		var tent: Sprite2D = Sprite2D.new()
		tent.texture = load("res://assets/hunt/tent.png") as Texture2D
		tent.scale = Vector2.ONE * 0.6
		tent.position = map.camp + Vector2(130, -60)
		tent.offset.y = -100.0
		add_child(tent)
		_add_object(HuntObject.Kind.NPC, map.camp + Vector2(30, -60), 0.42)
	else:
		_add_object(HuntObject.Kind.STAIRS_UP, map.stairs_up)
	if hunt.floor_number < area.floor_levels.size():
		_add_object(HuntObject.Kind.STAIRS_DOWN, map.stairs_down)
	for quest: QuestDefinition in _get_quests_here(QuestDefinition.Kind.FIND):
		if App.character.quests.get(quest.id, 0) < quest.count:
			_add_object(HuntObject.Kind.LOST, map.hideout, 0.42).mark = "!"
			break
	_refresh_marks()


func _add_object(kind: HuntObject.Kind, point: Vector2, scale_factor: float = 0.5) -> HuntObject:
	var object: HuntObject = HuntObject.create(kind, load(TEXTURES[kind]) as Texture2D, point, scale_factor)
	add_child(object)
	objects.append(object)
	object.tree_exiting.connect(objects.erase.bind(object))
	return object


## Quests em andamento deste tipo que acontecem neste andar.
func _get_quests_here(kind: QuestDefinition.Kind) -> Array[QuestDefinition]:
	return config.active_quests.filter(func(quest: QuestDefinition) -> bool:
		return quest.kind == kind and quest.area_id == area.id and quest.floor_number == hunt.floor_number
	)


func _refresh_marks() -> void:
	for object: HuntObject in objects:
		if object.kind == HuntObject.Kind.NPC and App.character != null:
			object.mark = "!" if App.quests.has_news(App.character, area.id) else ""


func _physics_process(delta: float) -> void:
	super(delta)
	if state.is_over:
		return
	_save_wait -= delta
	if _save_wait <= 0.0:
		_save_wait = SAVE_INTERVAL
		save_progress()
	if rift != null:
		rift_left -= delta
		if rift_left <= 0.0:
			_finish_rift()
	else:
		_update_rift_offer(delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact") and not _quest_panel.visible:
		get_viewport().set_input_as_handled()
		interact()
		return
	super(event)


func _pause() -> void:
	if _tutorial.is_blocking():
		return
	if _quest_panel.visible:
		_quest_panel.go_back()
	elif not _is_leaving:
		super()


## O objeto ao alcance do personagem, ou null.
func get_nearest_object() -> HuntObject:
	var nearest: HuntObject = null
	var best: float = HuntObject.REACH
	for object: HuntObject in objects:
		var distance: float = object.position.distance_to(player.position)
		if distance < best:
			best = distance
			nearest = object
	return nearest


func interact() -> void:
	var object: HuntObject = get_nearest_object()
	if object == null or state.is_over or get_tree().paused:
		return
	match object.kind:
		HuntObject.Kind.EXIT:
			_leave_hunt()
		HuntObject.Kind.STAIRS_DOWN:
			_travel(hunt.floor_number + 1, HuntState.Arrival.STAIRS_BOTTOM)
		HuntObject.Kind.STAIRS_UP:
			_travel(hunt.floor_number - 1, HuntState.Arrival.STAIRS_TOP)
		HuntObject.Kind.RIFT:
			hunt.rift_id = _rift_offer.id
			hunt.rift_position = player.position
			_travel(hunt.floor_number, HuntState.Arrival.RIFT_EXIT)
		HuntObject.Kind.NPC:
			await save_progress()
			get_tree().paused = true
			_quest_panel.show_giver(area.id)
		HuntObject.Kind.LOST:
			for quest: QuestDefinition in _get_quests_here(QuestDefinition.Kind.FIND):
				state.add_event(quest.get_event())
			effects.show_text(object.position + Vector2(0, -90), tr(&"HUNT_FOUND"), Color(1.0, 0.86, 0.45))
			Audio.play(&"objective_step")
			object.queue_free()
			save_progress()


func _on_quests_closed() -> void:
	get_tree().paused = false
	config.active_quests = App.quests.get_active(App.character)
	_refresh_marks()
	_hunt_hud.refresh_quests()


## Muda de andar ou de mapa: grava tudo antes de sair.
func _travel(floor_number: int, arrival: HuntState.Arrival) -> void:
	if _is_leaving:
		return
	_is_leaving = true
	state.is_over = true
	player.is_safe = true
	director.stop()
	Audio.play(&"rift_open" if rift != null or not hunt.rift_id.is_empty() else &"stairs")
	hunt.health_ratio = player.health.current / player.health.maximum
	loot.collect_all()
	await save_progress()
	hunt.floor_number = floor_number
	hunt.arrival = arrival
	App.prepare_hunt(hunt)
	SceneRouter.go_to(scene_file_path)


## Grava o que foi ganho até aqui e zera a contagem local.
func save_progress(is_last: bool = false) -> void:
	if App.character == null or config.character_id.is_empty():
		return
	while _is_saving:
		await get_tree().process_frame
	_is_saving = true
	var part: RunResult = RunResult.from_run(state, config, false, 0)
	part.run_id = Crypto.new().generate_random_bytes(12).hex_encode()
	part.is_hunt = true
	part.is_last = is_last
	part.floor_number = hunt.floor_number
	part.boss_charge = director.charge
	state.clear_gains()
	_unsaved.append(part)
	while not _unsaved.is_empty():
		var error: Error = await App.complete_run(_unsaved[0])
		if error != OK and error != ERR_ALREADY_EXISTS:
			break
		hunt.add_total(_unsaved.pop_front())
	_is_saving = false
	_hunt_hud.refresh()


## Explicação final para o jogo; o passo do loot garante uma peça por perto.
func _on_tutorial_step(step: TutorialStep) -> void:
	get_tree().paused = _tutorial.is_blocking()
	if step.goal == TutorialStep.Goal.PICK_UP:
		var request: ItemRoller.Request = ItemRoller.Request.new()
		request.class_id = config.class_id
		request.minimum_rarity = ItemRarityTable.Rarity.UNCOMMON
		request.maximum_rarity = ItemRarityTable.Rarity.UNCOMMON
		var side: float = 1.0 if player.position.x < arena.get_walkable_area().get_center().x else -1.0
		loot.drop_item(ItemRoller.roll(ContentDB.items, request, state.loot_rng), player.position + Vector2(210.0 * side, 0))


func _on_tutorial_finished() -> void:
	get_tree().paused = false


## O monstro mais próximo, ou a peça no chão.
func _get_tutorial_target(step: TutorialStep) -> Vector2:
	var best: Vector2 = Vector2.INF
	if step.goal == TutorialStep.Goal.KILL:
		for enemy: Enemy in enemies.enemies:
			if not enemy.health.is_dead and (best == Vector2.INF or enemy.position.distance_to(player.position) < best.distance_to(player.position)):
				best = enemy.position
	elif step.goal == TutorialStep.Goal.PICK_UP:
		for drop: LootManager.Drop in loot.drops:
			if drop.kind == LootManager.Kind.ITEM:
				best = drop.position
	return best


func _update_rift_offer(delta: float) -> void:
	if is_instance_valid(_rift_object) or enemies.boss != null or _tutorial.step != null:
		return
	hunt.rift_wait -= delta
	if hunt.rift_wait > 0.0:
		return
	hunt.rift_wait = state.spawn_rng.randf_range(RIFT_WAIT.x, RIFT_WAIT.y)
	for _attempt: int in 20:
		var point: Vector2 = player.position + Vector2.from_angle(state.spawn_rng.randf() * TAU) * state.spawn_rng.randf_range(320.0, 620.0)
		if enemies.is_blocked(point, 50.0) or point.distance_to(map.camp) < 300.0:
			continue
		var rifts: Array[RiftDefinition] = ContentDB.get_all_rifts()
		_rift_offer = rifts[state.spawn_rng.randi() % rifts.size()]
		_rift_object = _add_object(HuntObject.Kind.RIFT, point)
		_rift_object.time_left = RIFT_OPEN
		_rift_object.tint(_rift_offer.color)
		_banner.show_text(tr(_rift_offer.name_key), 1.8)
		_banner.set_detail(tr(&"HUNT_RIFT_OPENED"))
		Audio.play_at(&"rift_open", point)
		return


func get_rift_offer() -> RiftDefinition:
	return _rift_offer if is_instance_valid(_rift_object) else null


func _start_rift() -> void:
	(%Tint as CanvasModulate).color = area.tint.lerp(rift.color, 0.35)
	if rift.is_dark:
		(%Tint as CanvasModulate).color = Color(0.09, 0.1, 0.16)
		(%Lantern as PointLight2D).show()
	var skills: Array[StringName] = RIFT_CHANCE_SKILLS.duplicate()
	for _index: int in rift.random_skills:
		var id: StringName = skills.pop_at(state.spawn_rng.randi() % skills.size())
		player.loadout.add(ContentDB.get_weapon(id))


## Resistiu até o fim: ganha o prêmio e volta ao mapa.
func _finish_rift() -> void:
	state.add_event(QuestEvent.RIFT)
	for _index: int in 3:
		loot.roll(LootRules.Source.ELITE, player.position)
	loot.roll(LootRules.Source.MINIBOSS, player.position)
	Audio.play(&"wave_clear")
	leave_rift()


func leave_rift() -> void:
	hunt.rift_id = &""
	_travel(hunt.floor_number, HuntState.Arrival.RIFT_EXIT)


func announce_boss_waking(boss: BossDefinition) -> void:
	_banner.show_text(tr(&"HUNT_BOSS_WAKING"), 2.6)
	_banner.set_detail(tr(boss.name_key))
	Audio.play(&"rumble")
	camera.shake(10.0)


## A caça continua depois do world boss.
func _on_hunt_boss_defeated(boss: Boss) -> void:
	_boss_bar.close()
	camera.focus_on(null)
	Audio.play(&"boss_death")
	Audio.play_music(area.music, 1.2)
	_banner.show_text(tr(&"HUNT_BOSS_DEFEATED").format({"name": tr(boss.boss.name_key)}), 2.6)
	save_progress.call_deferred()


func _drop_boss_loot(boss: Boss) -> void:
	super(boss)
	if area.boss_item != null and state.loot_rng.randf() < area.boss_item_chance:
		loot.drop_item(ItemRoller.create(
			ContentDB.items, area.boss_item, ItemRarityTable.Rarity.LEGENDARY, config.dungeon_level, state.loot_rng
		), boss.position)


func _on_enemy_killed(enemy: Enemy) -> void:
	super(enemy)
	_tutorial.notify(TutorialStep.Goal.KILL)
	if enemy.is_elite:
		state.add_event(QuestEvent.RARE)
	for quest: QuestDefinition in config.active_quests:
		if (
			quest.kind == QuestDefinition.Kind.COLLECT and quest.target_id == enemy.definition.id
			and get_quest_progress(quest) < quest.count and state.loot_rng.randf() < quest.collect_chance
		):
			loot.drop_quest(quest, enemy.position)


## Já gravado mais o que ainda está na mão.
func get_quest_progress(quest: QuestDefinition) -> int:
	return mini(quest.count, App.character.quests.get(quest.id, 0) + state.events.get(quest.get_event(), 0))


func _get_experience_multiplier() -> float:
	return area.loot.experience * (rift.loot.experience if rift != null else 1.0)


func _get_monster_experience(enemy: Enemy) -> float:
	return enemy.definition.experience


func get_loot_profiles() -> Array[LootProfile]:
	var profiles: Array[LootProfile] = [area.loot]
	if rift != null:
		profiles.append(rift.loot)
	return profiles


func get_markers() -> Array[Marker]:
	var markers: Array[Marker] = []
	for object: HuntObject in objects:
		match object.kind:
			HuntObject.Kind.RIFT:
				markers.append(Marker.new(object.position, _rift_offer.color, load("res://assets/hunt/rift_icon.png")))
			HuntObject.Kind.STAIRS_DOWN, HuntObject.Kind.STAIRS_UP:
				markers.append(Marker.new(object.position, Color(0.75, 0.8, 0.78), load(TEXTURES[object.kind])))
			HuntObject.Kind.EXIT:
				markers.append(Marker.new(object.position, Color(0.62, 0.85, 0.52), load(TEXTURES[object.kind])))
			HuntObject.Kind.LOST:
				markers.append(Marker.new(object.position, Color(1.0, 0.84, 0.35), load("res://assets/hunt/journal.png")))
	return markers


## Sair pela pausa ou pela placa: volta para a vila com tudo.
func _leave_hunt() -> void:
	if _is_leaving:
		return
	_is_leaving = true
	state.is_over = true
	director.stop()
	loot.collect_all()
	await save_progress(true)
	_leave()


func _abandon() -> void:
	_leave_hunt()


## Só o personagem cair encerra a caça.
func _complete(_is_victory: bool) -> RunResult:
	director.stop()
	loot.collect_all()
	App.progress.achievement_unlocked.connect(_end_panel.add_achievement)
	await save_progress(true)
	App.progress.achievement_unlocked.disconnect(_end_panel.add_achievement)
	hunt.total.is_hunt = true
	hunt.total.arena_id = area.id
	hunt.total.floor_number = hunt.floor_number
	hunt.total.dungeon_level = config.dungeon_level
	return hunt.total


## De volta ao acampamento, em uma sessão nova.
func _restart() -> void:
	var next: HuntState = HuntState.new()
	next.area_id = area.id
	App.prepare_hunt(next)
	SceneRouter.go_to(scene_file_path)
