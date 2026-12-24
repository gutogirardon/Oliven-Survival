@abstract
class_name WaveObjective
extends RefCounted
## Execução do objetivo de uma wave.

enum Status { RUNNING, DONE, FAILED }

var definition: ObjectiveDefinition
var director: WaveDirector
var run: RunController
var plan: WavePlan
var time: float = 0.0


static func create(p_plan: WavePlan, p_run: RunController) -> WaveObjective:
	var objective: WaveObjective = null
	match p_plan.objective.kind:
		ObjectiveDefinition.Kind.SURVIVE:
			objective = SurviveObjective.new()
		ObjectiveDefinition.Kind.HUNT:
			objective = HuntObjective.new()
		ObjectiveDefinition.Kind.PROTECT:
			objective = ProtectObjective.new()
		ObjectiveDefinition.Kind.PURIFY:
			objective = PurifyObjective.new()
		ObjectiveDefinition.Kind.TREASURE:
			objective = TreasureObjective.new()
		ObjectiveDefinition.Kind.CURSE:
			objective = CurseObjective.new()
		ObjectiveDefinition.Kind.MINIBOSS, ObjectiveDefinition.Kind.BOSS:
			objective = BossObjective.new()
		_:
			objective = ExterminateObjective.new()
	objective.definition = p_plan.objective
	objective.plan = p_plan
	objective.run = p_run
	objective.director = p_run.waves
	return objective


@abstract func start() -> void

@abstract func update(delta: float) -> Status

## O que falta, em poucas palavras, para o HUD.
@abstract func get_progress() -> String


## Lugares que o personagem precisa encontrar. Fora da tela, viram setas.
func get_markers() -> PackedVector2Array:
	return PackedVector2Array()


func on_enemy_killed(_enemy: Enemy) -> void:
	pass


## Sempre chamado no fim, também se a partida acabar no meio.
func finish() -> void:
	pass


## Desenho no chão, por ObjectiveLayer.
func draw(_canvas: CanvasItem) -> void:
	pass


func get_time_left() -> int:
	return ceili(maxf(0.0, definition.duration - time))


## Lugar livre, longe do personagem e dos já escolhidos.
func pick_place(taken: PackedVector2Array, spacing: float, margin: float = 110.0) -> Vector2:
	var area: Rect2 = run.arena.get_walkable_area().grow(-margin)
	var best: Vector2 = area.get_center()
	var best_score: float = -INF
	for _try: int in 40:
		var place: Vector2 = Vector2(
			run.state.spawn_rng.randf_range(area.position.x, area.end.x),
			run.state.spawn_rng.randf_range(area.position.y, area.end.y)
		)
		if run.enemies.is_blocked(place, 48.0):
			continue
		var nearest: float = place.distance_to(run.player.position)
		for other: Vector2 in taken:
			nearest = minf(nearest, place.distance_to(other))
		if nearest >= spacing:
			return place
		if nearest > best_score:
			best_score = nearest
			best = place
	return best
