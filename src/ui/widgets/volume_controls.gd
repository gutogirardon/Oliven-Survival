class_name VolumeControls
extends GridContainer
## Música e efeitos. Salva ao soltar o controle.

@onready var _music: HSlider = %MusicSlider
@onready var _sfx: HSlider = %SfxSlider


func _ready() -> void:
	_music.value = Audio.music_volume
	_sfx.value = Audio.sfx_volume
	_music.value_changed.connect(func(value: float) -> void: Audio.music_volume = value)
	_sfx.value_changed.connect(_on_sfx_changed)
	visibility_changed.connect(_save_when_hidden)


func _on_sfx_changed(value: float) -> void:
	Audio.sfx_volume = value
	# Uma amostra para ouvir o novo volume.
	Audio.play(&"ui_move")


func _save_when_hidden() -> void:
	if not is_visible_in_tree():
		Audio.save_settings()
