extends Node
## Autoload. Música com transição suave, som ambiente, efeitos e volumes salvos.

const BANK: SoundBank = preload("res://data/audio/sound_bank.tres")
const SETTINGS_PATH: String = "user://settings.json"
const VOICES: int = 20
## Vozes com lugar no mundo: soam mais à esquerda, à direita, perto ou longe.
const WORLD_VOICES: int = 14
const HEARING_DISTANCE: float = 1300.0
const SILENCE_DB: float = -60.0
const FADE_TIME: float = 1.2
const MUSIC_BUS: StringName = &"Music"
const AMBIENCE_BUS: StringName = &"Ambience"
const SFX_BUS: StringName = &"SFX"

var music_volume: float = 0.7:
	set(value):
		music_volume = clampf(value, 0.0, 1.0)
		_apply_volume(MUSIC_BUS, music_volume)
		_apply_volume(AMBIENCE_BUS, music_volume)
var sfx_volume: float = 0.8:
	set(value):
		sfx_volume = clampf(value, 0.0, 1.0)
		_apply_volume(SFX_BUS, sfx_volume)

var _cues: Dictionary[StringName, SoundCue] = {}
var _last_played: Dictionary[StringName, int] = {}
var _voices: Array[AudioStreamPlayer] = []
var _next_voice: int = 0
var _world_voices: Array[AudioStreamPlayer2D] = []
var _next_world_voice: int = 0
var _music: LoopChannel
var _ambience: LoopChannel


## Dois tocadores que se alternam, para uma faixa sumir enquanto a outra entra.
class LoopChannel:
	var path: String = ""
	var _players: Array[AudioStreamPlayer] = []
	var _active: int = 0
	var _owner: Node
	var _tween: Tween

	func _init(owner: Node, bus: StringName) -> void:
		_owner = owner
		for _index: int in 2:
			var player: AudioStreamPlayer = AudioStreamPlayer.new()
			player.bus = bus
			player.volume_db = SILENCE_DB
			owner.add_child(player)
			_players.append(player)

	func play(new_path: String, fade: float) -> void:
		if new_path == path:
			return
		path = new_path
		var outgoing: AudioStreamPlayer = _players[_active]
		_active = 1 - _active
		var incoming: AudioStreamPlayer = _players[_active]
		if _tween != null:
			_tween.kill()
		_tween = _owner.create_tween().set_parallel()
		_tween.tween_property(outgoing, ^"volume_db", SILENCE_DB, fade).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		_tween.chain().tween_callback(outgoing.stop)
		if path.is_empty():
			return
		var stream: AudioStreamOggVorbis = load(path) as AudioStreamOggVorbis
		stream.loop = true
		incoming.stream = stream
		incoming.volume_db = SILENCE_DB
		incoming.play()
		var fade_in: Tween = _owner.create_tween()
		fade_in.tween_property(incoming, ^"volume_db", 0.0, fade).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)

	func is_playing() -> bool:
		return _players[_active].playing


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for cue: SoundCue in BANK.cues:
		_cues[cue.id] = cue
	for _index: int in VOICES:
		var voice: AudioStreamPlayer = AudioStreamPlayer.new()
		voice.bus = SFX_BUS
		add_child(voice)
		_voices.append(voice)
	for _index: int in WORLD_VOICES:
		var voice: AudioStreamPlayer2D = AudioStreamPlayer2D.new()
		voice.bus = SFX_BUS
		voice.max_distance = HEARING_DISTANCE
		voice.attenuation = 1.4
		add_child(voice)
		_world_voices.append(voice)
	_music = LoopChannel.new(self, MUSIC_BUS)
	_ambience = LoopChannel.new(self, AMBIENCE_BUS)
	_load_settings()
	get_tree().node_added.connect(_on_node_added)


func _notification(what: int) -> void:
	# No celular e no navegador, o jogo em segundo plano deve ficar em silêncio.
	if not (OS.has_feature("mobile") or OS.has_feature("web")):
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		AudioServer.set_bus_mute(0, true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_RESUMED:
		AudioServer.set_bus_mute(0, false)


func play_music(path: String, fade: float = FADE_TIME) -> void:
	_music.play(path, fade)


func play_ambience(path: String, fade: float = FADE_TIME) -> void:
	_ambience.play(path, fade)


func get_music_path() -> String:
	return _music.path


## Toca um efeito. Devolve falso se foi ignorado pelo intervalo mínimo.
func play(id: StringName) -> bool:
	var cue: SoundCue = _take_cue(id)
	if cue == null:
		return false
	var voice: AudioStreamPlayer = _get_voice()
	voice.stream = cue.streams.pick_random()
	voice.volume_db = cue.volume_db
	voice.pitch_scale = 1.0 + randf_range(-cue.pitch_variation, cue.pitch_variation)
	voice.play()
	return true


## Toca em um ponto do mundo. pitch abaixo de 1 soa maior e mais grave.
func play_at(id: StringName, place: Vector2, pitch: float = 1.0) -> bool:
	var cue: SoundCue = _take_cue(id)
	if cue == null:
		return false
	var voice: AudioStreamPlayer2D = _world_voices[_next_world_voice]
	_next_world_voice = (_next_world_voice + 1) % WORLD_VOICES
	voice.global_position = place
	voice.stream = cue.streams.pick_random()
	voice.volume_db = cue.volume_db
	voice.pitch_scale = pitch * (1.0 + randf_range(-cue.pitch_variation, cue.pitch_variation))
	voice.play()
	return true


## O efeito, se existe e já passou o intervalo mínimo desde a última vez.
func _take_cue(id: StringName) -> SoundCue:
	var cue: SoundCue = _cues.get(id) as SoundCue
	if cue == null:
		push_error("Efeito sonoro desconhecido: %s" % id)
		return null
	var now: int = Time.get_ticks_msec()
	if _last_played.has(id) and now - _last_played[id] < int(cue.min_interval * 1000.0):
		return null
	_last_played[id] = now
	return cue


func has_cue(id: StringName) -> bool:
	return _cues.has(id)


func save_settings() -> void:
	JsonStore.write(SETTINGS_PATH, {"music_volume": music_volume, "sfx_volume": sfx_volume})


func _load_settings() -> void:
	var data: Variant = JsonStore.read(SETTINGS_PATH)
	var settings: Dictionary = data if data is Dictionary else {}
	music_volume = float(settings.get("music_volume", music_volume))
	sfx_volume = float(settings.get("sfx_volume", sfx_volume))


## Uma voz livre ou, se todas estiverem em uso, a mais antiga.
func _get_voice() -> AudioStreamPlayer:
	for offset: int in VOICES:
		var index: int = (_next_voice + offset) % VOICES
		if not _voices[index].playing:
			_next_voice = (index + 1) % VOICES
			return _voices[index]
	var oldest: AudioStreamPlayer = _voices[_next_voice]
	_next_voice = (_next_voice + 1) % VOICES
	return oldest


func _apply_volume(bus: StringName, volume: float) -> void:
	var index: int = AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(index, volume <= 0.0)
	# Quadrático: o controle deslizante soa mais uniforme ao ouvido.
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(0.0001, volume * volume)))


## Todo botão do jogo tem som, sem precisar ligar um a um.
func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		var button: BaseButton = node as BaseButton
		button.pressed.connect(_on_button_pressed.bind(button))


func _on_button_pressed(button: BaseButton) -> void:
	play(&"ui_confirm" if button.theme_type_variation == &"PrimaryButton" else &"ui_select")
