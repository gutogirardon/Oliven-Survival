class_name ItemData
extends RefCounted
## Um item do jogador. Guarda ids e qualidades de sorteio, nunca valores prontos:
## mudanças de balanceamento valem também para itens já encontrados.

class Affix:
	var id: StringName
	var roll: float

	func _init(p_id: StringName, p_roll: float) -> void:
		id = p_id
		roll = p_roll

var uid: String = ""
var base_id: StringName = &""
var rarity: int = 0
var level: int = 1
var upgrade: int = 0
var enchant_id: StringName = &""
var affixes: Array[Affix] = []
var is_locked: bool = false


static func from_dictionary(data: Dictionary) -> ItemData:
	var item: ItemData = ItemData.new()
	item.uid = str(data.get("uid", ""))
	item.base_id = StringName(str(data.get("base", "")))
	item.rarity = clampi(int(data.get("rarity", 0)), 0, ItemRarityTable.COUNT - 1)
	item.level = maxi(1, int(data.get("level", 1)))
	item.upgrade = maxi(0, int(data.get("upgrade", 0)))
	item.enchant_id = StringName(str(data.get("enchant", "")))
	item.is_locked = bool(data.get("locked", false))
	var list: Variant = data.get("affixes", [])
	if list is Array:
		for entry: Variant in list as Array:
			if entry is Array and (entry as Array).size() == 2:
				item.affixes.append(Affix.new(StringName(str(entry[0])), clampf(float(entry[1]), 0.0, 1.0)))
	return null if item.uid.is_empty() or item.base_id.is_empty() else item


func to_dictionary() -> Dictionary:
	var list: Array[Array] = []
	for affix: Affix in affixes:
		list.append([String(affix.id), snappedf(affix.roll, 0.001)])
	return {
		"uid": uid, "base": String(base_id), "rarity": rarity, "level": level,
		"upgrade": upgrade, "enchant": String(enchant_id), "affixes": list, "locked": is_locked,
	}
