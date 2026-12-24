class_name ChargeAction
extends BossAction
## Avisa o trajeto, corre e, se acertar um pilar ou a parede, fica atordoado.

var _ability: ChargeAbility
var _runs_left: int
var _direction: Vector2 = Vector2.RIGHT
var _travelled: float = 0.0
var _is_running: bool = false
var _has_hit: bool = false
var _marker: HazardManager.Hazard


func _init(ability: ChargeAbility) -> void:
	_ability = ability
	_runs_left = ability.repeats


func start() -> void:
	_aim()


func update(delta: float) -> bool:
	time += delta
	if not _is_running:
		if _runs_left <= 0:
			return time >= _ability.recovery
		if time >= _ability.windup:
			_is_running = true
			_travelled = 0.0
			_has_hit = false
			boss.set_pose(Boss.Pose.AUTO)
			boss.charged.emit()
		return false
	var before: Vector2 = boss.position
	var step: float = _ability.speed * delta
	boss.position += _direction * step
	boss.is_moving = true
	_travelled += step
	_hit_player(before)
	if boss.run.enemies.is_blocked(boss.position, Boss.WALK_RADIUS):
		boss.position = before
		boss.stun(_ability.stun_time)
		return false
	if _travelled >= _ability.distance:
		_is_running = false
		_runs_left -= 1
		time = 0.0
		if _runs_left > 0:
			_aim()
		else:
			boss.set_pose(Boss.Pose.STRIKE)
	return false


func cancel() -> void:
	boss.run.hazards.hazards.erase(_marker)


func _aim() -> void:
	time = 0.0
	_direction = boss.position.direction_to(boss.get_player_position())
	if _direction == Vector2.ZERO:
		_direction = Vector2.RIGHT
	boss.set_pose(Boss.Pose.WINDUP)
	_marker = boss.run.hazards.add(
		HazardShape.line(boss.position, _direction.angle(), _ability.distance, _ability.width),
		_ability.windup, 0.0, boss.boss.style
	)
	_marker.is_marker = true


func _hit_player(from: Vector2) -> void:
	if _has_hit:
		return
	var closest: Vector2 = Geometry2D.get_closest_point_to_segment(boss.get_player_position(), from, boss.position)
	if closest.distance_to(boss.get_player_position()) <= _ability.width / 2.0:
		_has_hit = true
		boss.run.player.hurt(_ability.damage * boss.damage_multiplier)
		boss.shaken.emit(9.0)
