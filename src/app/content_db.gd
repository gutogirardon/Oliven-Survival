extends Node
## Autoload. Carrega e indexa as definições de conteúdo por id.

const CLASSES_DIR: String = "res://data/classes"
const WEAPONS_DIR: String = "res://data/weapons"
const ENEMIES_DIR: String = "res://data/enemies"
const ARENAS_DIR: String = "res://data/arenas"
const ACHIEVEMENTS_DIR: String = "res://data/achievements"
const BOSSES_DIR: String = "res://data/bosses"
const SKILLS_DIR: String = "res://data/skills"
const CARD_DIRS: Array[String] = [
	"res://data/cards/attribute", "res://data/cards/weapon", "res://data/cards/skill", "res://data/cards/modifier",
	"res://data/cards/monster",
]
const RARITIES_PATH: String = "res://data/config/rarity_table.tres"
const EXPERIENCE_PATH: String = "res://data/config/experience_curve.tres"
const DEV_OPTIONS_PATH: String = "res://data/config/dev_options.tres"
const RULES_PATH: String = "res://data/config/game_rules.tres"

var rules: GameRules
var dev_options: DevOptions
var loot_rules: LootRules
var rarities: RarityTable
var experience: ExperienceCurve
var _classes: Dictionary[StringName, ClassDefinition] = {}
var _weapons: Dictionary[StringName, WeaponDefinition] = {}
var _enemies: Dictionary[StringName, EnemyDefinition] = {}

var _cards: Dictionary[StringName, CardDefinition] = {}
var _arenas: Dictionary[StringName, ArenaDefinition] = {}
var _bosses: Dictionary[StringName, BossDefinition] = {}
## Carta exclusiva e o boss que a deixa cair.
var _card_sources: Dictionary[StringName, BossDefinition] = {}
var items: ItemCatalog
var bestiary: BestiaryRules
var _hunts: Array[HuntAreaDefinition] = []
var _rifts: Array[RiftDefinition] = []
var _quests: Array[QuestDefinition] = []
var _bestiary: Array[EnemyDefinition] = []
var _card_monsters: Dictionary[StringName, EnemyDefinition] = {}
var _objectives: Array[ObjectiveDefinition] = []
var _achievements: Array[AchievementDefinition] = []


func _ready() -> void:
	rules = load(RULES_PATH) as GameRules
	loot_rules = load("res://data/config/loot_rules.tres") as LootRules
	dev_options = load(DEV_OPTIONS_PATH) as DevOptions
	rarities = load(RARITIES_PATH) as RarityTable
	experience = load(EXPERIENCE_PATH) as ExperienceCurve
	for definition: ContentDefinition in load_definitions(CLASSES_DIR):
		_classes[definition.id] = definition as ClassDefinition
	for definition: ContentDefinition in load_definitions(WEAPONS_DIR):
		_weapons[definition.id] = definition as WeaponDefinition
	for definition: ContentDefinition in load_definitions(SKILLS_DIR):
		_weapons[definition.id] = definition as WeaponDefinition
	for directory: String in CARD_DIRS:
		for definition: ContentDefinition in load_definitions(directory):
			_cards[definition.id] = definition as CardDefinition
	for definition: ContentDefinition in load_definitions(ENEMIES_DIR):
		_enemies[definition.id] = definition as EnemyDefinition
	for definition: ContentDefinition in load_definitions(ARENAS_DIR):
		_arenas[definition.id] = definition as ArenaDefinition
	for definition: ContentDefinition in load_definitions(BOSSES_DIR) + load_definitions("res://data/world_bosses"):
		var boss: BossDefinition = definition as BossDefinition
		_bosses[boss.id] = boss
		for drop: CardDrop in boss.drops:
			_card_sources[drop.card.id] = boss
	items = ItemCatalog.new()
	items.rarities = load("res://data/config/item_rarities.tres") as ItemRarityTable
	items.forge = load("res://data/config/forge_rules.tres") as ForgeRules
	items.shop = load("res://data/config/shop_rules.tres") as ShopRules
	for definition: ContentDefinition in load_definitions("res://data/items/bases"):
		items.bases[definition.id] = definition as ItemDefinition
	for definition: ContentDefinition in load_definitions("res://data/items/affixes"):
		items.affixes[definition.id] = definition as AffixDefinition
	for definition: ContentDefinition in load_definitions("res://data/items/sets"):
		items.sets[definition.id] = definition as ItemSetDefinition
	for definition: ContentDefinition in load_definitions("res://data/items/enchants"):
		items.enchants[definition.id] = definition as EnchantDefinition
	for definition: ContentDefinition in load_definitions("res://data/objectives"):
		_objectives.append(definition as ObjectiveDefinition)
	bestiary = load("res://data/config/bestiary_rules.tres") as BestiaryRules
	for definition: ContentDefinition in load_definitions("res://data/hunts"):
		_hunts.append(definition as HuntAreaDefinition)
	_hunts.sort_custom(func(a: HuntAreaDefinition, b: HuntAreaDefinition) -> bool: return a.sort_order < b.sort_order)
	for definition: ContentDefinition in load_definitions("res://data/rifts"):
		_rifts.append(definition as RiftDefinition)
	for definition: ContentDefinition in load_definitions("res://data/quests"):
		_quests.append(definition as QuestDefinition)
	_quests.sort_custom(func(a: QuestDefinition, b: QuestDefinition) -> bool: return a.sort_order < b.sort_order)
	_build_bestiary()
	for definition: ContentDefinition in load_definitions(ACHIEVEMENTS_DIR):
		_achievements.append(definition as AchievementDefinition)
	_achievements.sort_custom(func(a: AchievementDefinition, b: AchievementDefinition) -> bool:
		return a.sort_order < b.sort_order
	)


