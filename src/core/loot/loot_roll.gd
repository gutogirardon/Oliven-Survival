class_name LootRoll
## Sorteio das cartas de um boss. Cada carta tem a própria chance; pode cair
## nenhuma, uma ou todas.


static func roll(drops: Array[CardDrop], rng: RandomNumberGenerator) -> Array[StringName]:
	var result: Array[StringName] = []
	for drop: CardDrop in drops:
		if rng.randf() < drop.chance:
			result.append(drop.card.id)
	return result
