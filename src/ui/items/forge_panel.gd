class_name ForgePanel
extends VillagePanel
## Ferreira: aprimorar, reciclar, reforjar, encantar e fabricar.

enum Mode { UPGRADE, RECYCLE, REFORGE, ENCHANT, CRAFT }

const SLOT_SCENE: PackedScene = preload("res://src/ui/items/item_slot.tscn")
const MODE_KEYS: Array[StringName] = [
	&"FORGE_UPGRADE", &"FORGE_RECYCLE", &"FORGE_REFORGE", &"FORGE_ENCHANT", &"FORGE_CRAFT",
]
const HINT_KEYS: Array[StringName] = [
	&"FORGE_UPGRADE_HINT", &"FORGE_RECYCLE_HINT", &"FORGE_REFORGE_HINT", &"FORGE_ENCHANT_HINT", &"FORGE_CRAFT_HINT",
]
const SOUNDS: Array[StringName] = [&"anvil", &"shatter", &"reforge", &"enchant", &"anvil"]

var mode: Mode = Mode.UPGRADE
var chosen: ItemData
var marked: Array[ItemData] = []

var _tabs: Array[Button] = []
var _option: int = 0
var _uses_core: bool = false

@onready var _wallet: CostRow = %Wallet
@onready var _tab_row: HBoxContainer = %ForgeTabs
@onready var _hint: Label = %ForgeHint
@onready var _grid: HFlowContainer = %ForgeGrid
@onready var _quick: HBoxContainer = %QuickRow
@onready var _card: ItemCard = %ItemCard
@onready var _options: VBoxContainer = %Options
@onready var _preview: Label = %Preview
@onready var _cost: CostRow = %Cost
@onready var _action: Button = %ForgeAction


func _ready() -> void:
	super()
	var group: ButtonGroup = ButtonGroup.new()
	for index: int in MODE_KEYS.size():
		var tab: Button = _create_button(_tab_row, MODE_KEYS[index], group)
		tab.custom_minimum_size = Vector2(150, 54)
		tab.pressed.connect(set_mode.bind(index))
		_tabs.append(tab)
	for rarity: int in 3:
		var button: Button = _create_button(_quick, "")
		button.toggle_mode = false
		button.pressed.connect(_mark_rarity.bind(rarity))
	_action.pressed.connect(_act)


func set_mode(new_mode: Mode) -> void:
	mode = new_mode
	marked.clear()
	_option = 0
	_on_changed()


func choose(item: ItemData) -> void:
	if mode == Mode.RECYCLE:
		if item in marked:
			marked.erase(item)
		else:
			marked.append(item)
	if item != chosen:
		_option = 0
	chosen = item
	_refresh()


func _on_opened() -> void:
	chosen = null
	set_mode(mode)


func _on_changed() -> void:
	_wallet.show_wallet(character)
	for index: int in _tabs.size():
		_tabs[index].set_pressed_no_signal(index == mode)
	_hint.text = HINT_KEYS[mode]
	for rarity: int in _quick.get_child_count():
		(_quick.get_child(rarity) as Button).text = ItemText.get_mark_label(rarity)
	_quick.visible = mode == Mode.RECYCLE
	marked = marked.filter(func(item: ItemData) -> bool: return item in character.inventory)
	var pool: Array[ItemData] = _get_pool()
	if chosen not in pool:
		chosen = null if pool.is_empty() or mode == Mode.RECYCLE else pool[0]
	for old: Node in _grid.get_children():
		_grid.remove_child(old)
		old.queue_free()
	if mode == Mode.CRAFT:
		_fill_craft()
	else:
		for item: ItemData in pool:
			var view: ItemSlot = SLOT_SCENE.instantiate() as ItemSlot
			_grid.add_child(view)
			view.show_item(item)
			if App.items.is_worn(character, item):
				view.set_tag(tr(&"ITEM_WORN_TAG"))
			view.pressed.connect(choose.bind(item))
	_refresh()


func _get_pool() -> Array[ItemData]:
	if mode == Mode.CRAFT:
		return []
	var pool: Array[ItemData] = []
	if mode != Mode.RECYCLE:
		pool.append_array(character.get_worn_items())
	for item: ItemData in character.inventory:
		if mode != Mode.RECYCLE or not item.is_locked:
			pool.append(item)
	return pool


func _fill_craft() -> void:
	var group: ButtonGroup = ButtonGroup.new()
	for slot: int in ItemDefinition.SLOT_COUNT:
		var view: ItemSlot = SLOT_SCENE.instantiate() as ItemSlot
		view.toggle_mode = true
		view.button_group = group
		_grid.add_child(view)
		view.show_item(null, slot)
		view.set_tag(tr(ItemDefinition.SLOT_KEYS[slot]))
		view.pressed.connect(func() -> void:
			_option = slot
			_refresh()
		)


