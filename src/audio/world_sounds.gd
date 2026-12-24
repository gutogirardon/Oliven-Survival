class_name WorldSounds
extends Node
## O som do lugar: passos no chão certo, barulhos soltos em volta e, em sessões
## longas, música que respira. Serve à vila, às masmorras e às áreas de caça.

const STRIDE: float = 66.0
const AMBIENT_WAIT: Vector2 = Vector2(4.0, 11.0)
const AMBIENT_DISTANCE: Vector2 = Vector2(320.0, 760.0)
## Segundos de música e de silêncio, só quando breathes.
const MUSIC_TIME: float = 118.0
const REST_TIME: float = 60.0
const MUSIC_FADE: float = 5.0

## Falso cala passos e barulhos: tela aberta, fim de partida.
var is_active: bool = true

var _hero: Node2D
var _step: StringName
var _ambient: Array[StringName] = []
var _music: String
var _breathes: bool = false
var _last_place: Vector2
var _walked: float = 0.0
var _ambient_wait: float = 3.0
var _music_clock: float = 0.0


func setup(hero: Node2D, place: ArenaDefinition) -> void:
	configure(hero, place.step_sound, place.ambient_sounds)
	_music = place.music
	_breathes = place.music_breathes


func configure(hero: Node2D, step: StringName, ambient: Array[StringName]) -> void:
	_hero = hero
	_step = step
	_ambient = ambient
	_last_place = hero.global_position


func _physics_process(delta: float) -> void:
	if _hero == null or not is_active:
		return
	var place: Vector2 = _hero.global_position
	var moved: float = place.distance_to(_last_place)
	_last_place = place
	# Um salto grande é mudança de lugar, não caminhada.
	if moved < 40.0:
		_walked = _walked + moved if moved > 0.2 else 0.0
	if _walked >= STRIDE:
		_walked -= STRIDE
		Audio.play(_step)
	_ambient_wait -= delta
	if _ambient_wait <= 0.0 and not _ambient.is_empty():
		_ambient_wait = randf_range(AMBIENT_WAIT.x, AMBIENT_WAIT.y)
		Audio.play_at(_ambient.pick_random(), place + Vector2.from_angle(randf() * TAU) * randf_range(AMBIENT_DISTANCE.x, AMBIENT_DISTANCE.y))
	if _breathes:
		_breathe(delta)


## Só mexe na música do lugar; a de um boss não é interrompida.
func _breathe(delta: float) -> void:
	var playing: String = Audio.get_music_path()
	if not playing.is_empty() and playing != _music:
		_music_clock = 0.0
		return
	_music_clock += delta
	if _music_clock >= MUSIC_TIME + REST_TIME:
		_music_clock = 0.0
		Audio.play_music(_music, MUSIC_FADE)
	elif _music_clock >= MUSIC_TIME and not playing.is_empty():
		Audio.play_music("", MUSIC_FADE)
