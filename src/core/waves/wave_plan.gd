class_name WavePlan
extends RefCounted
## Uma wave já sorteada, pronta para ser executada.

var number: int
var template: WaveTemplate
var objective: ObjectiveDefinition
## Só em waves de miniboss e boss.
var boss: BossDefinition
var groups: Array[Array] = []
var health_multiplier: float = 1.0
var damage_multiplier: float = 1.0
var speed_multiplier: float = 1.0


func get_enemy_count() -> int:
	var count: int = 0
	for group: Array in groups:
		count += group.size()
	return count


func get_cost() -> int:
	var cost: int = 0
	for group: Array in groups:
		for enemy: EnemyDefinition in group:
			cost += enemy.wave_cost
	return cost
