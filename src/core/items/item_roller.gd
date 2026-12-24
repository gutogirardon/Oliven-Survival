class_name ItemRoller
## Sorteia itens. Toda a sorte do equipamento passa por aqui.

class Request:
	var level: int = 1
	var class_id: StringName = &""
	var arena_id: StringName = &""
	## Multiplica as chances de raro em diante.
	var luck: float = 1.0
	var minimum_rarity: int = 0
	var maximum_rarity: int = ItemRarityTable.Rarity.MYTHIC
	## -1: qualquer peça.
	var slot: int = -1
	## Fabricados não saem de conjunto.
	var allows_sets: bool = true


static func roll(catalog: ItemCatalog, request: Request, rng: RandomNumberGenerator) -> ItemData:
	var rarity: int = mini(catalog.rarities.roll(rng, request.luck, request.minimum_rarity), request.maximum_rarity)
	var base: ItemDefinition = _pick_base(catalog, request, rarity, rng)
	if base == null:
		return null
	return create(catalog, base, rarity, request.level, rng)


static func create(
	catalog: ItemCatalog, base: ItemDefinition, rarity: int, level: int, rng: RandomNumberGenerator
) -> ItemData:
	var item: ItemData = ItemData.new()
	item.uid = "%08x%08x" % [rng.randi(), rng.randi()]
	item.base_id = base.id
	item.rarity = rarity
	item.level = maxi(1, level)
	for _index: int in catalog.rarities.affix_counts[rarity]:
		var affix: ItemData.Affix = roll_affix(catalog, item, rng)
		if affix != null:
			item.affixes.append(affix)
	return item


## Um atributo que o item ainda não tem.
static func roll_affix(
	catalog: ItemCatalog, item: ItemData, rng: RandomNumberGenerator, excluded: StringName = &""
) -> ItemData.Affix:
	var used: Array[StringName] = [excluded]
	for affix: ItemData.Affix in item.affixes:
		used.append(affix.id)
	var slot: ItemDefinition.Slot = catalog.get_base(item).slot
	var options: Array[AffixDefinition] = []
	var weights: PackedFloat32Array = PackedFloat32Array()
	for definition: AffixDefinition in catalog.affixes.values():
		if definition.id not in used and definition.allows(slot):
			options.append(definition)
			weights.append(definition.weight)
	if options.is_empty():
		return null
	return ItemData.Affix.new(options[rng.rand_weighted(weights)].id, rng.randf())


static func _pick_base(
	catalog: ItemCatalog, request: Request, rarity: int, rng: RandomNumberGenerator
) -> ItemDefinition:
	# Primeiro a peça, depois o modelo: ter mais modelos não torna uma peça mais comum.
	var by_slot: Dictionary[int, Array] = {}
	for base: ItemDefinition in catalog.bases.values():
		if (
			(request.slot >= 0 and base.slot != request.slot)
			or base.min_level > request.level or base.min_rarity > rarity
			or (not base.class_id.is_empty() and base.class_id != request.class_id)
			or (not base.arena_id.is_empty() and base.arena_id != request.arena_id)
			or (not base.set_id.is_empty() and not request.allows_sets)
		):
			continue
		by_slot.get_or_add(base.slot, []).append(base)
	if by_slot.is_empty():
		return null
	var options: Array = by_slot[by_slot.keys()[rng.randi() % by_slot.size()]]
	var weights: PackedFloat32Array = PackedFloat32Array()
	for base: ItemDefinition in options:
		weights.append(base.weight)
	return options[rng.rand_weighted(weights)]
