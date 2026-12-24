class_name ItemCatalog
extends RefCounted
## Todas as definições de itens, por id. Montado pelo ContentDB.

var bases: Dictionary[StringName, ItemDefinition] = {}
var affixes: Dictionary[StringName, AffixDefinition] = {}
var sets: Dictionary[StringName, ItemSetDefinition] = {}
var enchants: Dictionary[StringName, EnchantDefinition] = {}
var rarities: ItemRarityTable
var forge: ForgeRules
var shop: ShopRules


func get_base(item: ItemData) -> ItemDefinition:
	return bases.get(item.base_id) as ItemDefinition


func get_main_value(item: ItemData) -> float:
	var base: ItemDefinition = get_base(item)
	return (
		(base.base_value + base.value_per_level * (item.level - 1))
		* rarities.quality[item.rarity] * (1.0 + forge.main_per_upgrade * item.upgrade)
	)


func get_affix_value(item: ItemData, affix: ItemData.Affix) -> float:
	var definition: AffixDefinition = affixes.get(affix.id) as AffixDefinition
	return definition.get_value(affix.roll, item.level) * (1.0 + forge.affix_per_upgrade * item.upgrade)


func get_modifiers(item: ItemData) -> Array[StatModifier]:
	var result: Array[StatModifier] = []
	var base: ItemDefinition = get_base(item)
	if base == null:
		return result
	result.append(StatModifier.new(base.stat, StatModifier.Operation.FLAT, get_main_value(item)))
	for affix: ItemData.Affix in item.affixes:
		var definition: AffixDefinition = affixes.get(affix.id) as AffixDefinition
		if definition != null:
			result.append(StatModifier.new(definition.stat, definition.operation, get_affix_value(item, affix)))
	return result


func get_set(item: ItemData) -> ItemSetDefinition:
	var base: ItemDefinition = get_base(item)
	return sets.get(base.set_id) as ItemSetDefinition if base != null else null


## Quantas peças de cada conjunto estão na lista.
func count_sets(items: Array[ItemData]) -> Dictionary[StringName, int]:
	var result: Dictionary[StringName, int] = {}
	for item: ItemData in items:
		var item_set: ItemSetDefinition = get_set(item)
		if item_set != null:
			result[item_set.id] = result.get(item_set.id, 0) + 1
	return result


## Efeitos ativos: encantamentos e bônus de conjunto alcançados.
func get_powers(items: Array[ItemData]) -> Dictionary[StringName, ItemPower]:
	var result: Dictionary[StringName, ItemPower] = {}
	for item: ItemData in items:
		var enchant: EnchantDefinition = enchants.get(item.enchant_id) as EnchantDefinition
		if enchant != null:
			# O mesmo encantamento em duas peças soma atributos, mas não duplica o especial.
			result[StringName("enchant_%s_%s" % [enchant.id, item.uid])] = enchant.power
	var counts: Dictionary[StringName, int] = count_sets(items)
	for set_id: StringName in counts:
		for bonus: ItemSetBonus in sets[set_id].bonuses:
			if counts[set_id] >= bonus.pieces:
				result[StringName("set_%s_%d" % [set_id, bonus.pieces])] = bonus.power
	return result


## Comparação simples entre itens: ordena o inventário e escolhe o que sobra.
func get_score(item: ItemData) -> float:
	var score: float = item.level * 10.0 + item.rarity * 25.0 + item.upgrade * 6.0
	for affix: ItemData.Affix in item.affixes:
		score += affix.roll * 8.0
	return score
