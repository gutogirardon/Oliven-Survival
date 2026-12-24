extends GutTest
## A caça de verdade: mapa, tocas, gravação, andares, fendas, quests e world boss.

const HUNT_SCENE: PackedScene = preload("res://src/run/hunt/hunt.tscn")
const SAVE_DIR: String = "user://test_hunt"

var _hunt: HuntController


func before_each() -> void:
	App.character_repository = LocalCharacterRepository.new(SAVE_DIR)
	await App.start_session()
	for old: CharacterData in App.characters.duplicate():
		await App.delete_character(old)
	await App.create_character(0, "Mira", &"knight")
	App.character = App.characters[0]


func after_each() -> void:
	if is_instance_valid(_hunt):
		_hunt.free()
	App.end_session()
	App.character_repository = LocalCharacterRepository.new()


func test_every_floor_is_built_with_free_landmarks() -> void:
	for area: HuntAreaDefinition in ContentDB.get_all_hunts():
		for floor_number: int in area.floor_levels.size():
			var map: HuntMap = (load("res://src/run/hunt/hunt_map.tscn") as PackedScene).instantiate() as HuntMap
			map.build(area, floor_number + 1)
			add_child(map)
			assert_gt(map.dens.size(), 14, "%s %d" % [area.id, floor_number + 1])
			for place: Vector2 in [map.camp, map.stairs_up, map.stairs_down, map.hideout, map.get_player_spawn()]:
				assert_true(map.get_walkable_area().grow(-40.0).has_point(place), area.id)
				assert_false(map.get_obstacles().is_blocked(place, 40.0), "%s %d" % [area.id, floor_number + 1])
			assert_gt(map.camp.distance_to(map.stairs_down), 1800.0)
			if floor_number == 0:
				assert_true(_is_connected(map), "%s: dá para andar por tudo" % area.id)
			map.free()


func test_map_is_always_the_same_place() -> void:
	var dens: Array[PackedVector2Array] = []
	for _index: int in 2:
		var map: HuntMap = (load("res://src/run/hunt/hunt_map.tscn") as PackedScene).instantiate() as HuntMap
		map.build(ContentDB.get_hunt(&"cave"), 2)
		dens.append(map.dens)
		map.free()
	assert_eq(dens[0], dens[1])


func test_monsters_wait_wake_up_and_come_back() -> void:
	await _start(&"meadow")
	_hunt.player.weapons.set_physics_process(false)
	await wait_physics_frames(30)
	assert_gt(_hunt.enemies.alive_count, 8, "tocas próximas povoadas")
	assert_true(_hunt.enemies.alive_count <= HuntDirector.MAX_ALIVE)
	var enemy: Enemy = _hunt.enemies.enemies[0]
	assert_false(enemy.is_awake)
	assert_gt(enemy.position.distance_to(_hunt.player.position), 500.0, "nada nasce na cara do jogador")
	_hunt.player.health.setup(1.0e9)
	_hunt.player.position = enemy.position + Vector2(200, 0)
	await wait_physics_frames(5)
	assert_true(enemy.is_awake)
	var den: int = enemy.den
	for other: Enemy in _hunt.enemies.enemies.duplicate():
		if other.den == den:
			_hunt.enemies.damage_flat(other, 1.0e9)
	assert_false(_hunt.director._dens[den].is_awake)
	_hunt.director._dens[den].wait = 0.0
	var place: Vector2 = _hunt.director._dens[den].position
	_hunt.player.position = place + Vector2(1100.0 if place.x < 2100.0 else -1100.0, 0)
	_hunt.camera.reset_smoothing()
	await wait_physics_frames(30)
	assert_true(_hunt.director._dens[den].is_awake, "a toca renasce longe dos olhos")


func test_gains_are_saved_during_the_hunt() -> void:
	await _start(&"cave")
	var character: CharacterData = App.character
	var coins: int = character.coins
	for _index: int in 40:
		_kill(&"horned_digger")
	_hunt.loot.collect_all()
	await _hunt.save_progress()
	assert_eq(character.get_metric(&"kills_horned_digger"), 40)
	assert_eq(_hunt.state.kills, 0)
	assert_gt(character.coins, coins, "olivas caem no chão")
	assert_gt(character.experience + character.level, 1)
	assert_eq(character.get_metric(&"runs"), 0)
	assert_eq(character.get_metric(&"depth_cave"), 1)
	assert_eq(character.get_metric(&"charge_cave"), 40)
	assert_eq(_hunt.experience.level, character.level, "o nível na tela é o gravado")
	assert_eq(_hunt.experience.current, character.experience)
	await _hunt.save_progress()
	assert_eq(character.get_metric(&"kills_horned_digger"), 40, "nada conta duas vezes")
	assert_eq(character.get_metric(&"hunts"), 0)
	await _hunt.save_progress(true)
	assert_eq(character.get_metric(&"hunts"), 1)


