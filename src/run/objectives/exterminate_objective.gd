class_name ExterminateObjective
extends WaveObjective
## Derrotar todos. Também é a base da emboscada, que só muda como eles chegam.

var _left: int = 0


func start() -> void:
	_left = plan.get_enemy_count()
	director.spawn_finite(plan.groups, definition.kind == ObjectiveDefinition.Kind.AMBUSH)


func update(delta: float) -> Status:
	time += delta
	return Status.DONE if _left <= 0 else Status.RUNNING


func on_enemy_killed(_enemy: Enemy) -> void:
	_left -= 1


func get_progress() -> String:
	return tr(&"OBJECTIVE_LEFT").format({"count": maxi(0, _left)})
