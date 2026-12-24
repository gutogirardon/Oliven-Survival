class_name LibraryPanel
extends VillagePanel
## Biblioteca: só cartas. Coleção, decks, subir de nível e quebrar.
## Cartas são passivas: valem a partida toda enquanto estiverem no deck.

@onready var _browser: CardBrowser = %Browser
@onready var _detail: CardDetail = %Detail
@onready var _count: Label = %CollectionCount
@onready var _deck_name: Label = %DeckName
@onready var _deck_status: Label = %DeckStatus
@onready var _only_deck: Button = %OnlyDeck
@onready var _previous: Button = %PreviousDeck
@onready var _next: Button = %NextDeck
@onready var _new: Button = %NewDeck
@onready var _delete: Button = %DeleteDeck
@onready var _toggle: Button = %ToggleCard
@onready var _upgrade: Button = %UpgradeCard
@onready var _break: Button = %BreakCard
@onready var _dialog: AskDialog = %AskDialog


func _ready() -> void:
	super()
	_browser.accepts = _accepts
	_browser.decorate = _decorate
	_browser.card_chosen.connect(_show_card)
	_only_deck.toggled.connect(func(_pressed: bool) -> void: _browser.refresh())
	_previous.pressed.connect(_step_deck.bind(-1))
	_next.pressed.connect(_step_deck.bind(1))
	_new.pressed.connect(_create_deck)
	(%RenameDeck as Button).pressed.connect(_rename_deck)
	_delete.pressed.connect(_delete_deck)
	_toggle.pressed.connect(_toggle_card)
	_upgrade.pressed.connect(_upgrade_card)
	_break.pressed.connect(_break_card)


func get_first_focus() -> Control:
	return _browser.get_chosen_tile()


func _on_opened() -> void:
	_browser.reset_search()
	_only_deck.set_pressed_no_signal(false)
	_on_changed()


func _on_changed() -> void:
	var deck: DeckData = character.get_active_deck()
	_count.text = tr(&"LIBRARY_COUNT").format({
		"owned": character.collection.size(), "total": ContentDB.get_all_cards().size(),
	})
	_deck_name.text = GameLanguage.get_deck_title(deck)
	_deck_status.text = describe_deck(character, deck)
	var is_ready: bool = App.progress.check_deck(character, deck) == DeckRules.Problem.NONE
	_deck_status.add_theme_color_override(
		&"font_color", Color(0.62, 0.85, 0.52) if is_ready else Color(0.98, 0.62, 0.45)
	)
	_previous.disabled = character.decks.size() < 2
	_next.disabled = _previous.disabled
	_delete.disabled = _previous.disabled
	_new.disabled = character.decks.size() >= ContentDB.rules.max_decks
	_browser.refresh()


static func describe_deck(owner_character: CharacterData, deck: DeckData) -> String:
	var key: StringName = &"DECK_READY"
	match App.progress.check_deck(owner_character, deck):
		DeckRules.Problem.TOO_FEW:
			key = &"DECK_EMPTY"
		DeckRules.Problem.TOO_MANY:
			key = &"DECK_OVERFULL"
	return TranslationServer.translate(key).format({
		"count": deck.card_ids.size(), "max": App.progress.get_deck_capacity(owner_character),
	})


func _accepts(card: CardDefinition) -> bool:
	return not _only_deck.button_pressed or card.id in character.get_active_deck().card_ids


func _decorate(tile: CardTile) -> void:
	if not character.collection.has(tile.card.id):
		tile.set_look(CardTile.Look.LOCKED, tr(
			&"TILE_BESTIARY" if ContentDB.get_card_monster(tile.card.id) != null
			else &"TILE_BOSS" if tile.card.is_exclusive else &"TILE_LOCKED"
		))
	elif tile.card.id in character.get_active_deck().card_ids:
		tile.set_look(CardTile.Look.MARKED, _describe_level(tile.card))
	else:
		tile.set_look(CardTile.Look.PLAIN, _describe_level(tile.card))


## "Nv 2" e quantas cópias já juntou para o próximo.
func _describe_level(card: CardDefinition) -> String:
	var cost: Vector2i = App.progress.get_card_upgrade_cost(character, card)
	var text: String = tr(&"TILE_LEVEL").format({"level": character.collection[card.id]})
	if cost.x > 0:
		text += "  %d/%d" % [character.card_copies.get(card.id, 0), cost.x]
	return text


