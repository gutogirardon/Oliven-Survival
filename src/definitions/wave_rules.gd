class_name WaveRules
extends Resource
## Como as waves de uma arena são geradas.

@export_group("Quantidade")
## Iguais: quantidade fixa. Diferentes: sorteada nessa faixa a cada partida.
@export_range(1, 10) var min_waves: int = 10
@export_range(1, 10) var max_waves: int = 10

@export_group("Dificuldade")
## Pontos para gastar em monstros, por wave.
@export var budgets: PackedInt32Array = PackedInt32Array([16])
## Acréscimo por wave após a primeira. 0,1 = +10%.
@export_range(0.0, 2.0) var health_growth: float = 0.1
@export_range(0.0, 2.0) var damage_growth: float = 0.06
@export_range(0.0, 1.0) var speed_growth: float = 0.015

@export_group("Ritmo")
@export_range(0.0, 30.0) var intermission: float = 3.0
@export_range(0.1, 30.0) var group_interval: float = 2.0

## Monstros simultâneos em objetivos de tempo, em que a horda não acaba.
@export_range(5, 300) var endless_limit: int = 45

@export_group("Elites")
@export_range(0.0, 1.0) var elite_chance: float = 0.55
@export_range(1, 10) var elite_min_wave: int = 2
## Elites a mais por wave depois da primeira com elite.
@export_range(0.0, 3.0) var elite_growth: float = 0.0

@export_group("Moldes")
@export var templates: Array[WaveTemplate] = []
## Monstros rápidos, para as emboscadas.
@export var ambush_template: WaveTemplate

@export_group("Bosses")
@export_range(1, 10) var miniboss_wave: int = 5
@export var miniboss: BossDefinition
## A última wave é a luta contra ele.
@export var boss: BossDefinition

@export_group("Recompensa")
## O que esta masmorra muda no loot. Vazio: nada.
@export var loot: LootProfile
## Sorte a mais para itens raros, por wave vencida na partida.
@export_range(0.0, 1.0) var wave_luck: float = 0.0


## Quantas elites entram nesta wave: a parte inteira é certa, o resto é chance.
func get_elite_count(number: int, rng: RandomNumberGenerator) -> int:
	if number < elite_min_wave:
		return 0
	var expected: float = elite_chance + elite_growth * (number - elite_min_wave)
	return floori(expected) + int(rng.randf() < fposmod(expected, 1.0))
