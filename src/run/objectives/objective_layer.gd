class_name ObjectiveLayer
extends Node2D
## Desenha no chão o que o objetivo atual precisa mostrar.

var _waves: WaveDirector


func setup(waves: WaveDirector) -> void:
	_waves = waves


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if _waves != null and _waves.objective != null:
		_waves.objective.draw(self)
