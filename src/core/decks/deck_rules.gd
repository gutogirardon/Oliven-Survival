class_name DeckRules
## Regras de composição de deck.

enum Problem { NONE, TOO_FEW, TOO_MANY, NOT_OWNED, REPEATED }

const NAME_MAX_LENGTH: int = 18


## Quantas cartas podem ficar equipadas neste nível do personagem.
static func get_capacity(level: int, rules: GameRules) -> int:
	return mini(rules.deck_max_slots, rules.deck_base_slots + floori((level - 1) / float(rules.levels_per_deck_slot)))


static func check(
	card_ids: Array[StringName], owned: Dictionary[StringName, int], minimum: int, maximum: int
) -> Problem:
	var seen: Dictionary[StringName, bool] = {}
	for id: StringName in card_ids:
		if seen.has(id):
			return Problem.REPEATED
		if not owned.has(id):
			return Problem.NOT_OWNED
		seen[id] = true
	if card_ids.size() < minimum:
		return Problem.TOO_FEW
	if card_ids.size() > maximum:
		return Problem.TOO_MANY
	return Problem.NONE


## Sem espaços repetidos nem caracteres de controle, e no tamanho máximo.
static func normalize_name(raw: String) -> String:
	var words: PackedStringArray = raw.strip_escapes().strip_edges().split(" ", false)
	return " ".join(words).left(NAME_MAX_LENGTH).strip_edges()
