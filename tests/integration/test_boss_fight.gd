extends GutTest
## Luta com cada boss na cena real.

const RUN_SCENE: PackedScene = preload("res://src/run/run.tscn")

var _run: RunController
var _boss: Boss


func test_each_boss_goes_through_its_phases_and_dies() -> void:
	for arena: ArenaDefinition in ContentDB.get_all_arenas():
		await _start(arena.id)
		var phases: Array[int] = []
		_boss.phase_changed.connect(func(index: int) -> void: phases.append(index))
		_run.player.health.setup(1.0e9)
		var attack: AttackStats = _create_attack(400.0)
		for _index: int in 60 * 40:
			if _run.state.is_over:
				break
			if is_instance_valid(_boss) and _index % 20 == 0:
				_run.enemies.damage(_boss, attack, Vector2.ZERO)
			await wait_physics_frames(1)
		assert_eq(phases, [1, 2] as Array[int], "%s não pula fases" % arena.id)
		assert_true(_run.state.is_over, arena.id)
		assert_eq(_run.enemies.alive_count, 0, "os chamados somem com ele")
		assert_eq(_run.state.kills_by_enemy.get(arena.wave_rules.boss.id, 0), 1)
		assert_true(_run.player.is_safe)
		_run.free()


func test_every_ability_runs_to_the_end_and_can_be_dodged_or_hurt() -> void:
	for arena: ArenaDefinition in ContentDB.get_all_arenas():
		await _start(arena.id)
		_run.player.health.setup(1.0e9)
		_boss.set_process(false)
		for phase: BossPhase in arena.wave_rules.boss.phases:
			for ability: BossAbility in phase.abilities:
				var action: BossAction = BossAction.create(_boss, ability, RandomNumberGenerator.new())
				_boss.is_invulnerable = false
				_boss.state = Boss.State.ACT
				_boss._action = action
				action.start()
				var ticks: int = 0
				while _boss._action == action and ticks < 900:
					ticks += 1
					await wait_physics_frames(1)
				assert_lt(ticks, 900, "%s termina" % ability.id)
				assert_gt(ticks, 30, "%s avisa antes" % ability.id)
				_run.hazards.clear_hostile()
				_run.projectiles.clear_hostile()
		_run.free()


func test_hazard_warns_before_hurting_and_hits_once() -> void:
	await _start(&"ruins")
	_boss.set_physics_process(false)
	_run.enemies.clear()
	var player: Player = _run.player
	player.health.setup(100.0)
	for _index: int in 3:
		_run.hazards.add(HazardShape.circle(player.position, 80.0), 0.5, 20.0, BossDefinition.Style.STONE)
	assert_true(_run.hazards.is_dangerous(player.position))
	await wait_physics_frames(24)
	assert_eq(player.health.current, 100.0, "durante o aviso não fere")
	await wait_physics_frames(16)
	assert_eq(player.health.current, 80.0, "áreas sobrepostas não se somam")


func test_charge_into_a_pillar_stuns() -> void:
	await _start(&"grove")
	_run.player.health.setup(1.0e9)
	var ability: ChargeAbility = null
	for candidate: BossAbility in _boss.boss.phases[0].abilities:
		if candidate is ChargeAbility:
			ability = candidate as ChargeAbility
	# Encostado na parede de cima, com o jogador além dela.
	var area: Rect2 = _run.arena.get_walkable_area()
	_boss.position = Vector2(area.get_center().x, area.position.y + 120.0)
	_run.player.position = Vector2(area.get_center().x, area.position.y + 14.0)
	_boss.is_invulnerable = false
	_boss.state = Boss.State.ACT
	_boss._action = BossAction.create(_boss, ability, RandomNumberGenerator.new())
	_boss._action.start()
	var stunned: bool = false
	for _index: int in 120:
		stunned = stunned or _boss.state == Boss.State.STUNNED
		await wait_physics_frames(1)
	assert_true(stunned)


func test_stone_skin_reduces_damage() -> void:
	await _start(&"ruins")
	_run.enemies.clear()
	_run.player.health.setup(100.0)
	_run.player.stats.set_source(&"test", ContentDB.get_card(&"stone_skin").get_output(5).stats)
	var before: float = _run.player.health.current
	_run.player.hurt(50.0)
	assert_almost_eq(before - _run.player.health.current, 35.0, 0.01)


func test_exclusive_skills_work_on_a_crowd() -> void:
	for id: StringName in [&"guardian_fist", &"hungry_roots", &"spirit_stag", &"meteor_rain", &"ember_heart"]:
		await _start(&"ruins")
		_run.enemies.clear()
		_run.player.health.setup(1.0e9)
		_run.player.loadout.attacks.clear()
		_run.player.loadout.add(ContentDB.get_weapon(id))
		var crowd: Array[Enemy] = []
		for index: int in 12:
			crowd.append(_run.enemies.spawn(
				ContentDB.get_enemy(&"tank"), _run.player.position + Vector2.from_angle(index * 0.52) * 70.0
			))
		if id == &"ember_heart":
			_run.enemies.damage(crowd[0], _create_attack(1.0e6), Vector2.ZERO)
		var controlled: bool = false
		for _index: int in 420:
			for enemy: Enemy in crowd:
				controlled = controlled or enemy.stun_left > 0.0 or enemy.slow_left > 0.0
			await wait_physics_frames(1)
		var hurt: int = 0
		for enemy: Enemy in crowd:
			if enemy.health.current < enemy.health.maximum:
				hurt += 1
		assert_gt(hurt, 1, id)
		if id == &"guardian_fist" or id == &"hungry_roots":
			assert_true(controlled, id)
		_run.free()


func _start(arena_id: StringName) -> void:
	App.run_config = RunConfig.new(&"knight", 5)
	App.run_config.arena_id = arena_id
	_run = RUN_SCENE.instantiate() as RunController
	add_child_autofree(_run)
	await wait_physics_frames(1)
	_run.player.loadout.attacks.clear()
	# Direto para a última wave.
	_run.waves._index = _run.waves.get_total() - 2
	_run.waves._timer = 0.0
	for _index: int in 240:
		if _run.enemies.boss != null:
			break
		await wait_physics_frames(1)
	_boss = _run.enemies.boss
	assert_not_null(_boss)


func _create_attack(damage: float) -> AttackStats:
	var attack: AttackStats = AttackStats.new(ContentDB.get_weapon(&"blade"))
	attack.damage = damage
	return attack
