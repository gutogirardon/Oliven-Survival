class_name BossObjective
extends WaveObjective
## Miniboss e boss: termina quando a animação de derrota acaba.

var _boss: Boss
var _is_over: bool = false


func start() -> void:
	director.summon_boss(plan.boss, func(boss: Boss) -> void:
		_boss = boss
		boss.vanished.connect(func() -> void: _is_over = true)
	)


func update(delta: float) -> Status:
	time += delta
	return Status.DONE if _is_over else Status.RUNNING


func get_progress() -> String:
	return tr(&"OBJECTIVE_BOSS") if _boss != null else ""
