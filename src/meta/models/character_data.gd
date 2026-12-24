class_name CharacterData
extends RefCounted
## Dados permanentes de um personagem. Só ProgressService altera o progresso.

const METRIC_CARDS_OWNED: StringName = &"cards_owned"
## Muda quando um save antigo precisa ser convertido.
const FORMAT: int = 2
const TUTORIAL_DONE: int = -1

var id: String
var slot: int
var name: String
var class_id: StringName
var created_at: int
## Olivas douradas, a moeda da vila.
var coins: int = 0
## Cartas do personagem e o nível de cada uma.
var collection: Dictionary[StringName, int] = {}
## Cópias repetidas, gastas para subir o nível da carta.
var card_copies: Dictionary[StringName, int] = {}
var level: int = 1
var experience: int = 0
var inventory: Array[ItemData] = []
var inventory_size: int = 30
## Item em cada ItemDefinition.Slot; null se vazio.
var equipment: Array[ItemData] = []
## scrap, essence e core.
var materials: Dictionary[StringName, int] = {}
## Peças à venda no mercador e em que partida (stats.runs) o estoque chegou.
var shop_stock: Array[ItemData] = []
var shop_run: int = -1
## Quests aceitas e quanto já andaram.
var quests: Dictionary[StringName, int] = {}
var quests_done: Dictionary[StringName, int] = {}
## Monstro cujo título o personagem usa. Vazio: nenhum.
var title: StringName = &""
## Passo do tutorial em que parou; TUTORIAL_DONE se terminou ou pulou.
var tutorial_step: int = TUTORIAL_DONE
var format: int = FORMAT
var decks: Array[DeckData] = []
var active_deck: int = 0
## Totais e recordes: kills, runs, best_wave, wins_ruins...
var stats: Dictionary[StringName, int] = {}
## Conquista e momento em que foi obtida.
var achievements: Dictionary[StringName, int] = {}
## Última partida contabilizada: repetir a gravação não paga em dobro.
var last_run_id: String = ""


static func create(p_slot: int, p_name: String, p_class_id: StringName) -> CharacterData:
	var character: CharacterData = CharacterData.new()
	character.id = _generate_id()
	character.slot = p_slot
	character.name = p_name
	character.class_id = p_class_id
	character.created_at = int(Time.get_unix_time_from_system())
	character.equipment.resize(ItemDefinition.SLOT_COUNT)
	return character


## null se faltar algo essencial.
static func from_dictionary(data: Dictionary) -> CharacterData:
	var character: CharacterData = CharacterData.new()
	character.restore(data)
	if character.id.is_empty() or character.name.is_empty() or character.slot < 0:
		return null
	return character


## Campos ausentes, de versões anteriores, ficam no valor padrão.
func restore(data: Dictionary) -> void:
	id = str(data.get("id", ""))
	slot = int(data.get("slot", -1))
	name = str(data.get("name", ""))
	class_id = StringName(str(data.get("class_id", "")))
	created_at = int(data.get("created_at", 0))
	coins = maxi(0, int(data.get("coins", 0)))
	last_run_id = str(data.get("last_run_id", ""))
	format = int(data.get("format", 1))
	collection = _get_counters(data, "collection")
	# Até a versão 1 a coleção era uma lista, sem níveis.
	for card_id: Variant in _get_array(data, "collection"):
		collection[StringName(str(card_id))] = 1
	card_copies = _get_counters(data, "card_copies")
	level = maxi(1, int(data.get("level", 1)))
	experience = maxi(0, int(data.get("experience", 0)))
	inventory_size = maxi(1, int(data.get("inventory_size", 30)))
	materials = _get_counters(data, "materials")
	inventory = _get_items(data, "inventory")
	shop_stock = _get_items(data, "shop_stock")
	shop_run = int(data.get("shop_run", -1))
	equipment = []
	equipment.resize(ItemDefinition.SLOT_COUNT)
	var worn: Array = _get_array(data, "equipment")
	for slot_index: int in mini(worn.size(), ItemDefinition.SLOT_COUNT):
		if worn[slot_index] is Dictionary:
			equipment[slot_index] = ItemData.from_dictionary(worn[slot_index])
	decks = []
	for deck: Variant in _get_array(data, "decks"):
		if deck is Dictionary:
			decks.append(DeckData.from_dictionary(deck))
	active_deck = clampi(int(data.get("active_deck", 0)), 0, maxi(0, decks.size() - 1))
	stats = _get_counters(data, "stats")
	quests = _get_counters(data, "quests")
	quests_done = _get_counters(data, "quests_done")
	title = StringName(str(data.get("title", "")))
	tutorial_step = int(data.get("tutorial_step", TUTORIAL_DONE))
	achievements = _get_counters(data, "achievements")


