# Oliven Survival

RPG de ação 2D com visão de cima, feito em Godot 4.8 e GDScript. Escolha uma classe, saia da vila para caçar, enfrente masmorras e monte seu personagem com equipamentos e cartas passivas. Os ataques são automáticos: o seu trabalho é se posicionar, desviar e decidir com que build entrar.

Para um jogador, em português do Brasil, inglês e espanhol. Roda no desktop, no navegador, no Android e no iOS, sempre em paisagem.

![Batalha contra o Guardião Partido, boss das Ruínas de Oliven](docs/media/dungeon_boss.gif)

## O jogo

### Cinco classes

Druida, Feiticeiro, Paladino, Cavaleiro e Monge, cada um com arma, atributos e deck inicial próprios. São três vagas de personagem.

![Criação de personagem, com a escolha da classe](docs/media/character_creation.gif)

### Áreas de caça

Doze áreas, do nível 1 ao 120, sem limite de tempo. Os andares ficam mais fortes conforme você desce, e cada área tem monstros, música e especialidade de loot próprios.

- 43 monstros comuns e 9 world bosses, registrados no bestiário.
- 41 quests, entre história e tarefas de cada área.
- Fendas que se abrem durante a caça, cada uma com sua regra.

![Caçada nos Arredores de Oliven](docs/media/hunting.gif)

### Masmorras

Três masmorras de dez waves, com objetivos variados: sobreviver, proteger o cristal, purificar áreas, caçar elites. A quinta wave é um miniboss e a décima, um boss em fases, com golpes avisados no chão. Cada wave vencida melhora a raridade dos itens.

### Progressão

- **Equipamentos:** oito espaços, seis raridades, conjuntos com bônus e itens únicos dos world bosses.
- **Cartas:** 74 passivas que caem dos monstros e formam o seu deck.
- **Ferreira:** aprimorar, reciclar, reforjar, encantar e fabricar.
- **Vila:** biblioteca, mercador, ferreira, monumento de conquistas e o portão de caça.

## Controles

| Ação | Teclado | Toque |
|---|---|---|
| Andar | WASD ou setas | Arrastar o dedo na tela |
| Interagir | E | Botão na tela |
| Personagem | I | Botão na tela |
| Diário | J | Botão na tela |
| Pausa e configurações | Esc | Botão na tela |

## Como rodar

Você precisa do [Godot 4.8](https://godotengine.org/download).

1. Clone o repositório.
2. No Godot, importe o arquivo `project.godot`.
3. Aperte F5.

### Versão web

Instale os modelos de exportação do Godot 4.8 (Editor > Gerenciar modelos de exportação) e rode:

```bash
tools/export_web.sh
tools/serve_web.sh
```

O jogo abre em `http://localhost:8060`.

### Testes

```bash
tools/run_tests.sh
```

No macOS os scripts procuram o Godot em `/Applications`. Em outro lugar, informe o caminho:

```bash
GODOT=/caminho/do/godot tools/run_tests.sh
```

## Estrutura

```
src/core/         regras puras, sem depender de cenas
src/definitions/  formatos dos dados (Resources)
src/run/          partida: combate, waves, caça, bosses, loot
src/village/      vila e moradores
src/meta/         personagens, progresso e gravação
src/ui/           telas e HUD
src/audio/        música, ambiente e efeitos
data/             conteúdo: monstros, cartas, itens, áreas, quests
assets/           arte, sons, fontes e traduções
tests/            testes automatizados (GUT)
```

O conteúdo e o balanceamento ficam em arquivos `.tres` dentro de `data/`: dá para criar um monstro, uma carta ou uma área sem mexer no código. O design completo está em [docs/GAME_DESIGN.md](docs/GAME_DESIGN.md) e a arquitetura, em [docs/DEVELOPMENT_PLAN.md](docs/DEVELOPMENT_PLAN.md).

## Situação

Em desenvolvimento. Todo o ciclo principal já é jogável; contas e login ainda são provisórios.

## Créditos

- [GUT](https://github.com/bitwes/Gut), usado nos testes, licença MIT.
- Fontes Alegreya Sans e Grenze Gotisch, licença SIL Open Font License.
