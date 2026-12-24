class_name Player
extends CharacterBody2D
## Personagem do jogador. O jogador controla apenas o movimento; as armas atacam sozinhas.

signal barrier_changed(is_up: bool)
signal revived

## Altura do centro do corpo em relação aos pés, que são a posição do nó.
const CENTER_HEIGHT: float = 14.0
const BARRIER_TIME: float = 12.0
const PHOENIX_HEAL: float = 0.5

@export var definition: PlayerDefinition

var stats: StatBlock
var loadout: AttackLoadout

## Depois da vitória, nada mais fere o personagem.
var is_safe: bool = false

var barrier: bool = false

var _rules: GameRules
var _dungeon_level: int = 1
var _has_phoenix: bool = false
var _has_barrier: bool = false
var _barrier_left: float = 0.0
var _main_weapon: WeaponDefinition

@onready var visual: PlayerVisual = %Visual
@onready var health: HealthComponent = %Health
@onready var weapons: WeaponMount = %Weapons


func setup(class_definition: ClassDefinition, run: RunController, rules: GameRules) -> void:
	stats = definition.create_stats()
	_rules = rules
	_dungeon_level = run.config.dungeon_level
	loadout = AttackLoadout.new(stats, rules.max_cooldown_reduction)
	loadout.add(class_definition.starting_weapon)
	var build: CharacterBuild = run.config.build
	build.apply(stats, loadout, ContentDB.items, rules)
	_has_phoenix = build.has_special(ItemPower.Special.PHOENIX, ContentDB.items)
	_has_barrier = build.has_special(ItemPower.Special.BARRIER, ContentDB.items)
	_barrier_left = BARRIER_TIME * 0.4
	stats.changed.connect(_on_stats_changed)
	health.setup(stats.get_value(StatBlock.Stat.MAX_HEALTH))
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	weapons.setup(run, loadout)
	weapons.attacked.connect(_on_attacked)
	visual.setup(definition, class_definition)
	_main_weapon = class_definition.starting_weapon


## Todo dano recebido passa por aqui.
func hurt(amount: float) -> void:
	if is_safe or health.is_dead:
		return
	if barrier:
		barrier = false
		barrier_changed.emit(false)
		return
	var reduction: float = 1.0 - (
		(1.0 - DungeonScaling.get_armor_reduction(stats.get_value(StatBlock.Stat.ARMOR), _dungeon_level))
		* (1.0 - stats.get_value(StatBlock.Stat.DAMAGE_REDUCTION))
	)
	var taken: float = amount * (1.0 - minf(reduction, _rules.max_damage_reduction))
	if _has_phoenix and taken >= health.current:
		_has_phoenix = false
		health.heal(health.maximum * PHOENIX_HEAL)
		revived.emit()
		return
	health.take_damage(taken)


## Absorve por inteiro o próximo golpe.
func raise_barrier() -> void:
	if not barrier:
		barrier = true
		barrier_changed.emit(true)


func get_center() -> Vector2:
	return position - Vector2(0.0, CENTER_HEIGHT)


func _physics_process(delta: float) -> void:
	# get_vector limita o comprimento a 1: a diagonal não é mais rápida.
	var input: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	velocity = input * stats.get_value(StatBlock.Stat.MOVE_SPEED)
	move_and_slide()
	health.heal(stats.get_value(StatBlock.Stat.HEALTH_REGEN) * delta)
	if _has_barrier and not barrier:
		_barrier_left -= delta
		if _barrier_left <= 0.0:
			_barrier_left = BARRIER_TIME
			raise_barrier()
	visual.update_motion(input, input.length(), delta)


func _on_stats_changed() -> void:
	health.set_maximum(stats.get_value(StatBlock.Stat.MAX_HEALTH))


func _on_damaged(_amount: float) -> void:
	visual.flash()


## Só a arma inicial está na mão; as outras aparecem apenas pelo efeito.
func _on_attacked(weapon: WeaponDefinition, direction: Vector2, reach: float) -> void:
	if weapon != _main_weapon:
		return
	var is_swing: bool = weapon.attack_kind == WeaponDefinition.AttackKind.MELEE_ARC and weapon.arc_degrees > 100.0
	visual.attack(direction, reach, deg_to_rad(weapon.arc_degrees) / 2.0 if is_swing else 0.0)


func _on_died() -> void:
	velocity = Vector2.ZERO
	set_physics_process(false)
	weapons.set_physics_process(false)
	visual.play_death()
