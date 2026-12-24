extends GutTest
## Equipamentos, encantamentos e loot dentro da partida.

const RUN_SCENE: PackedScene = preload("res://src/run/run.tscn")

var _run: RunController
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func test_guardian_joins_attacks_and_shields() -> void:
	var build: CharacterBuild = CharacterBuild.new()
	for id: StringName in [&"vigil_helmet", &"vigil_armor", &"vigil_gloves", &"vigil_boots"]:
		build.items.append(ItemRoller.create(ContentDB.items, ContentDB.items.bases[id], 2, 1, _rng))
	await _start(build)
	var guardian: SpiritGuardian = null
	for child: Node in _run.get_children():
		if child is SpiritGuardian:
			guardian = child as SpiritGuardian
	assert_not_null(guardian)
	_run.player.weapons.set_physics_process(false)
	var tank: Enemy = _run.enemies.spawn(ContentDB.get_enemy(&"tank"), _run.player.position + Vector2(180, 0))
	await wait_physics_frames(240)
	assert_lt(tank.health.current, tank.health.maximum, "o guardião atacou")
	assert_true(_run.player.barrier or _run.player.health.current <= _run.player.health.maximum)
	_run.enemies.clear()
	_run.player.raise_barrier()
	var before: float = _run.player.health.current
	_run.player.hurt(50.0)
	assert_eq(_run.player.health.current, before, "a barreira absorve")
	_run.player.hurt(10.0)
	assert_lt(_run.player.health.current, before)


func test_phoenix_revives_only_once() -> void:
	var build: CharacterBuild = CharacterBuild.new()
	var amulet: ItemData = ItemRoller.create(ContentDB.items, ContentDB.items.bases[&"amulet_1"], 0, 1, _rng)
	amulet.enchant_id = &"phoenix"
	build.items.append(amulet)
	await _start(build)
	_run.player.hurt(5000.0)
	assert_false(_run.player.health.is_dead)
	assert_false(_run.state.is_over)
	_run.player.hurt(5000.0)
	assert_true(_run.player.health.is_dead)


func test_armor_reduces_damage_less_in_deeper_dungeons() -> void:
	assert_eq(DungeonScaling.get_armor_reduction(0.0, 1), 0.0)
	var shallow: float = DungeonScaling.get_armor_reduction(80.0, 1)
	var deep: float = DungeonScaling.get_armor_reduction(80.0, 30)
	assert_between(shallow, 0.4, 0.6)
	assert_lt(deep, shallow)


func test_loot_is_picked_up_by_walking_and_never_lost() -> void:
	await _start(CharacterBuild.new())
	var near: Vector2 = _run.player.position + Vector2(40, 0)
	_run.loot.roll(LootRules.Source.BOSS, near)
	var total: int = _run.loot.drops.size()
	assert_gt(total, 4)
	await wait_physics_frames(120)
	assert_eq(_run.loot.drops.size(), 0, "o ímã recolhe o que está perto")
	_run.loot.roll(LootRules.Source.BOSS, _run.player.position + Vector2(700, 0))
	assert_gt(_run.loot.drops.size(), 4)
	var items: int = _run.state.found_items.size()
	_run.loot.collect_all()
	assert_gt(_run.state.found_items.size(), items)
	for item: ItemData in _run.state.found_items:
		assert_between(item.level, 1, 3)


func test_boss_sources_are_luckier() -> void:
	await _start(CharacterBuild.new())
	var counts: Array[int] = []
	for source: LootRules.Source in [LootRules.Source.NORMAL, LootRules.Source.BOSS]:
		_run.loot.drops.clear()
		var good: int = 0
		var seen: int = 0
		while seen < 1500:
			_run.loot.roll(source, _run.player.position + Vector2(600, 0))
			for drop: LootManager.Drop in _run.loot.drops:
				if drop.kind == LootManager.Kind.ITEM:
					seen += 1
					good += int(drop.item.rarity >= 2)
			_run.loot.drops.clear()
		counts.append(roundi(1000.0 * good / seen))
	assert_between(counts[0], 180, 265, "22% de raro em diante")
	assert_gt(counts[1], counts[0] * 2)


func test_permanent_level_rises_during_the_run() -> void:
	var build: CharacterBuild = CharacterBuild.new()
	build.level = 4
	await _start(build)
	assert_eq(_run.state.level, 4)
	assert_eq(_run.player.health.maximum, 112.0)
	_run.add_experience(ContentDB.experience.get_required(4))
	assert_eq(_run.state.level, 5)
	assert_eq(_run.player.health.maximum, 116.0)
	assert_false(get_tree().paused, "sem telas de escolha")


func test_cards_are_active_from_the_start() -> void:
	var build: CharacterBuild = CharacterBuild.new()
	build.cards[ContentDB.get_card(&"fireball")] = 3
	build.cards[ContentDB.get_card(&"max_health")] = 2
	await _start(build)
	assert_eq(_run.player.health.maximum, 140.0)
	assert_has(_run.player.loadout.attacks, ContentDB.get_weapon(&"fireball"))
	assert_eq(_run.player.loadout.get_stats(ContentDB.get_weapon(&"fireball")).count, 2)


func _start(build: CharacterBuild) -> void:
	App.run_config = RunConfig.new(&"knight", 5)
	App.run_config.build = build
	_run = RUN_SCENE.instantiate() as RunController
	_run.get_node("Waves").process_mode = Node.PROCESS_MODE_DISABLED
	add_child_autofree(_run)
	await wait_physics_frames(1)
