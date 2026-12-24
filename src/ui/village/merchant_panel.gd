class_name MerchantPanel
extends VillagePanel
## Mercador: vende equipamentos simples e compra os que o jogador não quer.
## Cartas não passam por aqui; ficam na biblioteca.

const SLOT_SCENE: PackedScene = preload("res://src/ui/items/item_slot.tscn")

var chosen: ItemData
var marked: Array[ItemData] = []

var _is_selling: bool = false

@onready var _wallet: CostRow = %Wallet
@onready var _buy_tab: Button = %BuyTab
@onready var _sell_tab: Button = %SellTab
@onready var _hint: Label = %ShopHint
@onready var _quick: HBoxContainer = %QuickRow
@onready var _grid: HFlowContainer = %ShopGrid
@onready var _sheet_scroll: ScrollContainer = %SheetScroll
@onready var _sheet: CharacterSheet = %Sheet
@onready var _card: ItemCard = %ItemCard
@onready var _note: Label = %Note
@onready var _cost: CostRow = %Cost
@onready var _action: Button = %TradeAction


func _ready() -> void:
	super()
	var group: ButtonGroup = ButtonGroup.new()
	_buy_tab.button_group = group
	_sell_tab.button_group = group
	_buy_tab.pressed.connect(set_selling.bind(false))
	_sell_tab.pressed.connect(set_selling.bind(true))
	for rarity: int in 3:
		var button: Button = Button.new()
		button.theme_type_variation = &"FilterButton"
		button.custom_minimum_size.y = 46.0
		button.pressed.connect(_mark_rarity.bind(rarity))
		_quick.add_child(button)
	_action.pressed.connect(_trade)


func set_selling(selling: bool) -> void:
	for rarity: int in _quick.get_child_count():
		(_quick.get_child(rarity) as Button).text = ItemText.get_mark_label(rarity)
	_is_selling = selling
	_buy_tab.set_pressed_no_signal(not selling)
	_sell_tab.set_pressed_no_signal(selling)
	marked.clear()
	chosen = null
	_on_changed()


func choose(item: ItemData) -> void:
	if _is_selling:
		if item in marked:
			marked.erase(item)
		else:
			marked.append(item)
	chosen = item
	_refresh()


func _on_opened() -> void:
	if App.items.needs_restock(character):
		await App.items.restock(character)
	set_selling(false)


func _on_changed() -> void:
	_wallet.show_wallet(character)
	_hint.text = &"MERCHANT_SELL_HINT" if _is_selling else &"MERCHANT_BUY_HINT"
	_quick.visible = _is_selling
	_sheet_scroll.visible = not _is_selling
	(%SheetTitle as Label).visible = not _is_selling
	(_grid.get_parent() as Control).size_flags_vertical = SIZE_EXPAND_FILL if _is_selling else SIZE_FILL
	(_grid.get_parent() as Control).custom_minimum_size.y = 0.0 if _is_selling else 176.0
	var pool: Array[ItemData] = _get_pool()
	marked = marked.filter(func(item: ItemData) -> bool: return item in pool)
	if chosen not in pool:
		chosen = null if pool.is_empty() or _is_selling else pool[0]
	for old: Node in _grid.get_children():
		_grid.remove_child(old)
		old.queue_free()
	for item: ItemData in pool:
		var view: ItemSlot = SLOT_SCENE.instantiate() as ItemSlot
		_grid.add_child(view)
		view.show_item(item)
		view.set_tag(str(_get_value(item)))
		view.pressed.connect(choose.bind(item))
	_refresh()


func _get_pool() -> Array[ItemData]:
	if not _is_selling:
		return character.shop_stock.duplicate()
	return character.inventory.filter(func(item: ItemData) -> bool: return not item.is_locked)


func _get_value(item: ItemData) -> int:
	return ContentDB.items.shop.get_sell_value(item) if _is_selling else ContentDB.items.shop.get_price(item)


func _refresh() -> void:
	for view: Node in _grid.get_children():
		var slot: ItemSlot = view as ItemSlot
		slot.set_chosen(slot.item in marked if _is_selling else slot.item == chosen)
	_card.show_item(chosen, character)
	_note.text = ""
	_action.text = &"MERCHANT_SELL" if _is_selling else &"MERCHANT_BUY"
	if _is_selling:
		_refresh_sell()
	else:
		_refresh_buy()


func _refresh_buy() -> void:
	var current: StatBlock = ItemText.create_stats(character, character.get_worn_items())
	_action.disabled = true
	if chosen == null:
		_sheet.show_stats(current)
		_cost.show_cost(MaterialCost.create(0))
		_note.text = &"MERCHANT_SOLD_OUT"
		return
	_sheet.show_stats(current, ItemText.create_stats(character, ItemText.get_items_with(character, chosen)))
	var price: int = _get_value(chosen)
	_cost.show_cost(MaterialCost.create(price), character)
	_action.disabled = not App.items.can_buy(character, chosen)
	if App.items.is_full(character):
		_note.text = &"FORGE_BAG_FULL"
	elif character.coins < price:
		_note.text = tr(&"MERCHANT_MISSING").format({"count": price - character.coins})


func _refresh_sell() -> void:
	var total: int = 0
	for item: ItemData in marked:
		total += _get_value(item)
	_cost.show_cost(MaterialCost.create(total), null, "+")
	_action.disabled = marked.is_empty()
	if character.inventory.is_empty():
		_note.text = &"MERCHANT_NOTHING"
	elif not marked.is_empty():
		_note.text = tr(&"MERCHANT_MARKED").format({"count": marked.size()})


func _mark_rarity(rarity: int) -> void:
	for item: ItemData in _get_pool():
		if item.rarity == rarity and item not in marked:
			marked.append(item)
	_refresh()


func _trade() -> void:
	var error: Error = OK
	if _is_selling:
		error = await App.items.sell(character, marked.duplicate())
	else:
		error = await App.items.buy(character, chosen)
	if error == OK:
		Audio.play(&"buy")