func _refresh() -> void:
	for view: Node in _grid.get_children():
		var slot: ItemSlot = view as ItemSlot
		if mode == Mode.CRAFT:
			slot.set_chosen(slot.get_index() == _option)
		else:
			slot.set_chosen(slot.item in marked if mode == Mode.RECYCLE else slot.item == chosen)
	for old: Node in _options.get_children():
		_options.remove_child(old)
		old.queue_free()
	_card.visible = mode != Mode.CRAFT
	_card.show_item(chosen, character, mode == Mode.REFORGE or mode == Mode.ENCHANT)
	_preview.text = ""
	_action.text = MODE_KEYS[mode]
	_action.disabled = true
	_cost.show_cost(MaterialCost.create(0))
	match mode:
		Mode.UPGRADE:
			_refresh_upgrade()
		Mode.RECYCLE:
			_refresh_recycle()
		Mode.REFORGE:
			_refresh_reforge()
		Mode.ENCHANT:
			_refresh_enchant()
		Mode.CRAFT:
			_refresh_craft()


func _refresh_upgrade() -> void:
	if chosen == null:
		return
	if not App.items.can_upgrade(chosen):
		_preview.text = tr(&"FORGE_MAXED")
		return
	var next: ItemData = ItemData.from_dictionary(chosen.to_dictionary())
	next.upgrade += 1
	_preview.text = "+%d → +%d\n%s → %s" % [
		chosen.upgrade, next.upgrade, ItemText.get_main_line(chosen), ItemText.get_main_line(next),
	]
	_set_cost(ContentDB.items.forge.get_upgrade_cost(chosen.upgrade, chosen.rarity))


func _refresh_recycle() -> void:
	var total: MaterialCost = MaterialCost.create(0)
	for item: ItemData in marked:
		var value: MaterialCost = App.items.get_recycle_value(item)
		total.scrap += value.scrap
		total.essence += value.essence
		total.core += value.core
	_preview.text = "" if marked.is_empty() else tr(&"FORGE_MARKED").format({"count": marked.size()})
	_cost.show_cost(total, null, "+")
	_action.disabled = marked.is_empty()


func _refresh_reforge() -> void:
	if chosen == null:
		return
	var group: ButtonGroup = ButtonGroup.new()
	for index: int in chosen.affixes.size():
		_add_option(ItemText.get_affix_line(chosen, chosen.affixes[index]), index, group)
	_set_cost(ContentDB.items.forge.get_reforge_cost(chosen.rarity))


func _refresh_enchant() -> void:
	if chosen == null:
		return
	var group: ButtonGroup = ButtonGroup.new()
	var enchants: Array[EnchantDefinition] = _get_enchants()
	for index: int in enchants.size():
		_add_option("%s: %s" % [tr(enchants[index].name_key), tr(enchants[index].description_key)], index, group)
	_set_cost(ContentDB.items.forge.enchant_cost)
	if enchants.is_empty() or enchants[mini(_option, enchants.size() - 1)].id == chosen.enchant_id:
		_action.disabled = true


func _refresh_craft() -> void:
	_preview.text = tr(&"FORGE_CRAFT_PREVIEW").format({
		"slot": tr(ItemDefinition.SLOT_KEYS[_option]), "level": character.level,
		"rarity": tr(ItemRarityTable.NAME_KEYS[
			ItemRarityTable.Rarity.EPIC if _uses_core else ItemRarityTable.Rarity.UNCOMMON
		]),
	})
	var toggle: Button = _create_button(_options, tr(&"FORGE_USE_CORE"))
	toggle.set_pressed_no_signal(_uses_core)
	toggle.toggled.connect(func(pressed: bool) -> void:
		_uses_core = pressed
		_refresh()
	)
	_set_cost(App.items.get_craft_cost(_uses_core))
	if App.items.is_full(character):
		_action.disabled = true
		_preview.text += "\n" + tr(&"FORGE_BAG_FULL")


func _set_cost(cost: MaterialCost) -> void:
	_cost.show_cost(cost, character)
	_action.disabled = not App.items.can_pay(character, cost)


func _get_enchants() -> Array[EnchantDefinition]:
	var slot: ItemDefinition.Slot = ContentDB.items.get_base(chosen).slot
	return ContentDB.get_enchants().filter(func(enchant: EnchantDefinition) -> bool: return enchant.allows(slot))


func _add_option(text: String, index: int, group: ButtonGroup) -> void:
	var button: Button = _create_button(_options, text, group)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.set_pressed_no_signal(index == _option)
	button.pressed.connect(func() -> void:
		_option = index
		_refresh.call_deferred()
	)


func _create_button(parent: Node, text: String, group: ButtonGroup = null) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.toggle_mode = true
	button.button_group = group
	button.theme_type_variation = &"FilterButton"
	button.custom_minimum_size.y = 46.0
	parent.add_child(button)
	return button


func _mark_rarity(rarity: int) -> void:
	for item: ItemData in _get_pool():
		if item.rarity == rarity and item not in marked:
			marked.append(item)
	_refresh()


func _act() -> void:
	var error: Error = FAILED
	match mode:
		Mode.UPGRADE:
			error = await App.items.upgrade(character, chosen)
		Mode.RECYCLE:
			error = await App.items.recycle(character, marked.duplicate())
		Mode.REFORGE:
			error = await App.items.reforge(character, chosen, _option)
		Mode.ENCHANT:
			error = await App.items.enchant(character, chosen, _get_enchants()[_option])
		Mode.CRAFT:
			error = await App.items.craft(character, _option, _uses_core)
	if error == OK:
		Audio.play(SOUNDS[mode])
		if mode == Mode.CRAFT:
			_preview.text = tr(&"FORGE_CRAFTED").format({"name": ItemText.get_title(character.inventory[-1])})
