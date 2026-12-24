class_name HuntDirector
extends Node
## Povoa o mapa de caça. Cada toca renasce sozinha, longe dos olhos do jogador.
## Só as tocas próximas têm monstros vivos: o resto do mapa não custa nada.

signal boss_arrived(boss: Boss)
signal boss_defeated(boss: Boss)
signal charge_changed(charge: int)

const WAKE_DISTANCE: float = 1750.0
const SLEEP_DISTANCE: float = 2300.0
const RESPAWN_TIME: Vector2 = Vector2(16.0, 26.0)
## Renasce só fora da tela e a esta distância.
const SPAWN_DISTANCE: float = 760.0
const GROUP_SIZE: Vector2i = Vector2i(4, 7)
const AGGRO: float = 460.0
const ELITE_CHANCE: float = 0.11
const MAX_ALIVE: int = 130
const BOSS_DELAY: float = 4.0
## Fenda: grupos sem descanso, até este tanto de vivos.
const RIFT_INTERVAL: float = 1.5
const RIFT_ALIVE: int = 60

class Den:
	var position: Vector2
	var alive: int = 0
	var wait: float = 0.0
	var is_awake: bool = false

var charge: int = 0
var rift: RiftDefinition

var _run: HuntController
var _area: HuntAreaDefinition
var _dens: Array[Den] = []
var _multipliers: WavePlan = WavePlan.new()
var _rng: RandomNumberGenerator
var _boss_wait: float = 0.0
var _rift_wait: float = 1.0
var _tick: int = 0


func setup(run: HuntController, area: HuntAreaDefinition, p_rift: RiftDefinition) -> void:
	_run = run
	_area = area
	rift = p_rift
	_rng = run.state.spawn_rng
	var level: int = run.config.dungeon_level
	_multipliers.health_multiplier = DungeonScaling.get_health(level, ContentDB.rules)
	_multipliers.damage_multiplier = DungeonScaling.get_damage(level, ContentDB.rules)
	var challenge: Vector2 = DungeonScaling.get_hunt_challenge(level, ContentDB.rules)
	_multipliers.health_multiplier *= challenge.x
	_multipliers.damage_multiplier *= challenge.y
	_multipliers.speed_multiplier = 1.0
	if rift != null:
		_multipliers.health_multiplier *= rift.enemy_health
		_multipliers.speed_multiplier *= rift.enemy_speed
	for point: Vector2 in run.map.dens:
		var den: Den = Den.new()
		den.position = point
		_dens.append(den)
	run.enemies.enemy_killed.connect(_on_enemy_killed)


func stop() -> void:
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	if rift != null:
		_update_rift(delta)
		return
	_update_boss(delta)
	_tick += 1
	if _tick % 10 == 0:
		_update_dens(delta * 10.0)


func _update_dens(delta: float) -> void:
	var player: Vector2 = _run.player.position
	var view: Rect2 = _run.camera.get_view_rect().grow(90.0)
	for index: int in _dens.size():
		var den: Den = _dens[index]
		var distance: float = den.position.distance_to(player)
		den.wait -= delta
		if den.is_awake:
			if distance > SLEEP_DISTANCE:
				_empty(index)
		elif distance < WAKE_DISTANCE and den.wait <= 0.0 and _run.enemies.alive_count < MAX_ALIVE:
			if distance > SPAWN_DISTANCE and not view.has_point(den.position):
				_fill(index)


func _fill(index: int) -> void:
	var den: Den = _dens[index]
	den.is_awake = true
	var kind: EnemyDefinition = _pick_monster()
	var count: int = _rng.randi_range(GROUP_SIZE.x, GROUP_SIZE.y)
	# Corpos grandes andam em grupos menores.
	if kind.body_radius > 22.0:
		count = ceili(count / 2.0)
	var has_elite: bool = _rng.randf() < ELITE_CHANCE
	for member: int in count:
		var offset: Vector2 = Vector2.from_angle(TAU * member / count) * _rng.randf_range(30.0, 95.0)
		var enemy: Enemy = _run.enemies.spawn(kind, _clamp(den.position + offset, kind.body_radius), _multipliers)
		if has_elite and member == 0:
			enemy.make_elite(_rng.randi() % Enemy.Elite.size(), 1.0)
		enemy.den = index
		enemy.home = den.position
		enemy.aggro_range = AGGRO
	den.alive = count


## Ninguém está olhando: os monstros voltam quando o jogador voltar.
func _empty(index: int) -> void:
	for enemy: Enemy in _run.enemies.enemies:
		if enemy.den == index:
			_run.enemies.dismiss(enemy)
	_dens[index].is_awake = false
	_dens[index].alive = 0


func _pick_monster() -> EnemyDefinition:
	return _area.monsters[_rng.rand_weighted(_area.monster_weights)]


func _clamp(point: Vector2, radius: float) -> Vector2:
	var area: Rect2 = _run.arena.get_walkable_area().grow(-radius - 4.0)
	return point.clamp(area.position, area.end)


func _update_rift(delta: float) -> void:
	_rift_wait -= delta
	if _rift_wait > 0.0 or _run.enemies.alive_count >= RIFT_ALIVE:
		return
	_rift_wait = RIFT_INTERVAL
	var center: Vector2 = SpawnPlacement.pick(
		_rng, _run.arena.get_walkable_area(), _run.camera.get_view_rect(), _run.player.position, _run.arena.get_obstacles(), 40.0
	)
	var kind: EnemyDefinition = _pick_monster()
	for _index: int in 2 if kind.body_radius > 22.0 else 4:
		var enemy: Enemy = _run.enemies.spawn(
			kind, _clamp(center + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf() * 60.0, kind.body_radius), _multipliers
		)
		if _rng.randf() < 0.02:
			enemy.make_elite(_rng.randi() % Enemy.Elite.size(), 1.0)


func _update_boss(delta: float) -> void:
	if _area.world_boss == null or _run.enemies.boss != null or charge < _area.boss_kills:
		return
	if _boss_wait <= 0.0:
		_boss_wait = BOSS_DELAY
		_run.announce_boss_waking(_area.world_boss)
		return
	_boss_wait -= delta
	if _boss_wait <= 0.0:
		_summon_boss()


func _summon_boss() -> void:
	var place: Vector2 = _run.player.position
	for _attempt: int in 24:
		place = _clamp(_run.player.position + Vector2.from_angle(_rng.randf() * TAU) * 430.0, 60.0)
		if place.distance_to(_run.player.position) > 260.0 and not _run.enemies.is_blocked(place, 50.0):
			break
	var boss: Boss = _run.enemies.spawn_boss(_area.world_boss, place, _run, _rng.randi(), null)
	boss_arrived.emit(boss)


func _on_enemy_killed(enemy: Enemy) -> void:
	if enemy is Boss:
		(enemy as Boss).start_dying()
		charge = 0
		charge_changed.emit(charge)
		boss_defeated.emit(enemy as Boss)
		return
	if enemy.den >= 0:
		var den: Den = _dens[enemy.den]
		den.alive -= 1
		if den.alive <= 0 and den.is_awake:
			den.is_awake = false
			den.wait = _rng.randf_range(RESPAWN_TIME.x, RESPAWN_TIME.y)
	if rift == null and _run.enemies.boss == null and _area.world_boss != null and charge < _area.boss_kills:
		charge += 1
		charge_changed.emit(charge)
