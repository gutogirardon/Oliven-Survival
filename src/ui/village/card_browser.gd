class_name CardBrowser
extends VBoxContainer
## Grade de cartas com busca e filtros. Quem usa decide quais cartas entram
## (accepts) e como cada uma aparece (decorate).

signal card_chosen(card: CardDefinition)

const TILE_SCENE: PackedScene = preload("res://src/ui/village/card_tile.tscn")
const ANY: int = -1

var accepts: Callable = func(_card: CardDefinition) -> bool: return true
var decorate: Callable = func(_tile: CardTile) -> void: pass
var chosen: CardDefinition

var _category: int = ANY
var _rarity: int = ANY
var _tiles: Array[CardTile] = []

@onready var _grid: HFlowContainer = %Grid
@onready var _filters: HBoxContainer = %Filters
@onready var _rarity_button: Button = %RarityFilter
@onready var _search: LineEdit = %Search
@onready var _empty: Label = %EmptyMessage


func _ready() -> void:
	var group: ButtonGroup = ButtonGroup.new()
	_add_filter(group, &"FILTER_ALL", ANY)
	for category: int in CardDefinition.CATEGORY_KEYS.size():
		_add_filter(group, StringName("FILTER_%d" % category), category)
	(_filters.get_child(0) as Button).button_pressed = true
	_rarity_button.pressed.connect(_cycle_rarity)
	_search.text_changed.connect(func(_text: String) -> void: refresh())
	var cards: Array[CardDefinition] = ContentDB.get_all_cards()
	for card: CardDefinition in cards:
		var tile: CardTile = TILE_SCENE.instantiate() as CardTile
		_grid.add_child(tile)
		tile.setup(card)
		tile.pressed.connect(choose.bind(card))
		_tiles.append(tile)
	_apply_language()


## Atualiza quais cartas aparecem e a aparência delas, sem recriar nada.
func refresh() -> void:
	var term: String = _simplify(_search.text)
	var first: CardDefinition = null
	var keeps_chosen: bool = false
	for tile: CardTile in _tiles:
		var card: CardDefinition = tile.card
		tile.visible = (
			(_category == ANY or card.category == _category)
			and (_rarity == ANY or card.rarity == _rarity)
			and (term.is_empty() or _simplify(tr(card.name_key)).contains(term))
			and accepts.call(card)
		)
		if not tile.visible:
			continue
		decorate.call(tile)
		if first == null:
			first = card
		if card == chosen:
			keeps_chosen = true
	_empty.visible = first == null
	choose(chosen if keeps_chosen else first)


func choose(card: CardDefinition) -> void:
	chosen = card
	for tile: CardTile in _tiles:
		tile.set_chosen(tile.card == card)
	card_chosen.emit(card)


## A carta escolhida, para teclado e gamepad começarem nela.
func get_chosen_tile() -> CardTile:
	for tile: CardTile in _tiles:
		if tile.card == chosen and tile.visible:
			return tile
	return null


func reset_search() -> void:
	_search.text = ""


func get_visible_cards() -> Array[CardDefinition]:
	var cards: Array[CardDefinition] = []
	for tile: CardTile in _tiles:
		if tile.visible:
			cards.append(tile.card)
	return cards


## "Regeneração" e "regeneracao" são a mesma busca.
static func _simplify(text: String) -> String:
	var result: String = text.to_lower().strip_edges()
	var pairs: Dictionary[String, String] = {
		"á": "a", "à": "a", "ã": "a", "â": "a", "é": "e", "ê": "e", "í": "i",
		"ñ": "n", "ü": "u", "ó": "o", "ô": "o", "õ": "o", "ú": "u", "ç": "c",
	}
	for accented: String in pairs:
		result = result.replace(accented, pairs[accented])
	return result


func _add_filter(group: ButtonGroup, key: StringName, category: int) -> void:
	var button: Button = Button.new()
	button.text = key
	button.toggle_mode = true
	button.button_group = group
	button.theme_type_variation = &"FilterButton"
	button.custom_minimum_size.y = 48.0
	button.pressed.connect(func() -> void:
		_category = category
		refresh()
	)
	_filters.add_child(button)


func _cycle_rarity() -> void:
	_rarity = _rarity + 1 if _rarity + 1 < CardDefinition.RARITY_KEYS.size() else ANY
	_show_rarity()
	refresh()


func _show_rarity() -> void:
	var rarity_name: String = tr(&"FILTER_ANY_RARITY")
	if _rarity != ANY:
		rarity_name = tr(&"FILTER_RARITY").format({"rarity": tr(CardDefinition.RARITY_KEYS[_rarity])})
	_rarity_button.text = rarity_name


func _sort(a: CardDefinition, b: CardDefinition) -> bool:
	if a.category != b.category:
		return a.category < b.category
	if a.rarity != b.rarity:
		return a.rarity < b.rarity
	return tr(a.name_key).naturalnocasecmp_to(tr(b.name_key)) < 0


## A ordem alfabética muda com o idioma.
func _apply_language() -> void:
	_tiles.sort_custom(func(a: CardTile, b: CardTile) -> bool: return _sort(a.card, b.card))
	for index: int in _tiles.size():
		_grid.move_child(_tiles[index], index)
	_show_rarity()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_apply_language()
