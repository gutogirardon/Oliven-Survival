class_name HuntObjective
extends WaveObjective
## Uma elite se esconde longe; a horda não para até ela cair.

var _prey: Enemy
var _is_dead: bool = false


func start() -> void:
	var place: Vector2 = pick_place(PackedVector2Array(), 700.0)
	_prey = run.enemies.spawn(director.pick_elite_base(), place, plan)
	_prey.make_elite(run.state.spawn_rng.randi() % Enemy.Elite.size(), 1.3)
	director.spawn_endless(definition.duration)


func update(delta: float) -> Status:
	time += delta
	return Status.DONE if _is_dead else Status.RUNNING


func on_enemy_killed(enemy: Enemy) -> void:
	if enemy == _prey:
		_is_dead = true


func get_progress() -> String:
	return tr(&"OBJECTIVE_HUNT")


func get_markers() -> PackedVector2Array:
	return PackedVector2Array() if _is_dead else PackedVector2Array([_prey.position])
