@abstract
class_name BossAction
extends RefCounted
## Execução de um golpe, do aviso à recuperação.

var boss: Boss
var rng: RandomNumberGenerator
var time: float = 0.0


static func create(p_boss: Boss, ability: BossAbility, p_rng: RandomNumberGenerator) -> BossAction:
	var action: BossAction = null
	if ability is HazardAbility:
		action = HazardAction.new(ability as HazardAbility)
	elif ability is ChargeAbility:
		action = ChargeAction.new(ability as ChargeAbility)
	elif ability is VolleyAbility:
		action = VolleyAction.new(ability as VolleyAbility)
	elif ability is SummonAbility:
		action = SummonAction.new(ability as SummonAbility)
	assert(action != null, "Golpe sem execução: %s" % ability.id)
	action.boss = p_boss
	action.rng = p_rng
	return action


@abstract func start() -> void

## Verdadeiro quando terminou.
@abstract func update(delta: float) -> bool


## Interrompido por troca de fase, atordoamento ou derrota.
func cancel() -> void:
	pass
