class_name RunController
extends Node2D
## Monta a partida a partir do RunConfig e junta o que ela rende.

signal finished(is_victory: bool)
signal leveled_up(level: int)
## Item ou carta revelada na tela de resultado; tier vai de 0 a 5.
signal loot_revealed(tier: int)

const HURT_SHAKE: float = 7.0
const LEVEL_UP_HEAL: float = 0.3
const TITLE_SCENE: String = "res://src/ui/title/title_screen.tscn"
const VILLAGE_SCENE: String = "res://src/village/village.tscn"
const GUARDIAN_SCENE: PackedScene = preload("res://src/run/player/spirit_guardian.tscn")

## Um lugar para o qual a borda da tela aponta.
class Marker:
	var position: Vector2
	var color: Color
	var icon: Texture2D

	func _init(p_position: Vector2, p_color: Color, p_icon: Texture2D) -> void:
		position = p_position
		color = p_color
		icon = p_icon

var config: RunConfig
var state: RunState
var arena: Arena
## Nível permanente do personagem, atualizado ao vivo e gravado no fim.
var experience: ExperienceTrack

## Só nas masmorras.
var _wave_rules: WaveRules
var _waves_won: int = 0

@onready var player: Player = %Player
@onready var camera: ArenaCamera = %Camera
@onready var enemies: EnemyManager = %Enemies
@onready var projectiles: ProjectileManager = %Projectiles
@onready var effects: CombatEffects = %Effects
@onready var zones: ZoneManager = %Zones
@onready var hazards: HazardManager = %Hazards
@onready var loot: LootManager = %Loot
@onready var waves: WaveDirector = %Waves
@onready var _hud: RunHud = %RunHud
@onready var _end_panel: RunEndPanel = %RunEndPanel
@onready var _touch_controls: TouchControls = %TouchControls
@onready var _banner: WaveBanner = %WaveBanner
@onready var _pause_panel: PausePanel = %PausePanel
@onready var _hurt_overlay: HurtOverlay = %HurtOverlay
@onready var _boss_bar: BossBar = %BossBar
@onready var _pointer: ObjectivePointer = %Pointer
@onready var _audio: RunAudio = %RunAudio
@onready var _menu_button: Button = %MenuButton


func _ready() -> void:
	config = App.run_config
	state = RunState.new(config.run_seed)
	var arena_definition: ArenaDefinition = _get_arena_definition()
	_create_arena(arena_definition)
	player.global_position = arena.get_player_spawn()
	enemies.setup(player, projectiles, arena, state.combat_rng, ContentDB.rules.max_resistance)
	projectiles.setup(enemies, player, arena.get_obstacles(), effects)
	zones.setup(enemies)
	hazards.setup(player, enemies)
	loot.setup(self, ContentDB.loot_rules)
	player.setup(ContentDB.get_class_definition(config.class_id), self, ContentDB.rules)
	experience = ExperienceTrack.new(
		ContentDB.experience, config.build.level, config.build.experience, ContentDB.rules.max_level
	)
	state.level = experience.level
	experience.leveled_up.connect(_on_leveled_up)
	if config.build.has_special(ItemPower.Special.GUARDIAN, ContentDB.items):
		_summon_guardian()
	player.reset_physics_interpolation()
	camera.setup(arena.get_bounds())
	(%ObjectiveLayer as ObjectiveLayer).setup(waves)
	_pointer.setup(self)
	_hud.setup(self)
	(%LootFeed as LootFeed).setup(loot)
	_hurt_overlay.setup(player.health)
	_audio.setup(self, arena_definition)
	_end_panel.loot_shown.connect(loot_revealed.emit)
	player.health.damaged.connect(func(_amount: float) -> void: camera.shake(HURT_SHAKE))
	player.revived.connect(_on_revived)
	_pause_panel.leave_requested.connect(_abandon)
	enemies.enemy_hit.connect(_on_enemy_hit)
	enemies.enemy_killed.connect(_on_enemy_killed)
	player.health.died.connect(_finish.bind(false))
	_end_panel.retry_requested.connect(_restart)
	_end_panel.menu_requested.connect(_leave)
	_menu_button.pressed.connect(_pause)
	SceneRouter.back_requested.connect(_pause)
	_start_mode(arena_definition)


func _get_arena_definition() -> ArenaDefinition:
	return ContentDB.get_arena(config.arena_id)


