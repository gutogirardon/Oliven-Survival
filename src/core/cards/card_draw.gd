class_name CardDraw
## Sorteio das opções de um nível: sem repetição, com peso por raridade.


static func draw(
	eligible: Array[CardDefinition], count: int, rarities: RarityTable, rng: RandomNumberGenerator
) -> Array[CardDefinition]:
	var pool: Array[CardDefinition] = eligible.duplicate()
	var result: Array[CardDefinition] = []
	while result.size() < count and not pool.is_empty():
		var weights: PackedFloat32Array = PackedFloat32Array()
		for card: CardDefinition in pool:
			weights.append(rarities.get_appear_weight(card.rarity))
		var index: int = rng.rand_weighted(weights)
		result.append(pool[index])
		pool.remove_at(index)
	return result
