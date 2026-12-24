class_name StatModifier
extends RefCounted
## Alteração de um atributo. FLAT soma, PERCENT soma entre si, MULTIPLIER multiplica.

enum Operation { FLAT, PERCENT, MULTIPLIER }

var stat: StatBlock.Stat
var operation: Operation
var value: float


func _init(p_stat: StatBlock.Stat, p_operation: Operation, p_value: float) -> void:
	stat = p_stat
	operation = p_operation
	value = p_value
