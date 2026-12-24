class_name Boss
extends Enemy
## Boss da última wave: persegue, escolhe golpes e muda de fase conforme a vida.
## É um Enemy, então toda arma, habilidade e carta do jogador funciona nele.
##
## A folha tem 20 quadros: 0 a 5 parado, 6 a 11 andando, 12 a 14 preparando,
## 15 e 16 golpeando, 17 e 18 rugindo, 19 caído.

signal phase_changed(index: int)
signal roared
signal charged
signal shaken(strength: float)
## A animação de derrota terminou.
signal vanished

enum State { ROAR, CHASE, ACT, STUNNED, DYING }
enum Pose { AUTO, WINDUP, STRIKE, ROAR }

const COLUMNS: int = 5
const ROWS: int = 4
const FOOT: float = 26.0
const FPS: float = 8.0
const ROAR_TIME: float = 1.5
const DYING_TIME: float = 2.4
const FIRST_PAUSE: float = 0.7
## Corpo usado contra paredes e pilares, menor que o alvo dos ataques.
const WALK_RADIUS: float = 32.0
const FRAMES: Dictionary[Pose, Vector2i] = {
	Pose.WINDUP: Vector2i(12, 14), Pose.STRIKE: Vector2i(15, 16), Pose.ROAR: Vector2i(17, 18),
}

var boss: BossDefinition
var run: RunController
var state: State = State.ROAR
var phase_index: int = 0
var pose: Pose = Pose.AUTO
var is_moving: bool = false
var is_invulnerable: bool = true
## Falso no miniboss.
var is_final: bool = true
var damage_multiplier: float = 1.0

var _state_left: float = ROAR_TIME
var _pause_left: float = FIRST_PAUSE
var _pose_time: float = 0.0
var _burst_left: float = 0.0
var _cooldowns: Dictionary[StringName, float] = {}
var _last_ability: StringName = &""
var _action: BossAction
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

@onready var _body: Sprite2D = %Sprite
@onready var _stars: Node2D = %Stars


func appear(p_definition: BossDefinition, p_run: RunController, rng_seed: int, wave: WavePlan) -> void:
	boss = p_definition
	definition = p_definition
	run = p_run
	_rng.seed = rng_seed
	radius = boss.body_radius
	move_speed = boss.move_speed
	var level: int = p_run.config.dungeon_level
	var challenge: Vector2 = Vector2.ONE if p_run.config.hunt != null else DungeonScaling.get_dungeon_challenge(level, ContentDB.rules)
	# Os golpes já são avisados e fortes: sobem menos que o dano da horda.
	damage_multiplier = DungeonScaling.get_damage(level, ContentDB.rules) * sqrt(challenge.y)
	contact_damage = boss.contact_damage * damage_multiplier
	health.setup(boss.max_health * DungeonScaling.get_health(level, ContentDB.rules) * challenge.x)
	is_final = wave == null or wave.objective.kind == ObjectiveDefinition.Kind.BOSS
	_body.hframes = COLUMNS
	_body.vframes = ROWS
	_body.scale = Vector2.ONE * boss.sprite_scale
	_show_sheet(boss.sheet)
	_body.position.y = -(_body.texture.get_height() / (2.0 * ROWS) - FOOT) * boss.sprite_scale
	_stars.hide()
	set_pose(Pose.ROAR)


func get_phase() -> BossPhase:
	return boss.phases[phase_index]


func get_center() -> Vector2:
	return position + Vector2(0.0, -radius * 0.9)


func get_number_anchor() -> Vector2:
	return position + Vector2(randf_range(-44.0, 44.0), randf_range(-120.0, -60.0))


func get_player_position() -> Vector2:
	return run.player.position


func set_pose(new_pose: Pose) -> void:
	pose = new_pose
	_pose_time = 0.0


## O dano nunca atravessa uma fase inteira: cada uma acontece.
func limit_damage(amount: float) -> float:
	if is_invulnerable:
		return 0.0
	if phase_index + 1 < boss.phases.size():
		var threshold: float = boss.phases[phase_index + 1].from_health * health.maximum
		return minf(amount, maxf(0.0, health.current - threshold) + 0.001)
	return amount


## Chamado pelo EnemyManager a cada tick, no lugar do comportamento comum.
func tick(delta: float) -> void:
	_pose_time += delta
	_flash_left = maxf(0.0, _flash_left - delta)
	is_moving = false
	if run.player.health.is_dead and state != State.DYING:
		_cancel_action()
		set_pose(Pose.AUTO)
		_update_frame()
		return
	for id: StringName in _cooldowns:
		_cooldowns[id] -= delta
	match state:
		State.ROAR:
			_state_left -= delta
			if _state_left <= 0.0:
				is_invulnerable = false
				_start_chase(FIRST_PAUSE)
		State.CHASE:
			_chase(delta)
		State.ACT:
			if _action.update(delta):
				_action = null
				_start_chase(get_phase().pause)
		State.STUNNED:
			_state_left -= delta
			if _state_left <= 0.0:
				_start_chase(get_phase().pause * 0.5)
		State.DYING:
			_die(delta)
	if state != State.DYING and state != State.ROAR:
		_check_phase()
	_update_frame()


