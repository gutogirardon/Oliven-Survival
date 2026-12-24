class_name AttackModifier
extends RefCounted
## Alteração em armas e habilidades, por id ou por etiqueta.

enum Param { DAMAGE, INTERVAL, AREA, COUNT, PIERCE, EXPLOSION_RADIUS }

var param: Param
var target_id: StringName
var target_tag: StringName
var value: float


func _init(p_param: Param, p_target_id: StringName, p_target_tag: StringName, p_value: float) -> void:
	param = p_param
	target_id = p_target_id
	target_tag = p_target_tag
	value = p_value


func affects(attack: WeaponDefinition) -> bool:
	if not target_id.is_empty():
		return attack.id == target_id
	return attack.tags.has(target_tag)


static func is_multiplier(p_param: Param) -> bool:
	return p_param == Param.DAMAGE or p_param == Param.INTERVAL or p_param == Param.AREA
