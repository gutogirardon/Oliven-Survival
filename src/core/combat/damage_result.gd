class_name DamageResult
extends RefCounted

var amount: float
var is_critical: bool
var type: DamageResolver.DamageType = DamageResolver.DamageType.PHYSICAL
## Vida efetivamente removida, sem o excesso além da vida restante.
var dealt: float = 0.0


func _init(p_amount: float, p_is_critical: bool) -> void:
	amount = p_amount
	is_critical = p_is_critical