## Monstros na ordem em que aparecem no mundo; bosses no fim.
func _build_bestiary() -> void:
	var bosses: Array[EnemyDefinition] = []
	for area: HuntAreaDefinition in _hunts:
		for monster: EnemyDefinition in area.monsters:
			if monster not in _bestiary:
				_bestiary.append(monster)
		if area.world_boss != null and area.world_boss not in bosses:
			bosses.append(area.world_boss)
	for enemy: EnemyDefinition in _enemies.values():
		if enemy not in _bestiary:
			_bestiary.append(enemy)
	_bestiary.append_array(bosses)
	for enemy: EnemyDefinition in _bestiary:
		if enemy.card != null:
			_card_monsters[enemy.card.id] = enemy


func get_bestiary() -> Array[EnemyDefinition]:
	return _bestiary


## O monstro cujo estudo dá esta carta, ou null.
func get_card_monster(card_id: StringName) -> EnemyDefinition:
	return _card_monsters.get(card_id) as EnemyDefinition


func get_all_hunts() -> Array[HuntAreaDefinition]:
	return _hunts


func get_hunt(id: StringName) -> HuntAreaDefinition:
	for area: HuntAreaDefinition in _hunts:
		if area.id == id:
			return area
	return null


func get_all_rifts() -> Array[RiftDefinition]:
	return _rifts


func get_rift(id: StringName) -> RiftDefinition:
	for rift: RiftDefinition in _rifts:
		if rift.id == id:
			return rift
	return null


func get_all_quests() -> Array[QuestDefinition]:
	return _quests


func get_quest(id: StringName) -> QuestDefinition:
	for quest: QuestDefinition in _quests:
		if quest.id == id:
			return quest
	return null


## Onde este monstro vive.
func get_habitats(enemy: EnemyDefinition) -> Array[HuntAreaDefinition]:
	return _hunts.filter(func(area: HuntAreaDefinition) -> bool: return enemy in area.monsters or area.world_boss == enemy)


func get_class_definition(id: StringName) -> ClassDefinition:
	return _classes.get(id) as ClassDefinition


func get_card(id: StringName) -> CardDefinition:
	return _cards.get(id) as CardDefinition


func get_all_cards() -> Array[CardDefinition]:
	return _cards.values()


func get_all_enemies() -> Array[EnemyDefinition]:
	return _enemies.values()


## O boss que deixa cair esta carta, ou null.
func get_card_source(card_id: StringName) -> BossDefinition:
	return _card_sources.get(card_id) as BossDefinition


func get_boss_arena(boss: BossDefinition) -> ArenaDefinition:
	for arena: ArenaDefinition in get_all_arenas():
		if arena.wave_rules.boss == boss:
			return arena
	for area: HuntAreaDefinition in _hunts:
		if area.world_boss == boss:
			return area
	return null


## Na ordem das masmorras.
func get_all_bosses() -> Array[BossDefinition]:
	var result: Array[BossDefinition] = []
	for arena: ArenaDefinition in get_all_arenas():
		if arena.wave_rules.boss != null:
			result.append(arena.wave_rules.boss)
	return result


func get_all_objectives() -> Array[ObjectiveDefinition]:
	return _objectives


func get_enchants() -> Array[EnchantDefinition]:
	var result: Array[EnchantDefinition] = items.enchants.values()
	result.sort_custom(func(a: EnchantDefinition, b: EnchantDefinition) -> bool: return a.sort_order < b.sort_order)
	return result


func get_all_achievements() -> Array[AchievementDefinition]:
	return _achievements


## Armas e habilidades.
func get_weapon(id: StringName) -> WeaponDefinition:
	return _weapons.get(id) as WeaponDefinition


func get_enemy(id: StringName) -> EnemyDefinition:
	return _enemies.get(id) as EnemyDefinition


func get_arena(id: StringName) -> ArenaDefinition:
	return _arenas.get(id) as ArenaDefinition


func get_all_arenas() -> Array[ArenaDefinition]:
	var result: Array[ArenaDefinition] = _arenas.values()
	result.sort_custom(
		func(a: ArenaDefinition, b: ArenaDefinition) -> bool: return a.sort_order < b.sort_order
	)
	return result


func get_all_classes() -> Array[ClassDefinition]:
	var result: Array[ClassDefinition] = _classes.values()
	result.sort_custom(
		func(a: ClassDefinition, b: ClassDefinition) -> bool: return a.sort_order < b.sort_order
	)
	return result


## Lê todas as definições de uma pasta. ResourceLoader.list_directory funciona
## também no jogo exportado, onde os arquivos são remapeados.
static func load_definitions(dir_path: String) -> Array[ContentDefinition]:
	var result: Array[ContentDefinition] = []
	var seen: Dictionary[StringName, bool] = {}
	for file_name: String in ResourceLoader.list_directory(dir_path):
		if not file_name.ends_with(".tres"):
			continue
		var path: String = dir_path.path_join(file_name)
		var definition: ContentDefinition = load(path) as ContentDefinition
		if definition == null or definition.id.is_empty():
			push_error("Definição inválida ou sem id: %s" % path)
		elif seen.has(definition.id):
			push_error("Id duplicado '%s' em %s" % [definition.id, path])
		else:
			seen[definition.id] = true
			result.append(definition)
	return result