## Anda contornando obstáculos. Usado também pelas ações.
func walk(direction: Vector2, speed: float, delta: float) -> void:
	is_moving = true
	run.enemies.move_large(self, direction, speed, WALK_RADIUS, delta)


func stun(duration: float) -> void:
	_cancel_action()
	state = State.STUNNED
	_state_left = duration
	_stars.show()
	set_pose(Pose.STRIKE)
	shaken.emit(12.0)


func start_dying() -> void:
	_cancel_action()
	state = State.DYING
	_state_left = DYING_TIME
	is_invulnerable = true
	_stars.hide()
	run.hazards.clear_hostile()
	run.projectiles.clear_hostile()


func _start_chase(pause: float) -> void:
	state = State.CHASE
	_pause_left = pause
	_stars.hide()
	set_pose(Pose.AUTO)


func _chase(delta: float) -> void:
	var offset: Vector2 = get_player_position() - position
	if offset.length() > radius + 26.0:
		walk(offset.normalized(), move_speed * get_phase().speed_multiplier, delta)
	_pause_left -= delta
	if _pause_left > 0.0:
		return
	var ability: BossAbility = _pick_ability(offset.length())
	if ability == null:
		return
	_last_ability = ability.id
	_cooldowns[ability.id] = ability.cooldown
	state = State.ACT
	_action = BossAction.create(self, ability, _rng)
	_action.start()


## Sorteia entre os golpes prontos e na distância certa, evitando repetir o último.
func _pick_ability(distance: float) -> BossAbility:
	var options: Array[BossAbility] = []
	var weights: PackedFloat32Array = PackedFloat32Array()
	for ability: BossAbility in get_phase().abilities:
		if _cooldowns.get(ability.id, 0.0) > 0.0 or distance < ability.min_range or distance > ability.max_range:
			continue
		options.append(ability)
		weights.append(ability.weight * (0.25 if ability.id == _last_ability else 1.0))
	return null if options.is_empty() else options[_rng.rand_weighted(weights)]


func _check_phase() -> void:
	var next: int = phase_index + 1
	if next >= boss.phases.size() or health.is_dead:
		return
	if health.current > boss.phases[next].from_health * health.maximum:
		return
	phase_index = next
	_cancel_action()
	_cooldowns.clear()
	run.hazards.clear_hostile()
	run.projectiles.clear_hostile()
	state = State.ROAR
	_state_left = ROAR_TIME
	is_invulnerable = true
	_stars.hide()
	set_pose(Pose.ROAR)
	if get_phase().is_enraged:
		_show_sheet(boss.rage_sheet)
	run.effects.show_ring(position, 320.0, boss.accent)
	phase_changed.emit(phase_index)
	roared.emit()
	shaken.emit(14.0)


func _cancel_action() -> void:
	if _action != null:
		_action.cancel()
		_action = null


func _die(delta: float) -> void:
	_state_left -= delta
	_burst_left -= delta
	if _burst_left <= 0.0 and _state_left > 0.6:
		_burst_left = 0.28
		var point: Vector2 = position + Vector2(randf_range(-70.0, 70.0), randf_range(-150.0, -10.0))
		run.effects.show_explosion(point, randf_range(36.0, 70.0), boss.accent)
		shaken.emit(8.0)
	_body.modulate.a = clampf(_state_left / 0.6, 0.0, 1.0)
	_shadow.modulate.a = _body.modulate.a
	if _state_left <= 0.0:
		hide()
		vanished.emit()


func _show_sheet(path: String) -> void:
	_body.texture = load(path) as Texture2D


func _update_frame() -> void:
	var frame: int = 0
	if state == State.DYING:
		frame = 19
	elif pose != Pose.AUTO:
		var span: Vector2i = FRAMES[pose]
		frame = mini(span.y, span.x + int(_pose_time * FPS))
		if pose == Pose.ROAR:
			frame = span.x + int(_pose_time * 12.0) % 2
	else:
		frame = (6 if is_moving else 0) + int(_pose_time * FPS) % 6
	_body.frame = frame
	if state != State.DYING:
		_body.modulate = Color(1.28, 1.24, 1.18) if _flash_left > 0.0 else Color.WHITE
		if state == State.CHASE or state == State.ROAR:
			_body.flip_h = get_player_position().x < position.x
	if state == State.STUNNED:
		_stars.rotation += 0.09
