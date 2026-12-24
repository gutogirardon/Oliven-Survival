class_name SurviveObjective
extends WaveObjective


func start() -> void:
	director.spawn_endless(definition.duration)


func update(delta: float) -> Status:
	time += delta
	return Status.DONE if time >= definition.duration else Status.RUNNING


func get_progress() -> String:
	return tr(&"OBJECTIVE_TIME").format({"seconds": get_time_left()})