func test_bestiary_gives_the_card_the_bonus_and_the_title() -> void:
	App.character.stats[&"kills_common"] = 499
	await _start(&"meadow")
	_kill(&"common")
	await _hunt.save_progress()
	assert_true(App.character.collection.has(&"monster_common"))
	_kill(&"common")
	await _hunt.save_progress()
	assert_eq(App.character.card_copies.get(&"monster_common", 0), 0, "a carta vem uma vez só")
	assert_true(App.progress.get_slayer(App.character).is_empty())
	App.character.stats[&"kills_common"] = 1000
	assert_almost_eq(App.progress.get_slayer(App.character)[&"common"], 0.1, 0.001)
	App.character.stats[&"kills_common"] = 5000
	assert_almost_eq(App.progress.get_slayer(App.character)[&"common"], 0.2, 0.001)
	assert_eq(App.progress.get_bestiary_tier(App.character, ContentDB.get_enemy(&"common")), BestiaryRules.Tier.TITLE)
	_hunt.enemies.slayer = App.progress.get_slayer(App.character)
	var hits: Array[float] = []
	for id: StringName in [&"common", &"slime_green"]:
		var enemy: Enemy = _hunt.enemies.spawn(ContentDB.get_enemy(id), _hunt.player.position + Vector2(400, 0))
		enemy.health.setup(1.0e6)
		_hunt.player.stats.set_source(&"no_crit", [StatModifier.new(StatBlock.Stat.CRIT_CHANCE, StatModifier.Operation.FLAT, -1.0)])
		_hunt.enemies.damage(enemy, _hunt.player.loadout.get_stats(_hunt.player.loadout.attacks[0]), Vector2.RIGHT)
		hits.append(1.0e6 - enemy.health.current)
	assert_almost_eq(hits[0] / hits[1], 1.2, 0.01)


func test_quests_from_accept_to_reward() -> void:
	var character: CharacterData = App.character
	var kill: QuestDefinition = ContentDB.get_quest(&"meadow_kill")
	var collect: QuestDefinition = ContentDB.get_quest(&"meadow_collect")
	character.level = 2
	assert_true(App.quests.has_news(character, &"meadow"))
	assert_eq(await App.quests.accept(character, kill), OK)
	assert_eq(await App.quests.accept(character, collect), OK)
	assert_ne(await App.quests.claim(character, kill), OK, "ainda não terminou")
	await _start(&"meadow")
	assert_eq(_hunt.config.active_quests.size(), 2)
	for _index: int in 50:
		_kill(&"common")
	for _index: int in 200:
		_kill(&"slime_green")
	_hunt.loot.collect_all()
	assert_eq(_hunt.get_quest_progress(collect), collect.count)
	await _hunt.save_progress()
	assert_eq(QuestService.get_status(character, kill), QuestService.Status.READY)
	var items: int = character.inventory.size()
	assert_eq(await App.quests.claim(character, kill), OK)
	assert_eq(QuestService.get_status(character, kill), QuestService.Status.DONE)
	assert_eq(character.inventory.size(), items + 1)
	assert_eq(character.inventory[-1].rarity, ItemRarityTable.Rarity.EPIC)
	assert_ne(await App.quests.claim(character, kill), OK, "não paga duas vezes")
	var copy: CharacterData = CharacterData.from_dictionary(JSON.parse_string(JSON.stringify(character.to_dictionary())))
	assert_true(copy.quests_done.has(&"meadow_kill"))
	assert_eq(copy.quests[&"meadow_collect"], collect.count)


func test_story_opens_the_locked_areas() -> void:
	var infernal: HuntAreaDefinition = ContentDB.get_hunt(&"infernal")
	assert_false(App.is_hunt_open(infernal))
	assert_eq(QuestService.get_status(App.character, ContentDB.get_quest(&"story_2")), QuestService.Status.LOCKED)
	App.character.quests_done[&"story_5"] = 1
	assert_true(App.is_hunt_open(infernal))


