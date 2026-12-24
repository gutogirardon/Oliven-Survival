class_name CharacterBuild
extends RefCounted
## Tudo o que define a força do personagem ao entrar na masmorra: nível,
## equipamentos e cartas do deck. Usado pela partida e pela ficha na vila.

var level: int = 1
var experience: int = 0
var items: Array[ItemData] = []
## Cartas equipadas e o nível de cada uma.
var cards: Dictionary[CardDefinition, int] = {}


## Aplica tudo aos atributos e ataques. Aplicar de novo não acumula.
func apply(stats: StatBlock, loadout: AttackLoadout, catalog: ItemCatalog, rules: GameRules) -> void:
	apply_level(stats, rules)
	for item: ItemData in items:
		stats.set_source(StringName("item_%s" % item.uid), catalog.get_modifiers(item))
	var powers: Dictionary[StringName, ItemPower] = catalog.get_powers(items)
	for source: StringName in powers:
		var output: CardOutput = CardOutput.new()
		for effect: StatEffect in powers[source].effects:
			effect.apply(1, output)
		stats.set_source(source, output.stats)
		if powers[source].attack != null:
			loadout.add(powers[source].attack)
	for card: CardDefinition in cards:
		var output: CardOutput = card.get_output(cards[card])
		stats.set_source(card.id, output.stats)
		loadout.set_source(card.id, output.attack_modifiers)
		for attack: WeaponDefinition in output.attacks:
			loadout.add(attack)


func apply_level(stats: StatBlock, rules: GameRules) -> void:
	var gained: int = level - 1
	stats.set_source(&"level", [
		StatModifier.new(StatBlock.Stat.MAX_HEALTH, StatModifier.Operation.FLAT, rules.health_per_level * gained),
		StatModifier.new(StatBlock.Stat.PHYSICAL_DAMAGE, StatModifier.Operation.PERCENT, rules.damage_per_level * gained),
		StatModifier.new(StatBlock.Stat.MAGIC_DAMAGE, StatModifier.Operation.PERCENT, rules.damage_per_level * gained),
	] as Array[StatModifier])


func has_special(special: ItemPower.Special, catalog: ItemCatalog) -> bool:
	for power: ItemPower in catalog.get_powers(items).values():
		if power.special == special:
			return true
	return false
