class_name CharacterNameRules
## Regras do nome do personagem.

enum Problem { NONE, EMPTY, TOO_SHORT, TOO_LONG, INVALID_CHARACTER, TAKEN }

const MIN_LENGTH: int = 3
const MAX_LENGTH: int = 16
const MESSAGE_KEYS: Dictionary[Problem, StringName] = {
	Problem.EMPTY: &"NAME_EMPTY",
	Problem.TOO_SHORT: &"NAME_TOO_SHORT",
	Problem.TOO_LONG: &"NAME_TOO_LONG",
	Problem.INVALID_CHARACTER: &"NAME_INVALID",
	Problem.TAKEN: &"NAME_TAKEN",
}


## Tira espaços das pontas e junta espaços repetidos.
static func normalize(raw: String) -> String:
	return " ".join(raw.strip_edges().split(" ", false))


static func check(raw: String, taken: Array[String]) -> Problem:
	var character_name: String = normalize(raw)
	if character_name.is_empty():
		return Problem.EMPTY
	if character_name.length() < MIN_LENGTH:
		return Problem.TOO_SHORT
	if character_name.length() > MAX_LENGTH:
		return Problem.TOO_LONG
	# Letras de qualquer idioma, números, espaço, hífen e apóstrofo.
	var allowed: RegEx = RegEx.create_from_string("^[\\p{L}\\p{M}\\p{N} '\\-]+$")
	if allowed.search(character_name) == null:
		return Problem.INVALID_CHARACTER
	for other: String in taken:
		if other.to_lower() == character_name.to_lower():
			return Problem.TAKEN
	return Problem.NONE
