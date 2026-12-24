class_name CharacterPanel
extends VillagePanel
## Personagem: oito espaços de equipamento, inventário e atributos.

const SLOT_SCENE: PackedScene = preload("res://src/ui/items/item_slot.tscn")
## Ordem dos espaços em volta do retrato: esquerda e direita.
const LEFT: Array[int] = [
	ItemDefinition.Slot.HELMET, ItemDefinition.Slot.ARMOR, ItemDefinition.Slot.GLOVES, ItemDefinition.Slot.BELT,
]
const RIGHT: Array[int] = [
	ItemDefinition.Slot.AMULET, ItemDefinition.Slot.WEAPON, ItemDefinition.Slot.RING, ItemDefinition.Slot.BOOTS,
]

var chosen: ItemData

var _worn: Dictionary[int, ItemSlot] = {}
var _bag: Array[ItemSlot] = []

@onready var _portrait: TextureRect = %Portrait
@onready var _level: Label = %LevelText
@onready var _bar: ProgressBar = %LevelBar
@onready var _wallet: CostRow = %Wallet
@onready var _grid: HFlowContainer = %Bag
@onready var _count: Label = %BagCount
@onready var _card: ItemCard = %ItemCard
@onready var _sheet: CharacterSheet = %Sheet
@onready var _equip: Button = %EquipItem
@onready var _lock: Button = %LockItem
@onready var _expand: Button = %ExpandBag


func _ready() -> void:
	super()
	for entry: Array in [[LEFT, %LeftSlots], [RIGHT, %RightSlots]]:
		for slot: int in entry[0]:
			var view: ItemSlot = _create_slot(entry[1] as Node)
			_worn[slot] = view
	_equip.pressed.connect(_on_equip)
	_lock.pressed.connect(func() -> void: await App.items.toggle_lock(character, chosen))
	(%SortBag as Button).pressed.connect(func() -> void: await App.items.sort_inventory(character))
	_expand.pressed.connect(_on_expand)


func choose(item: ItemData) -> void:
	chosen = item
	for view: ItemSlot in _worn.values() + _bag:
		view.set_chosen(item != null and view.item == item)
	_card.show_item(item, character)
	_equip.visible = item != null
	_lock.visible = item != null
	var current: StatBlock = ItemText.create_stats(character, character.get_worn_items())
	if item == null:
		_sheet.show_stats(current)
		return
	var is_worn: bool = App.items.is_worn(character, item)
	_equip.text = &"ITEM_UNEQUIP" if is_worn else &"ITEM_EQUIP"
	_equip.disabled = App.items.is_full(character) if is_worn else not App.items.can_wear(character, item)
	_lock.text = &"ITEM_UNLOCK" if item.is_locked else &"ITEM_LOCK"
	_sheet.show_stats(
		current, null if is_worn else ItemText.create_stats(character, ItemText.get_items_with(character, item))
	)


func _on_opened() -> void:
	chosen = null
	_on_changed()


func _on_changed() -> void:
	var definition: ClassDefinition = ContentDB.get_class_definition(character.class_id)
	var atlas: AtlasTexture = AtlasTexture.new()
	atlas.atlas = definition.portrait
	atlas.region = Rect2(Vector2.ZERO, Vector2(definition.portrait.get_width() / 4.0, definition.portrait.get_height()))
	_portrait.texture = atlas
	var required: int = ContentDB.experience.get_required(character.level)
	_level.text = tr(&"CHARACTER_LEVEL").format({
		"name": character.name, "class": tr(definition.name_key), "level": character.level,
		"current": character.experience, "required": required,
	})
	_bar.max_value = required
	_bar.value = character.experience
	_wallet.show_wallet(character)
	for slot: int in _worn:
		_worn[slot].show_item(character.equipment[slot], slot)
	while _bag.size() < character.inventory_size:
		_bag.append(_create_slot(_grid))
	for index: int in _bag.size():
		_bag[index].show_item(character.inventory[index] if index < character.inventory.size() else null)
	_count.text = "%d / %d" % [character.inventory.size(), character.inventory_size]
	_expand.visible = App.items.can_expand(character)
	_expand.text = tr(&"BAG_EXPAND").format({
		"count": ContentDB.items.forge.inventory_step, "coins": ContentDB.items.forge.expand_cost.coins,
	})
	_expand.disabled = not App.items.can_pay(character, ContentDB.items.forge.expand_cost)
	if chosen != null and chosen not in character.inventory and chosen not in character.equipment:
		chosen = null
	choose(chosen)


func _create_slot(parent: Node) -> ItemSlot:
	var view: ItemSlot = SLOT_SCENE.instantiate() as ItemSlot
	parent.add_child(view)
	view.pressed.connect(func() -> void:
		if view.item != null:
			choose(view.item)
	)
	return view


func _on_equip() -> void:
	var error: Error = OK
	if App.items.is_worn(character, chosen):
		error = await App.items.unequip(character, ContentDB.items.get_base(chosen).slot)
	else:
		error = await App.items.equip(character, chosen)
	if error == OK:
		Audio.play(&"equip")


func _on_expand() -> void:
	if await App.items.expand(character) == OK:
		Audio.play(&"buy")
