class_name CurseObjective
extends ExterminateObjective
## Extermínio com um atributo reduzido até o fim da wave.

const CURSES: Array[Array] = [
	[&"CURSE_SPEED", StatBlock.Stat.MOVE_SPEED, 0.72],
	[&"CURSE_ATTACK", StatBlock.Stat.ATTACK_SPEED, 0.6],
	[&"CURSE_HEALTH", StatBlock.Stat.MAX_HEALTH, 0.6],
	[&"CURSE_ARMOR", StatBlock.Stat.ARMOR, 0.0],
	[&"CURSE_RANGE", StatBlock.Stat.ATTACK_RANGE, 0.7],
]

var _curse: Array


func start() -> void:
	_curse = CURSES[run.state.spawn_rng.randi() % CURSES.size()]
	run.player.stats.set_source(&"curse", [
		StatModifier.new(_curse[1], StatModifier.Operation.MULTIPLIER, _curse[2]),
	] as Array[StatModifier])
	super()


func finish() -> void:
	run.player.stats.remove_source(&"curse")


func get_progress() -> String:
	return "%s\n%s" % [tr(_curse[0]), super()]
