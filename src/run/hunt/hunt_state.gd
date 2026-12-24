class_name HuntState
extends RefCounted
## Sessão de caça: passa de um andar para o outro, já que cada um é uma cena nova.

enum Arrival { CAMP, STAIRS_TOP, STAIRS_BOTTOM, RIFT_EXIT }

var area_id: StringName = &""
var floor_number: int = 1
var arrival: Arrival = Arrival.CAMP
## Fenda em que está. Vazio: no mapa da área.
var rift_id: StringName = &""
## Onde a fenda se abriu, para voltar ao mesmo ponto.
var rift_position: Vector2 = Vector2.ZERO
var health_ratio: float = 1.0
## Segundos até a próxima fenda poder aparecer.
var rift_wait: float = 75.0
## Soma do que já foi gravado, para a tela de resumo.
var total: RunResult = RunResult.new()


func add_total(result: RunResult) -> void:
	total.kills += result.kills
	total.experience += result.experience
	total.damage += result.damage
	total.seconds += result.seconds
	total.coins += result.coins
	total.recycled += result.recycled
	total.items.append_array(result.items)
	total.cards.append_array(result.cards)
	total.new_cards.append_array(result.new_cards)
	for id: StringName in result.materials:
		total.materials[id] = total.materials.get(id, 0) + result.materials[id]
