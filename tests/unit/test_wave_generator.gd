extends GutTest

const SEEDS: int = 200

var _rules: WaveRules = load("res://data/waves/ruins.tres") as WaveRules


func test_same_seed_repeats_and_different_seeds_vary() -> void:
	assert_eq(_describe(7), _describe(7))
	var distinct: Dictionary[String, bool] = {}
	for run_seed: int in 20:
		distinct[_describe(run_seed)] = true
	assert_eq(distinct.size(), 20)


func test_every_plan_follows_the_rules() -> void:
	for run_seed: int in SEEDS:
		var plans: Array[WavePlan] = WaveGenerator.generate(_rules, ContentDB.get_all_objectives(), run_seed)
		assert_eq(plans.size(), 10)
		assert_eq(plans[0].objective.kind, ObjectiveDefinition.Kind.EXTERMINATE)
		assert_eq(plans[4].boss, _rules.miniboss)
		assert_eq(plans[9].boss, _rules.boss)
		var used: Dictionary[int, int] = {}
		for index: int in plans.size():
			var plan: WavePlan = plans[index]
			used[plan.objective.kind] = used.get(plan.objective.kind, 0) + 1
			assert_true(plan.objective.min_wave <= plan.number)
			if index > 0:
				assert_ne(plan.objective.kind, plans[index - 1].objective.kind, "nunca dois iguais seguidos")
			if plan.boss != null:
				assert_eq(plan.get_enemy_count(), 0)
				continue
			assert_gt(plan.get_enemy_count(), 0)
			assert_true(plan.get_cost() <= ceili(_rules.budgets[index] * plan.objective.horde))
		assert_true(used.values().max() <= WaveGenerator.MAX_REPEATS)


func test_difficulty_grows() -> void:
	var plans: Array[WavePlan] = WaveGenerator.generate(_rules, ContentDB.get_all_objectives(), 3)
	for index: int in range(1, plans.size()):
		assert_gt(plans[index].health_multiplier, plans[index - 1].health_multiplier)
		assert_gt(plans[index].damage_multiplier, plans[index - 1].damage_multiplier)


func test_all_ten_objectives_show_up() -> void:
	var seen: Dictionary[int, bool] = {}
	for run_seed: int in SEEDS:
		for plan: WavePlan in WaveGenerator.generate(_rules, ContentDB.get_all_objectives(), run_seed):
			seen[plan.objective.kind] = true
	assert_eq(seen.size(), 10)


func test_runs_have_variety() -> void:
	for run_seed: int in SEEDS:
		var seen: Dictionary[StringName, bool] = {}
		for plan: WavePlan in WaveGenerator.generate(_rules, ContentDB.get_all_objectives(), run_seed):
			for group: Array in plan.groups:
				for enemy: EnemyDefinition in group:
					seen[enemy.id] = true
		assert_gt(seen.size(), 1, "semente %d" % run_seed)


func test_wave_count_can_be_a_random_range() -> void:
	var rules: WaveRules = _rules.duplicate() as WaveRules
	rules.min_waves = 6
	var totals: Dictionary[int, bool] = {}
	for run_seed: int in SEEDS:
		var plans: Array[WavePlan] = WaveGenerator.generate(rules, ContentDB.get_all_objectives(), run_seed)
		assert_between(plans.size(), 6, 10)
		assert_eq(plans[-1].boss, rules.boss)
		totals[plans.size()] = true
	assert_eq(totals.size(), 5)


func _describe(run_seed: int) -> String:
	var text: String = ""
	for plan: WavePlan in WaveGenerator.generate(_rules, ContentDB.get_all_objectives(), run_seed):
		text += "|%s" % plan.template.id
		for group: Array in plan.groups:
			for enemy: EnemyDefinition in group:
				text += ",%s" % enemy.id
	return text


func test_elites_grow_and_deeper_waves_pay_better() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	for arena: ArenaDefinition in ContentDB.get_all_arenas():
		var rules: WaveRules = arena.wave_rules
		assert_eq(rules.get_elite_count(1, rng), 0, arena.id)
		assert_between(rules.get_elite_count(9, rng), 3, 4, arena.id)
		assert_gt(rules.wave_luck, 0.0, arena.id)
		assert_not_null(rules.loot, arena.id)


func test_dungeons_are_harder_than_hunting_grounds() -> void:
	var rules: GameRules = ContentDB.rules
	for level: int in [1, 10, 30, 80]:
		var dungeon: Vector2 = DungeonScaling.get_dungeon_challenge(level, rules)
		var hunt: Vector2 = DungeonScaling.get_hunt_challenge(level, rules)
		assert_true(dungeon.x > hunt.x, "vida no nível %d" % level)
		assert_true(dungeon.y > hunt.y - 0.11, "dano no nível %d" % level)