## O que comanda esta partida: aqui, as waves.
func _start_mode(definition: ArenaDefinition) -> void:
	if config.is_benchmark:
		waves.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(Benchmark.new(self))
		return
	_wave_rules = definition.wave_rules
	waves.setup(self, _wave_rules, ContentDB.rules.max_active_enemies)
	waves.wave_started.connect(_on_wave_started)
	waves.wave_finished.connect(func(_plan: WavePlan, is_success: bool) -> void: _waves_won += int(is_success))
	waves.wave_finished.connect(_on_wave_finished)
	waves.all_cleared.connect(_finish.bind(true))
	waves.boss_arrived.connect(_on_boss_arrived)
	waves.boss_defeated.connect(_on_boss_defeated)
	enemies.slayer = config.slayer
	if config.starts_at_boss:
		waves.skip_to_last()


## Lugares fora da tela que o modo de jogo quer indicar.
func get_markers() -> Array[Marker]:
	return []


## O que este lugar muda no loot.
func get_loot_profiles() -> Array[LootProfile]:
	var profiles: Array[LootProfile] = []
	if _wave_rules != null and _wave_rules.loot != null:
		profiles.append(_wave_rules.loot)
	return profiles


## Quanto mais longe na masmorra, melhores os itens.
func get_wave_luck() -> float:
	return 1.0 + _wave_rules.wave_luck * _waves_won if _wave_rules != null else 1.0


## Nas masmorras a experiência acompanha o custo do monstro na wave, para um
## monstro de área avançada não render demais em uma masmorra inicial.
func _get_monster_experience(enemy: Enemy) -> float:
	return enemy.definition.experience if enemy is Boss else enemy.definition.wave_cost * 0.5


func _get_experience_multiplier() -> float:
	return 1.0


func _physics_process(delta: float) -> void:
	if not state.is_over:
		state.elapsed += delta


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		_pause()


## Sair do app ou trocar de aba pausa a partida.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if is_node_ready() and not config.is_benchmark:
			_pause()


func _pause() -> void:
	if not state.is_over:
		_pause_panel.open()


func _create_arena(definition: ArenaDefinition) -> void:
	arena = (load(definition.scene) as PackedScene).instantiate() as Arena
	arena.name = "Arena"
	add_child(arena)
	move_child(arena, 0)
	(%Tint as CanvasModulate).color = definition.tint
	(%Atmosphere as AtmosphereParticles).setup(definition.atmosphere)


func _summon_guardian() -> void:
	for power: ItemPower in ContentDB.items.get_powers(config.build.items).values():
		if power.special == ItemPower.Special.GUARDIAN:
			var guardian: SpiritGuardian = GUARDIAN_SCENE.instantiate() as SpiritGuardian
			add_child(guardian)
			guardian.setup(self, ContentDB.get_weapon(&"spirit_guardian"))
			return


## Experiência com os bônus da masmorra e do personagem.
func add_experience(base: float) -> void:
	var amount: int = maxi(1, roundi(
		base * DungeonScaling.get_reward(config.dungeon_level, ContentDB.rules)
		* player.stats.get_value(StatBlock.Stat.EXPERIENCE_GAIN) * _get_experience_multiplier()
	))
	state.experience += amount
	experience.add(amount)


func _on_leveled_up(level: int) -> void:
	state.level = level
	config.build.level = level
	config.build.apply_level(player.stats, ContentDB.rules)
	player.health.heal(player.health.maximum * LEVEL_UP_HEAL)
	effects.show_ring(player.position, 130.0, Color(1.0, 0.85, 0.4))
	effects.show_text(player.get_center() + Vector2(0, -40), tr(&"LEVEL_UP").format({"level": level}), Color(1.0, 0.86, 0.45))
	leveled_up.emit(level)


func _on_revived() -> void:
	effects.show_explosion(player.get_center(), 190.0, Color(1.0, 0.6, 0.2))
	effects.show_text(player.get_center(), tr(&"PHOENIX_REVIVED"), Color(1.0, 0.75, 0.35))


## Sair no meio vale como derrota: o que foi conquistado até ali é pago.
func _abandon() -> void:
	if not state.is_over:
		state.is_over = true
		await _complete(false)
	_leave()


