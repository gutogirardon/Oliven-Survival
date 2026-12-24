extends GutTest

const PATH: String = "user://test_store/hero.json"
const Problem = CharacterNameRules.Problem


func before_each() -> void:
	JsonStore.remove(PATH)


func after_all() -> void:
	JsonStore.remove(PATH)
	DirAccess.remove_absolute(PATH.get_base_dir())


func test_name_rules() -> void:
	var taken: Array[String] = ["Mira"]
	assert_eq(CharacterNameRules.check("", taken), Problem.EMPTY)
	assert_eq(CharacterNameRules.check("   ", taken), Problem.EMPTY)
	assert_eq(CharacterNameRules.check("Zé", taken), Problem.TOO_SHORT)
	assert_eq(CharacterNameRules.check("abcdefghijklmnopq", taken), Problem.TOO_LONG)
	assert_eq(CharacterNameRules.check("a[b]c", taken), Problem.INVALID_CHARACTER)
	assert_eq(CharacterNameRules.check(" MIRA ", taken), Problem.TAKEN)
	for good: String in ["João", "D'Arc", "Ana-Lú 2", "Åse", "勇者さん"]:
		assert_eq(CharacterNameRules.check(good, taken), Problem.NONE, good)
	assert_eq(CharacterNameRules.normalize("  Sir   Bento "), "Sir Bento")


func test_round_trip_keeps_every_field() -> void:
	var original: CharacterData = CharacterData.create(2, "João D'Arc", &"monk")
	assert_eq(JsonStore.write(PATH, original.to_dictionary()), OK)
	var data: Dictionary = JsonStore.read(PATH)
	assert_eq(CharacterData.from_dictionary(data).to_dictionary(), original.to_dictionary())


func test_ids_are_unique_uuids() -> void:
	var pattern: RegEx = RegEx.create_from_string("^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$")
	var seen: Dictionary[String, bool] = {}
	for _index: int in 100:
		var id: String = CharacterData.create(0, "Mira", &"monk").id
		assert_not_null(pattern.search(id), id)
		seen[id] = true
	assert_eq(seen.size(), 100)


func test_corrupted_file_is_recovered_from_the_backup() -> void:
	JsonStore.write(PATH, {"value": "primeiro"})
	JsonStore.write(PATH, {"value": "segundo"})
	_overwrite("{ lixo")
	assert_eq(JsonStore.read(PATH), {"value": "primeiro"})
	# Gravar de novo não troca a cópia boa pelo arquivo corrompido.
	JsonStore.write(PATH, {"value": "terceiro"})
	_overwrite("")
	assert_eq(JsonStore.read(PATH), {"value": "primeiro"})


func test_changed_content_is_rejected() -> void:
	JsonStore.write(PATH, {"value": 1})
	_overwrite(FileAccess.get_file_as_string(PATH).replace("value", "valor"))
	assert_null(JsonStore.read(PATH))


func test_missing_file_is_null() -> void:
	assert_null(JsonStore.read(PATH))


func test_incomplete_character_is_rejected() -> void:
	assert_null(CharacterData.from_dictionary({"id": "x", "slot": 0}))


func _overwrite(text: String) -> void:
	var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(text)
	file.close()
