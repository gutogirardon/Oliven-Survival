class_name ProtectObjective
extends WaveObjective
## O cristal atrai a maior parte da horda.

const CRYSTAL_SCENE: PackedScene = preload("res://src/run/objectives/crystal.tscn")
const CRYSTAL_HEALTH: float = 440.0
const OFFSET: Vector2 = Vector2(0, -150)

var _crystal: Crystal


func start() -> void:
	_crystal = CRYSTAL_SCENE.instantiate() as Crystal
	run.add_child(_crystal)
	var area: Rect2 = run.arena.get_walkable_area().grow(-120.0)
	var place: Vector2 = (run.player.position + OFFSET).clamp(area.position, area.end)
	if run.enemies.is_blocked(place, 46.0):
		place = pick_place(PackedVector2Array(), 180.0)
	_crystal.position = place
	_crystal.setup(CRYSTAL_HEALTH * plan.damage_multiplier)
	run.enemies.decoy = _crystal
	director.spawn_endless(definition.duration)


func update(delta: float) -> Status:
	time += delta
	if _crystal.health.is_dead:
		return Status.FAILED
	return Status.DONE if time >= definition.duration else Status.RUNNING


func finish() -> void:
	run.enemies.decoy = null
	_crystal.leave()


func get_progress() -> String:
	return tr(&"OBJECTIVE_PROTECT").format({
		"seconds": get_time_left(), "health": ceili(100.0 * _crystal.health.current / _crystal.health.maximum),
	})


func get_markers() -> PackedVector2Array:
	return PackedVector2Array([_crystal.position])
