class_name WaveGenerator
## Gera todas as waves de uma partida. Mesma regra e mesma semente, mesmo resultado.

## Um mesmo objetivo aparece no máximo este tanto por partida.
const MAX_REPEATS: int = 2


static func generate(rules: WaveRules, objectives: Array[ObjectiveDefinition], run_seed: int) -> Array[WavePlan]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = run_seed
	var total: int = rng.randi_range(rules.min_waves, maxi(rules.min_waves, rules.max_waves))
	var plans: Array[WavePlan] = []
	var previous: WaveTemplate = null
	var used: Dictionary[int, int] = {}
	var last_kind: int = -1
	for number: int in range(1, total + 1):
		var objective: ObjectiveDefinition = _pick_objective(rules, objectives, number, total, used, last_kind, rng)
		last_kind = objective.kind
		used[objective.kind] = used.get(objective.kind, 0) + 1
		var template: WaveTemplate = _pick_template(rules, number, previous, rng)
		if objective.kind == ObjectiveDefinition.Kind.AMBUSH:
			template = rules.ambush_template
		else:
			previous = template
		var plan: WavePlan = _create_plan(rules, number, template, objective, rng)
		if objective.kind == ObjectiveDefinition.Kind.BOSS:
			plan.boss = rules.boss
		elif objective.kind == ObjectiveDefinition.Kind.MINIBOSS:
			plan.boss = rules.miniboss
		if plan.boss != null:
			plan.groups.clear()
		plans.append(plan)
	return plans


static func _pick_objective(
	rules: WaveRules, objectives: Array[ObjectiveDefinition], number: int, total: int,
	used: Dictionary[int, int], last_kind: int, rng: RandomNumberGenerator
) -> ObjectiveDefinition:
	var forced: int = -1
	if number == total and rules.boss != null:
		forced = ObjectiveDefinition.Kind.BOSS
	elif number == rules.miniboss_wave and rules.miniboss != null:
		forced = ObjectiveDefinition.Kind.MINIBOSS
	elif number == 1:
		forced = ObjectiveDefinition.Kind.EXTERMINATE
	var options: Array[ObjectiveDefinition] = []
	var weights: PackedFloat32Array = PackedFloat32Array()
	for objective: ObjectiveDefinition in objectives:
		if forced >= 0:
			if objective.kind == forced:
				return objective
			continue
		if (
			objective.weight <= 0.0 or objective.min_wave > number or objective.kind == last_kind
			or used.get(objective.kind, 0) >= MAX_REPEATS
		):
			continue
		options.append(objective)
		# Os que ainda não apareceram têm preferência.
		weights.append(objective.weight * (0.25 if used.has(objective.kind) else 1.0))
	return options[rng.rand_weighted(weights)]


static func _pick_template(
	rules: WaveRules, number: int, previous: WaveTemplate, rng: RandomNumberGenerator
) -> WaveTemplate:
	var options: Array[WaveTemplate] = []
	var weights: PackedFloat32Array = PackedFloat32Array()
	for template: WaveTemplate in rules.templates:
		if template.min_wave <= number and template != previous:
			options.append(template)
			weights.append(template.weight)
	if options.is_empty():
		return previous
	return options[rng.rand_weighted(weights)]


static func _create_plan(
	rules: WaveRules, number: int, template: WaveTemplate, objective: ObjectiveDefinition, rng: RandomNumberGenerator
) -> WavePlan:
	var plan: WavePlan = WavePlan.new()
	plan.number = number
	plan.template = template
	plan.objective = objective
	plan.health_multiplier = 1.0 + rules.health_growth * (number - 1)
	plan.damage_multiplier = 1.0 + rules.damage_growth * (number - 1)
	plan.speed_multiplier = 1.0 + rules.speed_growth * (number - 1)
	var budget: int = roundi(rules.budgets[mini(number, rules.budgets.size()) - 1] * objective.horde)
	var group: Array[EnemyDefinition] = []
	while true:
		var enemy: EnemyDefinition = _pick_enemy(template, budget, rng)
		if enemy == null:
			break
		budget -= enemy.wave_cost
		group.append(enemy)
		if group.size() >= template.group_size:
			plan.groups.append(group)
			group = []
	if not group.is_empty():
		plan.groups.append(group)
	return plan


## Sorteia entre os que ainda cabem no orçamento; null quando nenhum cabe.
static func _pick_enemy(template: WaveTemplate, budget: int, rng: RandomNumberGenerator) -> EnemyDefinition:
	var weights: PackedFloat32Array = PackedFloat32Array()
	var affordable: bool = false
	for index: int in template.enemies.size():
		var fits: bool = template.enemies[index].wave_cost <= budget
		affordable = affordable or fits
		weights.append(template.enemy_weights[index] if fits else 0.0)
	if not affordable:
		return null
	return template.enemies[rng.rand_weighted(weights)]