func to_dictionary() -> Dictionary:
	var deck_list: Array[Dictionary] = []
	for deck: DeckData in decks:
		deck_list.append(deck.to_dictionary())
	var worn: Array[Variant] = []
	for item: ItemData in equipment:
		worn.append(null if item == null else item.to_dictionary())
	return {
		"id": id,
		"slot": slot,
		"name": name,
		"class_id": String(class_id),
		"created_at": created_at,
		"coins": coins,
		"format": format,
		"level": level,
		"experience": experience,
		"collection": collection,
		"card_copies": card_copies,
		"inventory": _pack_items(inventory),
		"shop_stock": _pack_items(shop_stock),
		"shop_run": shop_run,
		"inventory_size": inventory_size,
		"equipment": worn,
		"materials": materials,
		"decks": deck_list,
		"active_deck": active_deck,
		"stats": stats,
		"quests": quests,
		"quests_done": quests_done,
		"title": String(title),
		"tutorial_step": tutorial_step,
		"achievements": achievements,
		"last_run_id": last_run_id,
	}


func get_active_deck() -> DeckData:
	return decks[active_deck] if active_deck < decks.size() else null


func get_worn_items() -> Array[ItemData]:
	return equipment.filter(func(item: ItemData) -> bool: return item != null)


func get_metric(metric: StringName) -> int:
	if metric == &"level":
		return level
	if metric == METRIC_CARDS_OWNED:
		return collection.size()
	return stats.get(metric, 0)


func add_stat(stat: StringName, amount: int) -> void:
	stats[stat] = get_metric(stat) + amount


func raise_stat(stat: StringName, value: int) -> void:
	stats[stat] = maxi(get_metric(stat), value)


static func _get_array(data: Dictionary, key: String) -> Array:
	var value: Variant = data.get(key)
	return value if value is Array else []


static func _get_items(data: Dictionary, key: String) -> Array[ItemData]:
	var items: Array[ItemData] = []
	for entry: Variant in _get_array(data, key):
		var item: ItemData = ItemData.from_dictionary(entry) if entry is Dictionary else null
		if item != null:
			items.append(item)
	return items


static func _pack_items(items: Array[ItemData]) -> Array[Dictionary]:
	var packed: Array[Dictionary] = []
	for item: ItemData in items:
		packed.append(item.to_dictionary())
	return packed


static func _get_counters(data: Dictionary, key: String) -> Dictionary[StringName, int]:
	var result: Dictionary[StringName, int] = {}
	var value: Variant = data.get(key)
	if value is Dictionary:
		var source: Dictionary = value
		for counter: Variant in source:
			result[StringName(str(counter))] = int(source[counter])
	return result


## UUID versão 4.
static func _generate_id() -> String:
	var bytes: PackedByteArray = Crypto.new().generate_random_bytes(16)
	bytes[6] = (bytes[6] & 0x0f) | 0x40
	bytes[8] = (bytes[8] & 0x3f) | 0x80
	var hex: String = bytes.hex_encode()
	return "-".join([hex.substr(0, 8), hex.substr(8, 4), hex.substr(12, 4), hex.substr(16, 4), hex.substr(20)])
