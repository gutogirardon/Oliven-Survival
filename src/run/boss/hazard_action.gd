class_name HazardAction
extends BossAction

var _ability: HazardAbility
var _placed: int = 0
var _base_angle: float = 0.0
var _has_struck: bool = false


func _init(ability: HazardAbility) -> void:
	_ability = ability


func start() -> void:
	_base_angle = (boss.get_player_position() - boss.position).angle()
	boss.set_pose(Boss.Pose.WINDUP)
	_place_due()


func update(delta: float) -> bool:
	time += delta
	_place_due()
	if not _has_struck and time >= _ability.windup:
		_has_struck = true
		boss.set_pose(Boss.Pose.STRIKE)
		boss.shaken.emit(7.0)
	var last: float = _ability.stagger * (_ability.count - 1) + _ability.windup
	return time >= last + _ability.recovery


func _place_due() -> void:
	while _placed < _ability.count and time >= _placed * _ability.stagger:
		var hazard: HazardManager.Hazard = boss.run.hazards.add(
			_create_shape(_placed), _ability.windup, _ability.damage * boss.damage_multiplier, boss.boss.style
		)
		hazard.falls = _ability.falls
		hazard.linger = _ability.linger
		hazard.linger_damage = _ability.linger_damage * boss.damage_multiplier
		_placed += 1


func _create_shape(index: int) -> HazardShape:
	var origin: Vector2 = boss.position
	var angle: float = _base_angle
	var growth: float = 0.0
	match _ability.pattern:
		HazardAbility.Pattern.SELF:
			growth = _ability.radius_step * index
		HazardAbility.Pattern.PLAYER:
			# O primeiro cai em cima; os outros se espalham, fechando a fuga.
			var scatter: float = 0.0 if index == 0 else _ability.scatter
			origin = boss.get_player_position() + Vector2.from_angle(rng.randf() * TAU) * scatter * sqrt(rng.randf())
		HazardAbility.Pattern.AIMED:
			angle += deg_to_rad(_ability.fan_degrees) * (index - (_ability.count - 1) / 2.0)
		HazardAbility.Pattern.ROTATING:
			angle += deg_to_rad(_ability.spin_degrees) * index
	match _ability.shape:
		HazardShape.Kind.RING:
			return HazardShape.ring(origin, _ability.inner_radius + growth, _ability.radius + growth)
		HazardShape.Kind.LINE:
			return HazardShape.line(origin, angle, _ability.length, _ability.width)
		HazardShape.Kind.CONE:
			return HazardShape.cone(origin, angle, _ability.radius, deg_to_rad(_ability.arc_degrees))
	return HazardShape.circle(origin, _ability.radius + growth)
