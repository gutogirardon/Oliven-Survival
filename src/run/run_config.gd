class_name RunConfig
extends RefCounted
## Tudo o que uma partida precisa para começar. Sem build, o personagem entra sem equipamentos nem cartas.

var class_id: StringName
var arena_id: StringName = &"ruins"
## Personagem que recebe o resultado. Vazio em testes.
var character_id: String = ""
var run_seed: int
## Identifica a partida, para o resultado ser pago uma única vez.
var run_id: String
## Nível, equipamentos e cartas do personagem.
var build: CharacterBuild = CharacterBuild.new()
var dungeon_level: int = 1
## Só nas áreas de caça.
var hunt: HuntState
## Dano extra contra monstros estudados no bestiário.
var slayer: Dictionary[StringName, float] = {}
## Coletas em andamento: monstros desta partida podem deixar o que a quest pede.
var active_quests: Array[QuestDefinition] = []
## Partida de medição: horda no limite, sem fim. Só para testes.
var is_benchmark: bool = false
## Começa na wave do boss. Só para testes.
var starts_at_boss: bool = false


func _init(p_class_id: StringName, p_run_seed: int = randi()) -> void:
	class_id = p_class_id
	run_seed = p_run_seed
	run_id = Crypto.new().generate_random_bytes(12).hex_encode()
