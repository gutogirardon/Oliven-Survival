class_name DeckData
extends RefCounted
## Deck salvo de um personagem. Guarda apenas ids de cartas.

var name: String
var card_ids: Array[StringName] = []


func _init(p_name: String = "", p_card_ids: Array[StringName] = []) -> void:
	name = p_name
	card_ids = p_card_ids.duplicate()


static func from_dictionary(data: Dictionary) -> DeckData:
	var deck: DeckData = DeckData.new(str(data.get("name", "")))
	var ids: Variant = data.get("cards", [])
	if ids is Array:
		for id: Variant in ids as Array:
			var card_id: StringName = StringName(str(id))
			if card_id not in deck.card_ids:
				deck.card_ids.append(card_id)
	return deck


func to_dictionary() -> Dictionary:
	var ids: Array[String] = []
	for id: StringName in card_ids:
		ids.append(String(id))
	return {"name": name, "cards": ids}