func test_lost_scout_is_on_the_second_floor() -> void:
	App.character.quests[&"story_2"] = 0
	await _start(&"cave", 2)
	var found: HuntObject = null
	for object: HuntObject in _hunt.objects:
		if object.kind == HuntObject.Kind.LOST:
			found = object
	assert_not_null(found)
	_hunt.player.position = found.position + Vector2(0, 50)
	_hunt.interact()
	await wait_process_frames(5)
	assert_eq(App.character.quests[&"story_2"], 1)


func test_world_boss_wakes_up_and_leaves_treasure() -> void:
	await _start(&"cave")
	_hunt.player.weapons.set_physics_process(false)
	_hunt.player.health.setup(1.0e9)
	_hunt.director.charge = _hunt.area.boss_kills - 1
	_kill(&"common")
	for _index: int in 400:
		if _hunt.enemies.boss != null:
			break
		await wait_physics_frames(1)
	var boss: Boss = _hunt.enemies.boss
	assert_not_null(boss)
	assert_eq(boss.boss.id, &"horned_king")
	for _index: int in 1200:
		if not is_instance_valid(boss) or boss.health.is_dead:
			break
		_hunt.enemies.damage_flat(boss, boss.health.maximum)
		await wait_physics_frames(1)
	assert_eq(_hunt.director.charge, 0)
	assert_gt(_hunt.loot.drops.size() + _hunt.state.found_items.size(), 3)
	await wait_physics_frames(200)
	assert_false(_hunt.state.is_over, "a caça continua")
	await _hunt.save_progress()
	assert_eq(App.character.get_metric(&"kills_horned_king"), 1)


func test_rifts_apply_their_rule_and_end() -> void:
	for rift: RiftDefinition in ContentDB.get_all_rifts():
		await _start(&"thorns", 1, rift.id)
		assert_eq(_hunt.rift, rift)
		assert_eq(_hunt.player.loadout.attacks.size() > 3, rift.random_skills > 0 or _hunt.player.loadout.attacks.size() > 3)
		assert_eq((_hunt.get_node("%Lantern") as PointLight2D).visible, rift.is_dark)
		_hunt.player.health.setup(1.0e9)
		await wait_physics_frames(150)
		assert_gt(_hunt.enemies.alive_count + _hunt.state.kills, 3, rift.id)
		_hunt.free()


func test_rift_opens_and_bag_shows_up() -> void:
	await _start(&"meadow")
	_hunt.hunt.rift_wait = 0.0
	await wait_physics_frames(3)
	assert_not_null(_hunt.get_rift_offer())
	assert_eq(_hunt.get_markers().size(), 3, "saída, escada e fenda")
	assert_string_contains((_hunt.get_node("%BagLabel") as Label).text, "0/30")


func test_falling_ends_the_hunt_and_keeps_everything() -> void:
	await _start(&"meadow")
	for _index: int in 30:
		_kill(&"common")
	_hunt.player.hurt(1.0e6)
	await wait_process_frames(10)
	assert_true(_hunt.state.is_over)
	assert_eq(App.character.get_metric(&"kills_common"), 30)
	assert_eq(App.character.get_metric(&"hunts"), 1)
	assert_eq(_hunt.hunt.total.kills, 30)


func _start(area_id: StringName, floor_number: int = 1, rift_id: StringName = &"") -> void:
	var state: HuntState = HuntState.new()
	state.area_id = area_id
	state.floor_number = floor_number
	state.rift_id = rift_id
	App.prepare_hunt(state)
	_hunt = HUNT_SCENE.instantiate() as HuntController
	add_child(_hunt)
	await wait_physics_frames(2)


func _kill(id: StringName) -> void:
	var enemy: Enemy = _hunt.enemies.spawn(ContentDB.get_enemy(id), _hunt.player.position + Vector2(500, 200))
	_hunt.enemies.damage_flat(enemy, 1.0e9)


## Varredura em passos de 48 px: a descida e o esconderijo têm caminho.
func _is_connected(map: HuntMap) -> bool:
	var step: float = 48.0
	var area: Rect2 = map.get_walkable_area().grow(-16.0)
	var start: Vector2i = Vector2i(map.camp / step)
	var seen: Dictionary[Vector2i, bool] = {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + offset
			var point: Vector2 = Vector2(next) * step
			if seen.has(next) or not area.has_point(point) or map.get_obstacles().is_blocked(point, 15.0):
				continue
			seen[next] = true
			queue.append(next)
	return seen.has(Vector2i(map.stairs_down / step)) and seen.has(Vector2i(map.hideout / step))
