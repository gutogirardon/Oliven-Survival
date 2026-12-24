class_name ItemText
## Textos de itens, iguais em todas as telas.

const MATERIAL_KEYS: Dictionary[StringName, StringName] = {
	&"coins": &"MATERIAL_COINS", &"scrap": &"MATERIAL_SCRAP", &"essence": &"MATERIAL_ESSENCE", &"core": &"MATERIAL_CORE",
}
const MATERIAL_ICONS: Dictionary[StringName, Texture2D] = {
	&"coins": preload("res://assets/village/olive.png"),
	&"scrap": preload("res://assets/items/mat_scrap.png"),
	&"essence": preload("res://assets/items/mat_essence.png"),
	&"core": preload("res://assets/items/mat_core.png"),
}


static func get_title(item: ItemData) -> String:
	var base: ItemDefinition = ContentDB.items.get_base(item)
	var text: String = TranslationServer.translate(base.name_key)
	return text if item.upgrade == 0 else "%s +%d" % [text, item.upgrade]


static func get_color(item: ItemData) -> Color:
	return ContentDB.items.rarities.get_color(item.rarity)


## "Rara, espada, nível 10"
static func get_kind(item: ItemData) -> String:
	var base: ItemDefinition = ContentDB.items.get_base(item)
	return TranslationServer.translate(&"ITEM_KIND").format({
		"rarity": TranslationServer.translate(ItemRarityTable.NAME_KEYS[item.rarity]),
		"slot": TranslationServer.translate(ItemDefinition.SLOT_KEYS[base.slot]),
		"level": item.level,
	})


static func get_main_line(item: ItemData) -> String:
	var base: ItemDefinition = ContentDB.items.get_base(item)
	return "%s %s" % [
		CardEffect.format_number(roundf(ContentDB.items.get_main_value(item))),
		TranslationServer.translate(StatEffect.NAME_KEYS[base.stat]),
	]


static func get_affix_line(item: ItemData, affix: ItemData.Affix) -> String:
	var definition: AffixDefinition = ContentDB.items.affixes.get(affix.id) as AffixDefinition
	return "%s %s" % [
		StatEffect.format_value(definition.stat, definition.operation, ContentDB.items.get_affix_value(item, affix)),
		TranslationServer.translate(StatEffect.NAME_KEYS[definition.stat]),
	]


## Atributos finais do personagem com este conjunto de itens.
static func create_stats(character: CharacterData, items: Array[ItemData]) -> StatBlock:
	var stats: StatBlock = (load("res://data/config/player.tres") as PlayerDefinition).create_stats()
	var build: CharacterBuild = App.create_build(character)
	build.items = items
	build.apply(stats, AttackLoadout.new(stats, ContentDB.rules.max_cooldown_reduction), ContentDB.items, ContentDB.rules)
	return stats


## Itens equipados se este entrar no lugar do atual.
static func get_items_with(character: CharacterData, item: ItemData) -> Array[ItemData]:
	var worn: Array[ItemData] = character.equipment.duplicate()
	worn[ContentDB.items.get_base(item).slot] = item
	return worn.filter(func(entry: ItemData) -> bool: return entry != null)


static func get_mark_label(rarity: int) -> String:
	return TranslationServer.translate(&"FORGE_MARK").format({
		"rarity": TranslationServer.translate(ItemRarityTable.NAME_KEYS[rarity]),
	})
