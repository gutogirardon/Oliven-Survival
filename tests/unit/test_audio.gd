extends GutTest

const USED_BY_CODE: Array[StringName] = [
	&"hit_physical", &"hit_magic", &"hit_critical", &"elite_roar", &"rift_open", &"stairs", &"coins",
	&"quest_accept", &"quest_done", &"enemy_shot", &"player_hurt",
	&"low_health", &"spawn_warning", &"wave_start", &"wave_final", &"wave_clear", &"victory", &"defeat",
	&"ui_move", &"ui_select", &"ui_confirm", &"ui_back", &"ui_error",
]

var _music_volume: float
var _sfx_volume: float


func before_all() -> void:
	_music_volume = Audio.music_volume
	_sfx_volume = Audio.sfx_volume


func after_each() -> void:
	Audio.music_volume = _music_volume
	Audio.sfx_volume = _sfx_volume


func test_every_cue_used_exists_and_has_streams() -> void:
	for id: StringName in USED_BY_CODE:
		assert_true(Audio.has_cue(id), id)
	for definition: ClassDefinition in ContentDB.get_all_classes():
		assert_true(Audio.has_cue(definition.starting_weapon.attack_sound), definition.id)
	for cue: SoundCue in Audio.BANK.cues:
		assert_gt(cue.streams.size(), 0, cue.id)
		for stream: AudioStream in cue.streams:
			assert_gt(stream.get_length(), 0.05, cue.id)


func test_every_monster_and_place_has_its_sounds() -> void:
	for enemy: EnemyDefinition in ContentDB.get_bestiary():
		for prefix: String in ["voice_", "hit_", "death_"]:
			assert_true(Audio.has_cue(StringName(prefix + enemy.get_sound_family())), enemy.id)
	var places: Array[ArenaDefinition] = ContentDB.get_all_arenas()
	places.append_array(ContentDB.get_all_hunts())
	for place: ArenaDefinition in places:
		assert_true(Audio.has_cue(place.step_sound), place.id)
		assert_gt(place.ambient_sounds.size(), 1, place.id)
		for id: StringName in place.ambient_sounds:
			assert_true(Audio.has_cue(id), id)


func test_long_hunts_rest_the_music() -> void:
	var hero: Node2D = add_child_autofree(Node2D.new())
	var sounds: WorldSounds = add_child_autofree(WorldSounds.new())
	var area: HuntAreaDefinition = ContentDB.get_hunt(&"meadow")
	sounds.setup(hero, area)
	Audio.play_music(area.music, 0.0)
	sounds._breathe(WorldSounds.MUSIC_TIME + 1.0)
	assert_eq(Audio.get_music_path(), "")
	sounds._breathe(WorldSounds.REST_TIME)
	assert_eq(Audio.get_music_path(), area.music)


func test_repeated_sound_is_limited() -> void:
	Audio.play(&"wave_start")
	assert_false(Audio.play(&"wave_start"), "imediatamente depois, é ignorado")
	assert_true(Audio.play(&"wave_clear"), "outro som não é afetado")


func test_volume_controls_the_buses() -> void:
	Audio.music_volume = 0.0
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")))
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Ambience")))
	assert_false(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SFX")))
	Audio.music_volume = 1.0
	assert_false(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")))
	assert_almost_eq(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Music")), 0.0, 0.01)
	Audio.sfx_volume = 5.0
	assert_eq(Audio.sfx_volume, 1.0)


func test_music_changes_with_the_arena() -> void:
	var path: String = ContentDB.get_arena(&"grove").music
	Audio.play_music(path, 0.0)
	assert_eq(Audio.get_music_path(), path)
	assert_true((load(path) as AudioStreamOggVorbis).loop)
	Audio.play_music("", 0.0)
	assert_eq(Audio.get_music_path(), "")