func _complete(is_victory: bool) -> RunResult:
	waves.stop()
	loot.collect_all()
	var total: int = waves.get_total() if is_victory else 0
	var result: RunResult = RunResult.from_run(state, config, is_victory, total)
	if config.is_benchmark or config.character_id.is_empty():
		return result
	var coins: int = RunReward.get_coins(
		result.waves_cleared, result.kills, is_victory,
		ContentDB.get_arena(result.arena_id).difficulty, ContentDB.rules
	)
	result.coins += roundi(
		coins * DungeonScaling.get_reward(config.dungeon_level, ContentDB.rules)
		* player.stats.get_value(StatBlock.Stat.COIN_GAIN)
	)
	App.progress.achievement_unlocked.connect(_end_panel.add_achievement)
	await App.complete_run(result)
	App.progress.achievement_unlocked.disconnect(_end_panel.add_achievement)
	return result


func _leave() -> void:
	SceneRouter.go_to(VILLAGE_SCENE if App.character != null else TITLE_SCENE)


func _restart() -> void:
	if App.character != null:
		App.prepare_run(config.arena_id, config.dungeon_level, config.starts_at_boss)
	else:
		App.run_config = RunConfig.new(config.class_id)
		App.run_config.arena_id = config.arena_id
	SceneRouter.go_to(scene_file_path)


func _on_enemy_hit(enemy: Enemy, result: DamageResult) -> void:
	state.damage_dealt += result.dealt
	player.health.heal(result.dealt * player.stats.get_value(StatBlock.Stat.LIFE_STEAL))
	effects.show_damage(enemy.get_number_anchor(), result)


func _on_enemy_killed(enemy: Enemy) -> void:
	state.kills += 1
	var enemy_id: StringName = enemy.definition.id
	state.kills_by_enemy[enemy_id] = state.kills_by_enemy.get(enemy_id, 0) + 1
	if config.is_benchmark:
		return
	state.add_event(QuestEvent.kill(enemy_id))
	if enemy.is_elite:
		state.kills_by_enemy[&"elite"] = state.kills_by_enemy.get(&"elite", 0) + 1
	add_experience(_get_monster_experience(enemy) * (6.0 if enemy.is_elite else 1.0))
	if enemy is Boss:
		_drop_boss_loot(enemy as Boss)
		return
	effects.show_death(enemy)
	loot.roll(LootRules.Source.ELITE if enemy.is_elite else LootRules.Source.NORMAL, enemy.position)
	if enemy.is_elite and enemy.elite == Enemy.Elite.VOLATILE:
		var blast: HazardShape = HazardShape.circle(enemy.position, 95.0)
		hazards.add(blast, 0.9, enemy.contact_damage * 1.4, BossDefinition.Style.FIRE)


## Cartas exclusivas têm sorteio próprio, sem garantia.
func _drop_boss_loot(boss: Boss) -> void:
	loot.roll(LootRules.Source.BOSS if boss.is_final else LootRules.Source.MINIBOSS, boss.position)
	for card_id: StringName in LootRoll.roll(boss.boss.drops, state.loot_rng):
		loot.drop_card(ContentDB.get_card(card_id), boss.position)


func _on_wave_started(plan: WavePlan, _total: int) -> void:
	state.wave = plan.number
	player.is_safe = false
	_banner.announce(plan)
	if plan.boss != null:
		player.health.heal(player.health.maximum * ContentDB.rules.boss_heal_ratio)


func _on_wave_finished(plan: WavePlan, is_success: bool) -> void:
	loot.pull_all()
	if plan.boss != null:
		return
	if is_success:
		for _index: int in plan.objective.reward_rolls:
			loot.roll(LootRules.Source.OBJECTIVE, player.position)
		_banner.show_text(tr(&"OBJECTIVE_DONE"), 0.9)
	else:
		_banner.show_text(tr(&"OBJECTIVE_FAILED"), 0.9)


func _on_boss_arrived(boss: Boss) -> void:
	_banner.announce_boss(boss.boss)
	_boss_bar.setup(boss)
	_pointer.set_boss(boss)
	boss.shaken.connect(camera.shake)
	boss.phase_changed.connect(func(index: int) -> void:
		_banner.show_text(tr(&"BOSS_PHASE").format({"number": index + 1}))
	)
	camera.shake(14.0)
	camera.focus_on(boss)


## Está vencido; falta só a animação.
func _on_boss_defeated(_boss: Boss) -> void:
	player.is_safe = true
	_boss_bar.close()
	camera.focus_on(null)


func _finish(is_victory: bool) -> void:
	if state.is_over:
		return
	state.is_over = true
	waves.set_physics_process(false)
	_touch_controls.process_mode = Node.PROCESS_MODE_DISABLED
	_touch_controls.hide()
	_menu_button.hide()
	finished.emit(is_victory)
	_end_panel.open(await _complete(is_victory), experience)
