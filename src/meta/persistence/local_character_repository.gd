class_name LocalCharacterRepository
extends CharacterRepository
## Um arquivo por personagem em user://. Na web, user:// é o armazenamento do navegador.

const EXTENSION: String = ".json"

var _root: String


func _init(root: String = "user://accounts") -> void:
	_root = root


func load_all(account_id: String) -> Array[CharacterData]:
	var result: Array[CharacterData] = []
	var directory: String = _get_directory(account_id)
	if not DirAccess.dir_exists_absolute(directory):
		return result
	var ids: Dictionary[String, bool] = {}
	for file_name: String in DirAccess.get_files_at(directory):
		# Inclui cópias: o arquivo principal pode ter se perdido.
		var base: String = file_name.trim_suffix(JsonStore.BACKUP_SUFFIX)
		if base.ends_with(EXTENSION):
			ids[base.trim_suffix(EXTENSION)] = true
	for id: String in ids:
		var data: Variant = JsonStore.read(_get_path(account_id, id))
		var character: CharacterData = null
		if data is Dictionary:
			character = CharacterData.from_dictionary(data)
		if character == null:
			push_warning("Personagem ilegível, ignorado: %s" % id)
			continue
		result.append(character)
	result.sort_custom(func(a: CharacterData, b: CharacterData) -> bool: return a.slot < b.slot)
	return result


func save(account_id: String, character: CharacterData) -> Error:
	return JsonStore.write(_get_path(account_id, character.id), character.to_dictionary())


func delete(account_id: String, character_id: String) -> Error:
	return JsonStore.remove(_get_path(account_id, character_id))


func _get_directory(account_id: String) -> String:
	return _root.path_join(account_id).path_join("characters")


func _get_path(account_id: String, character_id: String) -> String:
	return _get_directory(account_id).path_join(character_id + EXTENSION)
