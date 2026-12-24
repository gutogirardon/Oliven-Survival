class_name SoundCue
extends Resource
## Um efeito sonoro: variações, volume e limites para não saturar.

@export var id: StringName = &""
## Uma é sorteada a cada vez.
@export var streams: Array[AudioStream] = []
@export_range(-40.0, 12.0, 0.5, "suffix:dB") var volume_db: float = 0.0
## 0,08 = tom entre 92% e 108%.
@export_range(0.0, 0.5) var pitch_variation: float = 0.0
## Repetições mais próximas do que isto são ignoradas.
@export_range(0.0, 2.0, 0.01, "suffix:s") var min_interval: float = 0.0
