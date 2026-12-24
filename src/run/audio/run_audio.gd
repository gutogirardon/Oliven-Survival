class_name RunAudio
extends Node
## Liga os acontecimentos da partida aos sons.

const LOW_HEALTH_RATIO: float = 0.3
const STRIKE_SOUNDS: Dictionary[BossDefinition.Style, StringName] = {
	BossDefinition.Style.STONE: &"slam",
	BossDefinition.Style.ROOT: &"roots",
	BossDefinition.Style.FIRE: &"flame",
}
const HEARTBEAT_INTERVAL: float = 0.95
## De quanto em quanto tempo um monstro próximo se manifesta.
const VOICE_WAIT: Vector2 = Vector2(0.9, 2.6)
const VOICE_DISTANCE: float = 620.0
const ELITE_PITCH: float = 0.72

## Nomes prontos por monstro, para não montar texto a cada golpe.
class Voices:
	var idle: StringName
	var hit: StringName
	var death: StringName

var _run: RunController
var _heartbeat_left: float = 0.0
var _voice_wait: float = 1.0
var _voices: Dictionary[EnemyDefinition, Voices] = {}


func setup(run: RunController, arena: ArenaDefinition) -> void:
	_run = run
	Audio.play_music(arena.music)
	Audio.play_ambience(arena.ambience)
	run.enemies.enemy_hit.connect(_on_enemy_hit)
	var world: WorldSounds = WorldSounds.new()
	world.setup(run.player, arena)
	add_child(world)
	run.finished.connect(func(_is_victory: bool) -> void: world.is_active = false)
	run.enemies.enemy_killed.connect(_on_enemy_killed)
	run.enemies.elite_woke.connect(func(enemy: Enemy) -> void: Audio.play_at(&"elite_roar", enemy.position))
	run.enemies.enemy_shot.connect(func() -> void: Audio.play(&"enemy_shot"))
	run.player.health.damaged.connect(func(_amount: float) -> void: Audio.play(&"player_hurt"))
	run.player.weapons.attacked.connect(_on_attacked)
	run.waves.wave_started.connect(_on_wave_started)
	run.waves.wave_finished.connect(func(_plan: WavePlan, is_success: bool) -> void:
		Audio.play(&"wave_clear" if is_success else &"objective_fail")
	)
	run.effects.warning_shown.connect(func() -> void: Audio.play(&"spawn_warning"))
	run.effects.explosion_shown.connect(func() -> void: Audio.play(&"explosion"))
	run.leveled_up.connect(func(_level: int) -> void: Audio.play(&"level_up"))
	run.loot.dropped.connect(func(drop: LootManager.Drop) -> void:
		if drop.tier >= ItemRarityTable.Rarity.RARE:
			Audio.play(&"drop_legendary" if drop.tier >= ItemRarityTable.Rarity.LEGENDARY else &"drop_rare")
	)
	run.loot.collected.connect(func(drop: LootManager.Drop) -> void:
		Audio.play(&"coins" if drop.material == &"coins" else &"pickup")
	)
	run.waves.step_done.connect(func() -> void: Audio.play(&"objective_step"))
	run.player.barrier_changed.connect(func(is_up: bool) -> void:
		Audio.play(&"barrier_up" if is_up else &"barrier_break")
	)
	run.player.revived.connect(func() -> void: Audio.play(&"loot_legendary"))
	run.waves.boss_arrived.connect(_on_boss_arrived)
	run.waves.boss_defeated.connect(func(_boss: Boss) -> void:
		Audio.play_music("" if run.waves.current != null and run.waves.current.boss == run.waves.get_final_boss() else arena.music, 0.6)
		Audio.play(&"boss_death")
	)
	run.hazards.telegraphed.connect(func() -> void: Audio.play(&"telegraph"))
	run.hazards.struck.connect(func(hazard: HazardManager.Hazard) -> void:
		Audio.play(STRIKE_SOUNDS[hazard.style])
	)
	run.loot_revealed.connect(func(tier: int) -> void:
		Audio.play(&"loot_legendary" if tier >= ItemRarityTable.Rarity.LEGENDARY else &"loot_epic")
	)
	run.finished.connect(_on_finished)


func _get_voices(definition: EnemyDefinition) -> Voices:
	if not _voices.has(definition):
		var voices: Voices = Voices.new()
		var family: String = definition.get_sound_family()
		voices.idle = StringName("voice_" + family)
		voices.hit = StringName("hit_" + family)
		voices.death = StringName("death_" + family)
		_voices[definition] = voices
	return _voices[definition]


func _on_enemy_killed(enemy: Enemy) -> void:
	Audio.play_at(_get_voices(enemy.definition).death, enemy.position, ELITE_PITCH if enemy.is_elite else 1.0)


## Um monstro por perto rosna, chia ou borbulha de vez em quando.
func _update_voices(delta: float) -> void:
	_voice_wait -= delta
	if _voice_wait > 0.0 or _run.enemies.enemies.is_empty():
		return
	_voice_wait = randf_range(VOICE_WAIT.x, VOICE_WAIT.y)
	for _attempt: int in 6:
		var enemy: Enemy = _run.enemies.enemies.pick_random()
		if not enemy.health.is_dead and enemy.position.distance_to(_run.player.position) < VOICE_DISTANCE:
			Audio.play_at(_get_voices(enemy.definition).idle, enemy.position, ELITE_PITCH if enemy.is_elite else 1.0)
			return


func _process(delta: float) -> void:
	if not _run.state.is_over:
		_update_voices(delta)
	var health: HealthComponent = _run.player.health
	if health.is_dead or _run.state.is_over or health.current > health.maximum * LOW_HEALTH_RATIO:
		_heartbeat_left = 0.0
		return
	_heartbeat_left -= delta
	if _heartbeat_left <= 0.0:
		_heartbeat_left = HEARTBEAT_INTERVAL
		Audio.play(&"low_health")


func _on_enemy_hit(enemy: Enemy, result: DamageResult) -> void:
	Audio.play_at(_get_voices(enemy.definition).hit, enemy.position)
	if result.is_critical:
		Audio.play(&"hit_critical")
	else:
		Audio.play(&"hit_magic" if result.type == DamageResolver.DamageType.MAGIC else &"hit_physical")


func _on_attacked(weapon: WeaponDefinition, _direction: Vector2, _reach: float) -> void:
	if not weapon.attack_sound.is_empty():
		Audio.play(weapon.attack_sound)


func _on_wave_started(plan: WavePlan, total: int) -> void:
	Audio.play(&"wave_final" if plan.number == total else &"wave_start")
	if plan.boss != null:
		Audio.play_music(plan.boss.music, 0.8)
		Audio.play(&"rumble")


func _on_boss_arrived(boss: Boss) -> void:
	Audio.play(boss.boss.roar_sound)
	boss.roared.connect(func() -> void: Audio.play(boss.boss.roar_sound))
	boss.charged.connect(func() -> void: Audio.play(&"charge"))
	boss.phase_changed.connect(func(_index: int) -> void: Audio.play(&"boss_phase"))


func _on_finished(is_victory: bool) -> void:
	Audio.play_music("", 0.6)
	Audio.play(&"victory" if is_victory else &"defeat")