func _show_card(card: CardDefinition) -> void:
	_detail.show_card(card, 0 if card == null else character.collection.get(card.id, 0))
	_toggle.visible = card != null
	_show_upgrade(card)
	_break.visible = card != null and character.collection.has(card.id)
	if _break.visible:
		_break.text = tr(&"CARD_BREAK").format({"coins": App.progress.get_break_value(card)})
		_break.disabled = not App.progress.can_break(character, card)
	if card == null:
		return
	var deck: DeckData = character.get_active_deck()
	var is_owned: bool = character.collection.has(card.id)
	var is_in_deck: bool = card.id in deck.card_ids
	_toggle.disabled = not is_owned or (not is_in_deck and deck.card_ids.size() >= App.progress.get_deck_capacity(character))
	if not is_owned:
		_toggle.text = &"LIBRARY_BESTIARY" if ContentDB.get_card_monster(card.id) != null else &"LIBRARY_BOSS" if card.is_exclusive else &"LIBRARY_LOCKED"
	else:
		_toggle.text = &"DECK_REMOVE" if is_in_deck else &"DECK_ADD"


func _show_upgrade(card: CardDefinition) -> void:
	var cost: Vector2i = Vector2i.ZERO if card == null else App.progress.get_card_upgrade_cost(character, card)
	_upgrade.visible = cost.x > 0
	if cost.x > 0:
		_upgrade.disabled = not App.progress.can_upgrade_card(character, card)
		_upgrade.text = tr(&"CARD_UPGRADE").format({
			"have": character.card_copies.get(card.id, 0), "copies": cost.x, "coins": cost.y,
		})


func _upgrade_card() -> void:
	if await App.progress.upgrade_card(character, _browser.chosen) == OK:
		Audio.play(&"card_new")


func _toggle_card() -> void:
	if await App.progress.toggle_card(character, _browser.chosen.id) == OK:
		Audio.play(&"card_pick")


func _step_deck(step: int) -> void:
	await App.progress.select_deck(
		character, wrapi(character.active_deck + step, 0, character.decks.size())
	)


func _create_deck() -> void:
	var suggestion: String = tr(&"DECK_NEW_NAME").format({"number": character.decks.size() + 1})
	var reply: Variant = await _dialog.ask_text(tr(&"DECK_NEW_QUESTION"), &"DECK_CREATE", suggestion)
	if reply != null:
		await App.progress.create_deck(character, str(reply))
	_new.grab_focus()


func _rename_deck() -> void:
	var reply: Variant = await _dialog.ask_text(
		tr(&"DECK_RENAME_QUESTION"), &"DECK_SAVE", GameLanguage.get_deck_title(character.get_active_deck())
	)
	if reply != null:
		await App.progress.rename_deck(character, character.active_deck, str(reply))


func _delete_deck() -> void:
	var question: String = tr(&"DECK_DELETE_QUESTION").format({"name": GameLanguage.get_deck_title(character.get_active_deck())})
	if await _dialog.ask(question, &"DECK_DELETE", true) != null:
		await App.progress.delete_deck(character, character.active_deck)


func _break_card() -> void:
	var card: CardDefinition = _browser.chosen
	# Uma cópia repetida: nada se perde, não precisa perguntar.
	if character.card_copies.get(card.id, 0) == 0:
		var names: PackedStringArray = PackedStringArray()
		for deck: DeckData in App.progress.get_decks_with(character, card.id):
			names.append(GameLanguage.get_deck_title(deck))
		var question: String = tr(&"CARD_BREAK_QUESTION").format({
			"card": tr(card.name_key), "count": App.progress.get_break_value(card),
		})
		if card.is_exclusive:
			question += "\n" + tr(&"CARD_BREAK_EXCLUSIVE")
		if not names.is_empty():
			question += "\n" + tr(&"CARD_BREAK_DECKS").format({"decks": ", ".join(names)})
		if await _dialog.ask(question, &"CARD_BREAK_CONFIRM", true) == null:
			return
	if await App.progress.break_card(character, card) == OK:
		Audio.play(&"shatter")
