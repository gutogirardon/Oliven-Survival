class_name Benchmark
extends Node
## Mede o desempenho com a horda no limite: o personagem anda sozinho e não morre.

const WARMUP: float = 4.0
const DURATION: float = 20.0
const TARGET_FPS: float = 57.0
const TYPES: Array[StringName] = [&"common", &"common", &"runner", &"runner", &"ranged", &"tank"]
const MOVE_ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]

var _run: RunController
var _time: float = 0.0
var _spawned: int = 0
var _frames: PackedFloat32Array = PackedFloat32Array()
var _logic_start: int = 0
var _logic_total: int = 0
var _logic_ticks: int = 0
var _label: Label = Label.new()
var _done: bool = false


## Roda depois de todos os outros nós, para fechar a medição da lógica.
class LogicEnd:
	extends Node
	signal reached

	func _init() -> void:
		process_physics_priority = 1000

	func _physics_process(_delta: float) -> void:
		reached.emit()


func _init(run: RunController) -> void:
	_run = run
	process_physics_priority = -1000
	var end: LogicEnd = LogicEnd.new()
	end.reached.connect(_on_logic_end)
	add_child(end)


func _ready() -> void:
	_run.player.health.setup(1.0e9)
	_run.player.loadout.add(ContentDB.get_weapon(&"blade"))
	_label.add_theme_font_size_override(&"font_size", 28)
	_label.add_theme_color_override(&"font_outline_color", Color(0.08, 0.1, 0.11))
	_label.add_theme_constant_override(&"outline_size", 10)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_label.offset_top = 110.0
	_run.get_node("HUD").add_child(_label)


func _exit_tree() -> void:
	for action: StringName in MOVE_ACTIONS:
		Input.action_release(action)


func _physics_process(_delta: float) -> void:
	if _done:
		return
	while _run.enemies.alive_count < ContentDB.rules.max_active_enemies:
		var definition: EnemyDefinition = ContentDB.get_enemy(TYPES[_spawned % TYPES.size()])
		_spawned += 1
		_run.enemies.spawn(definition, SpawnPlacement.pick(
			_run.state.spawn_rng, _run.arena.get_walkable_area(), Rect2(), _run.player.position,
			_run.arena.get_obstacles(), definition.body_radius
		))
	_walk_in_circles()
	_logic_start = Time.get_ticks_usec()


func _on_logic_end() -> void:
	if _done or _time < WARMUP:
		return
	_logic_total += Time.get_ticks_usec() - _logic_start
	_logic_ticks += 1


func _process(delta: float) -> void:
	if _done:
		return
	_time += delta
	if _time > WARMUP:
		_frames.append(delta)
	var left: float = WARMUP + DURATION - _time
	_label.text = tr(&"BENCH_RUNNING").format({"left": ceili(left), "fps": roundi(Engine.get_frames_per_second())})
	if left <= 0.0:
		_finish()


func _walk_in_circles() -> void:
	var heading: Vector2 = Vector2.from_angle(_time * 0.8)
	Input.action_press(&"move_right", maxf(0.0, heading.x))
	Input.action_press(&"move_left", maxf(0.0, -heading.x))
	Input.action_press(&"move_down", maxf(0.0, heading.y))
	Input.action_press(&"move_up", maxf(0.0, -heading.y))


func _finish() -> void:
	_done = true
	for action: StringName in MOVE_ACTIONS:
		Input.action_release(action)
	var total: float = 0.0
	for frame: float in _frames:
		total += frame
	_frames.sort()
	var average: float = _frames.size() / total
	# Média do 1% de quadros mais lentos.
	var worst_count: int = maxi(1, floori(_frames.size() / 100.0))
	var worst: float = 0.0
	for index: int in worst_count:
		worst += _frames[_frames.size() - 1 - index]
	_label.text = tr(&"BENCH_RESULT").format({
		"fps": "%.1f" % average,
		"low": "%.1f" % (worst_count / worst),
		"enemies": _run.enemies.alive_count,
		"physics": "%.1f" % (_logic_total / 1000.0 / maxi(1, _logic_ticks)),
		"verdict": tr(&"BENCH_PASS") if average >= TARGET_FPS else tr(&"BENCH_FAIL"),
	}).c_unescape()
	print(_label.text.replace("\n", " | "))
	_run.enemies.set_physics_process(false)
