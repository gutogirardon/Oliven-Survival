class_name AttackStats
extends RefCounted
## Números finais de um ataque: a definição mais as cartas e os atributos.

var definition: WeaponDefinition
var damage: float
var interval: float
var reach: float
var radius: float
var explosion_radius: float
var count: int
var pierce: int


## Sem modificadores, são os valores da própria definição.
func _init(p_definition: WeaponDefinition) -> void:
	definition = p_definition
	damage = definition.base_damage
	interval = definition.interval
	reach = definition.attack_range
	radius = definition.radius
	explosion_radius = definition.explosion_radius
	count = definition.projectile_count
	pierce = definition.pierce
