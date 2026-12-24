class_name WaveDirector
extends Node
## Executa as waves: intervalo, surgimento dos monstros e o objetivo de cada uma.

signal wave_started(plan: WavePlan, total: int)
signal wave_finished(plan: WavePlan, is_success: bool)
## Uma parte do objetivo foi cumprida: um baú, uma área.
signal step_done
signal all_cleared
signal boss_arrived(boss: Boss)
signal boss_defeated(boss: Boss)

const GROUP_SPREAD: float = 70.0
## Tempo de aviso no chão quando um monstro precisa surgir à vista do jogador.
const VISIBLE_WARNING: float = 0.8
const BOSS_WARNING: float = 1.7
const BOSS_DISTANCE: float = 330.0
const AMBUSH_DISTANCE: float = 330.0
const AMBUSH_BURSTS: int = 3

class PendingSpawn:
	var enemy: EnemyDefinition
	var position: Vector2
	var delay: float
	var is_elite: bool = false

var current: WavePlan
var objective: WaveObjective

var _plans: Array[WavePlan] = []
var _rules: WaveRules
var _run: RunController
var _max_active: int
var _manager: EnemyManager
var _player: Player
var _camera: ArenaCamera
var _arena: Arena
var _effects: CombatEffects
var _rng: RandomNumberGenerator
var _index: int = -1
var _timer: float = 0.0
var _groups: Array[Array] = []
var _group_interval: float = 1.0
var _is_ambush: bool = false
var _is_endless: bool = false
var _pending: Array[PendingSpawn] = []
var _elites_left: int = 0
var _finished: bool = false
var _boss_left: float = 0.0
var _boss_place: Vector2
var _boss_definition: BossDefinition
var _on_boss_spawned: Callable


func setup(run: RunController, rules: WaveRules, max_active: int) -> void:
	_rules = rules
	_run = run
	_max_active = max_active
	_manager = run.enemies
	_player = run.player
	_camera = run.camera
	_arena = run.arena
	_effects = run.effects
	_rng = run.state.spawn_rng
	_plans = WaveGenerator.generate(rules, ContentDB.get_all_objectives(), run.state.wave_seed)
	var level: int = run.config.dungeon_level
	var challenge: Vector2 = DungeonScaling.get_dungeon_challenge(level, ContentDB.rules)
	for plan: WavePlan in _plans:
		plan.health_multiplier *= DungeonScaling.get_health(level, ContentDB.rules) * challenge.x
		plan.damage_multiplier *= DungeonScaling.get_damage(level, ContentDB.rules) * challenge.y
	_timer = rules.intermission
	_manager.enemy_killed.connect(_on_enemy_killed)


## Atalho de teste: a próxima wave passa a ser a última.
func skip_to_last() -> void:
	_index = _plans.size() - 2


func get_final_boss() -> BossDefinition:
	return _rules.boss


func get_total() -> int:
	return _plans.size()


## Todos os grupos, uma vez. Em emboscada, chegam em anéis em volta do personagem.
func spawn_finite(groups: Array[Array], is_ambush: bool) -> void:
	_groups = groups.duplicate()
	_group_interval = _rules.group_interval
	_is_ambush = is_ambush
	_is_endless = false
	_timer = 0.0


## Grupos repetidos até o objetivo acabar, no ritmo de um orçamento por duração.
func spawn_endless(duration: float) -> void:
	_groups = plan_groups()
	_group_interval = maxf(0.35, duration / maxf(1.0, _groups.size()))
	_is_ambush = false
	_is_endless = true
	_timer = 0.0


func plan_groups() -> Array[Array]:
	return current.groups.duplicate()


func pick_elite_base() -> EnemyDefinition:
	return ContentDB.get_enemy([&"tank", &"common", &"runner"][_rng.randi() % 3])


func summon_boss(definition: BossDefinition, on_spawned: Callable) -> void:
	_boss_definition = definition
	_on_boss_spawned = on_spawned
	_boss_left = BOSS_WARNING
	_boss_place = _pick_boss_place()
	_effects.show_warning(_boss_place, definition.body_radius, BOSS_WARNING)


## A partida acabou no meio de uma wave.
func stop() -> void:
	_finished = true
	set_physics_process(false)
	if objective != null:
		objective.finish()
		objective = null


