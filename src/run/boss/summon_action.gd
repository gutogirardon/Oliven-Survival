class_name SummonAction
extends BossAction

var _ability: SummonAbility
var _places: PackedVector2Array = PackedVector2Array()


func _init(ability: SummonAbility) -> void:
	_ability = ability


func start() -> void:
	boss.set_pose(Boss.Pose.ROAR)
	boss.roared.emit()
	if boss.run.enemies.alive_count - 1 >= _ability.max_alive:
		return
	var area: Rect2 = boss.run.arena.get_walkable_area().grow(-_ability.enemy.body_radius)
	for index: int in _ability.count:
		var turn: float = TAU * index / _ability.count + rng.randf() * 0.5
		var place: Vector2 = (boss.position + Vector2.from_angle(turn) * _ability.distance).clamp(area.position, area.end)
		_places.append(place)
		boss.run.effects.show_warning(place, _ability.enemy.body_radius, _ability.windup)


func update(delta: float) -> bool:
	time += delta
	if time >= _ability.windup and not _places.is_empty():
		for place: Vector2 in _places:
			boss.run.enemies.spawn(_ability.enemy, place, boss.run.waves.current)
		_places.clear()
	return time >= _ability.windup + _ability.recovery
