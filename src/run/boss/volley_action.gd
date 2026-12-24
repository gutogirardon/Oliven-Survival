class_name VolleyAction
extends BossAction

const REACH: float = 900.0

var _ability: VolleyAbility
var _fired: int = 0


func _init(ability: VolleyAbility) -> void:
	_ability = ability


func start() -> void:
	boss.set_pose(Boss.Pose.WINDUP)


func update(delta: float) -> bool:
	time += delta
	while _fired < _ability.waves and time >= _ability.windup + _fired * _ability.wave_interval:
		if _fired == 0:
			boss.set_pose(Boss.Pose.ROAR)
		_fire(_fired)
		_fired += 1
	var last: float = _ability.windup + (_ability.waves - 1) * _ability.wave_interval
	return time >= last + _ability.recovery


func _fire(wave: int) -> void:
	var origin: Vector2 = boss.get_center()
	var aim: float = (boss.run.player.get_center() - origin).angle() + deg_to_rad(_ability.spin_degrees) * wave
	var arc: float = deg_to_rad(_ability.arc_degrees)
	for index: int in _ability.count:
		var turn: float = arc * index / _ability.count
		if _ability.arc_degrees < 360.0:
			turn = arc * (index / maxf(1.0, _ability.count - 1.0) - 0.5) if _ability.count > 1 else 0.0
		boss.run.projectiles.fire_hostile(
			origin, Vector2.from_angle(aim + turn), _ability.speed, REACH,
			_ability.damage * boss.damage_multiplier, boss.boss.accent, _ability.projectile_radius
		)
	boss.run.enemies.enemy_shot.emit()