func _physics_process(delta: float) -> void:
	if _finished:
		return
	_timer -= delta
	if current == null:
		if _timer <= 0.0:
			_start_next()
		return
	_update_pending(delta)
	if _boss_left > 0.0:
		_boss_left -= delta
		if _boss_left <= 0.0:
			_spawn_boss()
	if not _groups.is_empty() and _timer <= 0.0 and _try_spawn_group(_groups[0]):
		_groups.remove_at(0)
		_timer = _group_interval
		if _groups.is_empty() and _is_endless:
			_groups = plan_groups()
	var status: WaveObjective.Status = objective.update(delta)
	if status != WaveObjective.Status.RUNNING:
		_finish_wave(status == WaveObjective.Status.DONE)


func _start_next() -> void:
	_index += 1
	current = _plans[_index]
	_groups.clear()
	_elites_left = _rules.get_elite_count(current.number, _rng)
	objective = WaveObjective.create(current, _run)
	wave_started.emit(current, _plans.size())
	objective.start()


func _finish_wave(is_success: bool) -> void:
	var plan: WavePlan = current
	objective.finish()
	objective = null
	current = null
	_groups.clear()
	_pending.clear()
	_timer = _rules.intermission
	for enemy: Enemy in _manager.dismiss_minions():
		_effects.show_death(enemy)
	wave_finished.emit(plan, is_success)
	if _index == _plans.size() - 1:
		_finished = true
		all_cleared.emit()


## Longe do personagem, mas dentro da tela, para a entrada ser vista.
func _pick_boss_place() -> Vector2:
	var area: Rect2 = _arena.get_walkable_area().grow(-_boss_definition.body_radius * 1.5)
	var side: Vector2 = _player.position.direction_to(area.get_center())
	if side == Vector2.ZERO:
		side = Vector2.UP
	for turn: int in 12:
		var angle: float = ceilf(turn / 2.0) * PI / 6.0 * (1.0 if turn % 2 == 0 else -1.0)
		var place: Vector2 = _player.position + side.rotated(angle) * BOSS_DISTANCE
		if area.has_point(place) and not _manager.is_blocked(place, Boss.WALK_RADIUS):
			return place
	return area.get_center()


func _spawn_boss() -> void:
	var boss: Boss = _manager.spawn_boss(_boss_definition, _boss_place, _run, _rng.randi(), current)
	_on_boss_spawned.call(boss)
	boss_arrived.emit(boss)


## Só entra se o grupo couber no limite de monstros simultâneos.
func _try_spawn_group(group: Array) -> bool:
	var active: int = _manager.alive_count + _pending.size()
	var limit: int = mini(_max_active, _rules.endless_limit) if _is_endless else _max_active
	if active > 0 and active + group.size() > limit:
		return false
	var area: Rect2 = _arena.get_walkable_area()
	var view: Rect2 = _camera.get_view_rect()
	var center: Vector2 = Vector2.ZERO
	if not _is_ambush:
		center = SpawnPlacement.pick(_rng, area, view, _player.position, _arena.get_obstacles(), 40.0)
	var turn: float = _rng.randf() * TAU
	for index: int in group.size():
		var enemy: EnemyDefinition = group[index]
		var spawn: PendingSpawn = PendingSpawn.new()
		spawn.enemy = enemy
		var place: Vector2 = center + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf() * GROUP_SPREAD
		if _is_ambush:
			place = _player.position + Vector2.from_angle(turn + TAU * index / group.size()) * AMBUSH_DISTANCE
		spawn.position = place.clamp(
			area.position + Vector2.ONE * enemy.body_radius, area.end - Vector2.ONE * enemy.body_radius
		)
		# Uma por grupo: elites espalhadas pela wave, e não todas de uma vez.
		if index == 0 and _elites_left > 0:
			_elites_left -= 1
			spawn.is_elite = true
		if view.grow(enemy.body_radius).has_point(spawn.position):
			spawn.delay = VISIBLE_WARNING
			_effects.show_warning(spawn.position, enemy.body_radius, VISIBLE_WARNING)
		_pending.append(spawn)
	return true


func _update_pending(delta: float) -> void:
	for index: int in range(_pending.size() - 1, -1, -1):
		var spawn: PendingSpawn = _pending[index]
		spawn.delay -= delta
		if spawn.delay <= 0.0:
			_pending.remove_at(index)
			var enemy: Enemy = _manager.spawn(spawn.enemy, spawn.position, current)
			if spawn.is_elite:
				enemy.make_elite(_rng.randi() % Enemy.Elite.size(), 1.0)


func _on_enemy_killed(enemy: Enemy) -> void:
	if current == null or objective == null:
		return
	if enemy is Boss:
		(enemy as Boss).start_dying()
		for minion: Enemy in _manager.dismiss_minions():
			_effects.show_death(minion)
		boss_defeated.emit(enemy as Boss)
		return
	objective.on_enemy_killed(enemy)
