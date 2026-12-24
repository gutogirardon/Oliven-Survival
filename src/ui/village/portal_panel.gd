class_name PortalPanel
extends VillagePanel
## Portal das masmorras: escolha do mapa e do deck antes de partir.

signal departed(arena_id: StringName, dungeon_level: int, starts_at_boss: bool)

const CARD_SCENE: PackedScene = preload("res://src/ui/village/map_card.tscn")

static var _last_map: int = 0

var selected: int = 0
var dungeon_level: int = 1

var _cards: Array[MapCard] = []

@onready var _row: HBoxContainer = %MapRow
@onready var _portrait: TextureRect = %BossPortrait
@onready var _boss_name: Label = %BossName
@onready var _boss_epithet: Label = %BossEpithet
@onready var _drops: HBoxContainer = %Drops
@onready var _level: Label = %DungeonLevel
@onready var _level_note: Label = %DungeonNote
@onready var _lower: Button = %LowerLevel
@onready var _raise: Button = %RaiseLevel
@onready var _start: Button = %StartRun
## Só com DevOptions.boss_shortcut ligado.
@onready var _start_boss: Button = %StartBoss
@onready var _deck: Button = %DeckChoice
@onready var _status: Label = %DeckReadiness


func _ready() -> void:
	super()
	for arena: ArenaDefinition in ContentDB.get_all_arenas():
		var card: MapCard = CARD_SCENE.instantiate() as MapCard
		_row.add_child(card)
		card.setup(arena)
		card.pressed.connect(select.bind(_cards.size()))
		_cards.append(card)
	_start.pressed.connect(func() -> void: departed.emit(_cards[selected].arena.id, dungeon_level, false))
	_start_boss.visible = ContentDB.dev_options.boss_shortcut
	_start_boss.pressed.connect(func() -> void: departed.emit(_cards[selected].arena.id, dungeon_level, true))
	_deck.pressed.connect(_use_next_deck)
	_lower.pressed.connect(func() -> void: set_dungeon_level(dungeon_level - 1))
	_raise.pressed.connect(func() -> void: set_dungeon_level(dungeon_level + 1))


func get_first_focus() -> Control:
	return _deck if _start.disabled else _start


func select(index: int) -> void:
	selected = wrapi(index, 0, _cards.size())
	_last_map = selected
	for card_index: int in _cards.size():
		_cards[card_index].set_chosen(card_index == selected)
	if character != null:
		set_dungeon_level(App.progress.get_dungeon_limit(character, _cards[selected].arena))
		_show_boss(_cards[selected].arena.wave_rules.boss)


func set_dungeon_level(level: int) -> void:
	var arena: ArenaDefinition = _cards[selected].arena
	var limit: int = App.progress.get_dungeon_limit(character, arena)
	dungeon_level = clampi(level, arena.base_level, limit)
	_level.text = tr(&"DUNGEON_LEVEL").format({"level": dungeon_level})
	_level_note.text = tr(&"DUNGEON_NOTE").format({
		"low": dungeon_level, "high": dungeon_level + ContentDB.loot_rules.level_spread, "limit": limit,
	})
	_lower.disabled = dungeon_level <= arena.base_level
	_raise.disabled = dungeon_level >= limit


## Quem espera no fim e o que pode deixar cair.
func _show_boss(boss: BossDefinition) -> void:
	_portrait.texture = boss.portrait
	_boss_name.text = boss.name_key
	_boss_epithet.text = boss.epithet_key
	for old: Node in _drops.get_children():
		_drops.remove_child(old)
		old.queue_free()
	for drop: CardDrop in boss.drops:
		var icon: TextureRect = TextureRect.new()
		icon.texture = drop.card.icon
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(56, 56)
		_drops.add_child(icon)
		var label: Label = Label.new()
		var is_owned: bool = character.collection.has(drop.card.id)
		label.text = "%s\n%s" % [
			tr(drop.card.name_key),
			tr(&"DROP_OWNED") if is_owned else tr(&"DROP_CHANCE").format({"chance": roundi(drop.chance * 100.0)}),
		]
		label.add_theme_font_size_override(&"font_size", 20)
		label.add_theme_color_override(&"font_color", ContentDB.rarities.get_color(drop.card.rarity))
		_drops.add_child(label)


func _on_opened() -> void:
	select(_last_map)
	_on_changed()


func _on_changed() -> void:
	var deck: DeckData = character.get_active_deck()
	_deck.text = tr(&"PORTAL_DECK").format({"name": GameLanguage.get_deck_title(deck)})
	_status.text = LibraryPanel.describe_deck(character, deck)
	_start.disabled = not App.is_active_deck_ready()
	_start_boss.disabled = _start.disabled


func _use_next_deck() -> void:
	if character.decks.size() > 1:
		await App.progress.select_deck(character, (character.active_deck + 1) % character.decks.size())


func _input(event: InputEvent) -> void:
	if visible:
		for step: int in [-1, 1]:
			if event.is_action_pressed(&"move_left" if step < 0 else &"move_right"):
				get_viewport().set_input_as_handled()
				Audio.play(&"ui_move")
				select(selected + step)
				return
	super(event)
