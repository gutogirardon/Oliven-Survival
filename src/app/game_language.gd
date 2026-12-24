class_name GameLanguage
## Idioma da interface. Sem escolha gravada, segue o do aparelho.
## Trocar atualiza a tela na hora: textos por chave se traduzem sozinhos, e quem
## monta frases no código refaz em NOTIFICATION_TRANSLATION_CHANGED.

const SETTINGS_PATH: String = "user://language.json"
const FALLBACK: String = "en"
## Cada idioma aparece escrito nele mesmo, para ser achado por quem o fala.
const NAMES: Dictionary[String, String] = {
	"pt_BR": "Português (BR)",
	"en": "English",
	"es": "Español",
}


## Aplica a escolha gravada, se ainda existir, ou o idioma do aparelho.
static func load_saved(path: String = SETTINGS_PATH) -> void:
	var data: Variant = JsonStore.read(path)
	var saved: String = str((data as Dictionary).get("locale", "")) if data is Dictionary else ""
	TranslationServer.set_locale(saved if NAMES.has(saved) else match_device(OS.get_locale()))


static func choose(locale: String, path: String = SETTINGS_PATH) -> void:
	if not NAMES.has(locale):
		return
	TranslationServer.set_locale(locale)
	var error: Error = JsonStore.write(path, {"locale": locale})
	if error != OK:
		push_error("Falha ao gravar o idioma: %s" % error_string(error))


static func get_current() -> String:
	return match_device(TranslationServer.get_locale())


## pt_PT vira pt_BR, es_MX vira es; o que o jogo não fala vira inglês.
static func match_device(device_locale: String) -> String:
	var language: String = device_locale.left(2).to_lower()
	for locale: String in NAMES:
		if locale.left(2) == language:
			return locale
	return FALLBACK


## Português e espanhol escrevem 1.000 e 7,5; inglês, 1,000 e 7.5.
static func uses_decimal_comma() -> bool:
	return not TranslationServer.get_locale().begins_with("en")


## O deck inicial guarda o nome no idioma em que foi criado. Se o jogador não o
## renomeou, aparece no idioma atual.
static func get_deck_title(deck: DeckData) -> String:
	for locale: String in NAMES:
		var translation: Translation = TranslationServer.get_translation_object(locale)
		if translation != null and deck.name == String(translation.get_message(&"DECK_DEFAULT_NAME")):
			return TranslationServer.translate(&"DECK_DEFAULT_NAME")
	return deck.name
