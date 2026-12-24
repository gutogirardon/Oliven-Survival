extends GutTest
## Escolha de idioma: gravação, aparelho e troca com a tela aberta.

const PATH: String = "user://test_language.json"
const PICKER: PackedScene = preload("res://src/ui/widgets/language_picker.tscn")
const PAUSE: PackedScene = preload("res://src/ui/screens/pause_panel.tscn")

var _before: String


func before_each() -> void:
	_before = TranslationServer.get_locale()


func after_each() -> void:
	TranslationServer.set_locale(_before)
	JsonStore.remove(PATH)
	get_tree().paused = false


func test_choice_is_saved_and_bad_values_are_ignored() -> void:
	GameLanguage.choose("es", PATH)
	assert_eq(tr(&"PAUSE_LEAVE"), "Volver a la ciudad")
	GameLanguage.choose("xx", PATH)
	assert_eq(GameLanguage.get_current(), "es")
	TranslationServer.set_locale("en")
	assert_eq(tr(&"PAUSE_LEAVE"), "Return to town")
	GameLanguage.load_saved(PATH)
	assert_eq(GameLanguage.get_current(), "es")


func test_device_language_is_matched() -> void:
	assert_eq(GameLanguage.match_device("pt_PT"), "pt_BR")
	assert_eq(GameLanguage.match_device("es_MX"), "es")
	assert_eq(GameLanguage.match_device("en_GB"), "en")
	assert_eq(GameLanguage.match_device("fr_FR"), "en")


func test_numbers_and_untouched_deck_follow_the_language() -> void:
	var deck: DeckData = DeckData.new()
	deck.name = "Deck inicial"
	TranslationServer.set_locale("es")
	assert_eq(CardEffect.format_number(7.5), "7,5")
	assert_eq(MonumentPanel.format_number(12000), "12.000")
	assert_eq(GameLanguage.get_deck_title(deck), "Mazo inicial")
	TranslationServer.set_locale("en")
	assert_eq(MonumentPanel.format_number(12000), "12,000")
	assert_eq(GameLanguage.get_deck_title(deck), "Starting deck")
	deck.name = "Gelo"
	assert_eq(GameLanguage.get_deck_title(deck), "Gelo")


func test_picker_marks_the_current_language() -> void:
	TranslationServer.set_locale("pt_BR")
	var picker: LanguagePicker = add_child_autofree(PICKER.instantiate())
	var pressed: Callable = func() -> Array[String]:
		var names: Array[String] = []
		for child: Node in picker.get_children():
			if child is Button and (child as Button).button_pressed:
				names.append((child as Button).text)
		return names
	assert_eq(pressed.call(), ["Português (BR)"] as Array[String])
	TranslationServer.set_locale("es")
	await wait_physics_frames(1)
	assert_eq(pressed.call(), ["Español"] as Array[String])


func test_pause_offers_the_three_languages() -> void:
	var panel: PausePanel = add_child_autofree(PAUSE.instantiate())
	panel.open()
	assert_true((panel.get_node("Content/Language") as LanguagePicker).is_visible_in_tree())
	assert_eq(String((panel.get_node("%Leave") as Button).text), "PAUSE_LEAVE")


func test_every_text_keeps_its_placeholders_in_all_languages() -> void:
	var file: FileAccess = FileAccess.open("res://assets/i18n/strings.csv", FileAccess.READ)
	if file == null:
		pending("o CSV só existe no projeto")
		return
	var pattern: RegEx = RegEx.create_from_string("\\{\\w+\\}")
	assert_eq(file.get_csv_line(), PackedStringArray(["keys", "pt_BR", "en", "es"]))
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() < 2:
			continue
		assert_eq(row.size(), 4, row[0])
		var found: Array[Array] = []
		for column: int in range(1, row.size()):
			assert_false(row[column].is_empty(), row[0])
			var marks: Array[String] = []
			for item: RegExMatch in pattern.search_all(row[column]):
				marks.append(item.get_string())
			marks.sort()
			found.append(marks)
		assert_true(found.all(func(marks: Array) -> bool: return marks == found[0]), row[0])
