extends GutTest
## Áreas de caça, fendas, quests e bestiário completos e coerentes.


func test_areas_cover_every_level_in_order() -> void:
	var areas: Array[HuntAreaDefinition] = ContentDB.get_all_hunts()
	assert_eq(areas.size(), 12)
	for index: int in areas.size():
		var area: HuntAreaDefinition = areas[index]
		assert_eq(area.monsters.size(), area.monster_weights.size(), area.id)
		assert_gt(area.floor_levels.size(), 2, area.id)
		assert_true(ResourceLoader.exists(area.music) and ResourceLoader.exists(area.ambience), area.id)
		for key: StringName in [area.name_key, area.description_key, area.specialty_key]:
			assert_ne(tr(key), String(key))
		for floor_index: int in range(1, area.floor_levels.size()):
			assert_gt(area.floor_levels[floor_index], area.floor_levels[floor_index - 1])
		if index > 0:
			assert_true(area.floor_levels[0] <= areas[index - 1].floor_levels[-1] + 2, "sem buraco de nível antes de %s" % area.id)
		if not area.required_quest.is_empty():
			assert_not_null(ContentDB.get_quest(area.required_quest))


func test_world_bosses_are_complete() -> void:
	var seen: int = 0
	for area: HuntAreaDefinition in ContentDB.get_all_hunts():
		if area.world_boss == null:
			continue
		seen += 1
		assert_true(ResourceLoader.exists(area.world_boss.sheet) and ResourceLoader.exists(area.world_boss.rage_sheet))
		assert_not_null(area.world_boss.portrait)
		assert_gt(area.world_boss.phases.size(), 1)
		assert_not_null(area.boss_item if area.world_boss.drops.is_empty() else area.world_boss.drops[0].card)
	assert_eq(seen, 10)


func test_bestiary_covers_every_monster_and_nine_lords() -> void:
	var bestiary: Array[EnemyDefinition] = ContentDB.get_bestiary()
	assert_eq(bestiary.size(), ContentDB.get_all_enemies().size() + 9)
	for monster: EnemyDefinition in bestiary:
		assert_ne(tr(monster.name_key), String(monster.name_key), monster.id)
		assert_ne(tr(monster.category_key), String(monster.category_key), monster.id)
		if monster is not BossDefinition:
			assert_eq(monster.card.id, StringName("monster_%s" % monster.id))
			for level: int in range(1, 6):
				assert_eq(monster.card.describe_level(level).size(), 2)
	assert_eq(ContentDB.bestiary.kills, PackedInt32Array([50, 250, 500, 1000, 5000]))


func test_quests_can_all_be_reached_and_finished() -> void:
	var quests: Array[QuestDefinition] = ContentDB.get_all_quests()
	assert_gt(quests.size(), 25)
	for quest: QuestDefinition in quests:
		for key: StringName in [quest.name_key, quest.description_key]:
			assert_ne(tr(key), String(key), quest.id)
		assert_true(quest.giver == &"village" or ContentDB.get_hunt(quest.giver) != null, quest.id)
		if not quest.required_quest.is_empty():
			assert_not_null(ContentDB.get_quest(quest.required_quest), quest.id)
		var area: HuntAreaDefinition = ContentDB.get_hunt(quest.area_id)
		if area != null:
			assert_true(quest.floor_number <= area.floor_levels.size(), quest.id)
		match quest.kind:
			QuestDefinition.Kind.KILL, QuestDefinition.Kind.COLLECT:
				assert_has(ContentDB.get_hunt(quest.giver if area == null else quest.area_id).monsters, ContentDB.get_enemy(quest.target_id), quest.id)
			QuestDefinition.Kind.BOSS:
				assert_eq(area.world_boss.id, quest.target_id, quest.id)
		if quest.kind == QuestDefinition.Kind.COLLECT:
			assert_not_null(quest.collect_icon, quest.id)
		# A área em que a quest acontece não pode depender dela mesma.
		if area != null and not area.required_quest.is_empty() and quest.is_story:
			assert_ne(area.required_quest, quest.id)


func test_six_rifts_with_their_own_rule() -> void:
	assert_eq(ContentDB.get_all_rifts().size(), 6)
	for rift: RiftDefinition in ContentDB.get_all_rifts():
		assert_ne(tr(rift.name_key), String(rift.name_key))
		assert_between(rift.duration, 180.0, 300.0, "de três a cinco minutos")


func test_monsters_follow_the_strength_of_the_character() -> void:
	var rules: GameRules = ContentDB.rules
	assert_eq(DungeonScaling.get_health(1, rules), 1.0)
	assert_between(DungeonScaling.get_health(10, rules), 2.0, 3.5)
	assert_between(DungeonScaling.get_health(80, rules), 200.0, 320.0)
	assert_eq(DungeonScaling.get_hunt_challenge(1, rules), rules.hunt_health * Vector2(1, 0) + Vector2(0, rules.hunt_damage.x))
	assert_almost_eq(DungeonScaling.get_hunt_challenge(60, rules).y, rules.hunt_damage.y, 0.001)
