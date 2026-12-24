# Oliven Survival: arquitetura técnica e plano de desenvolvimento

Status: **aprovado em 24/12/2026**, com as alterações da seção 1.
Plataformas: Android, iOS, desktop e web (a web é o alvo de teste durante o desenvolvimento). Engine: Godot 4.8 stable, GDScript com tipagem estática.
As referências "GDD §n" apontam para as seções do documento de game design.

## 1. Decisões aprovadas

| # | Tema | Decisão |
|---|---|---|
| D1 | Orientação | **Paisagem** em tudo. No mobile, a tela abre em paisagem e acompanha os dois lados do aparelho |
| D2 | Contas | **Conta fixa de desenvolvimento**, atrás de `AuthService`. A tela de login existe, mas ainda não verifica nada: qualquer entrada leva aos personagens. Login e cadastro reais ficam para depois |
| D11 | Personagens | **Três vagas por conta.** Depois do login, o jogador cria (nome e classe), escolhe com quem jogar ou exclui |
| D3 | Classe | O jogador **escolhe a classe ao criar o personagem**: Druid, Sorcerer, Paladin, Knight ou Monk. A classe define o deck e a arma iniciais. Substitui os três decks do GDD |
| D4 | Tamanho do deck | **Mínimo 12, máximo 30.** Todo personagem começa com exatamente 12 cartas |
| D5 | Nenhuma carta elegível | Cura 20% da vida, sem pausar |
| D6 | Combate | **Tudo automático**, cada ataque com seu próprio intervalo. O jogador só se move e escolhe cartas |
| D7 | Estrutura da partida | **Waves geradas aleatoriamente, no máximo 10.** Não há duração em minutos |
| D8 | Arte e som | Originais, feitos para o projeto: ilustração vetorial com contorno escuro; música e efeitos sintetizados. Podem ser trocados sem alterar regras |
| D12 | Mapas | **Três desde já:** Ruínas de Oliven, Olival Noturno e Campo de Cinzas, cada um com waves, clima, música e dificuldade próprios. Escolhidos antes da partida |
| D9 | Testes | Versão **web** para o dia a dia, e emuladores de Android e iOS no Mac. Mínimo Android 7 (API 24) |
| D10 | Quebrar cartas | O jogador pode **quebrar cartas da coleção em troca de algo** (seção 12) |

### Interpretações adotadas, a confirmar

Nenhuma delas bloqueia as fases 0 a 3.

| Tema | Interpretação |
|---|---|
| O que se ganha ao quebrar | **Fragmentos**, usados para criar uma carta bloqueada à escolha do jogador |
| Quantidade de waves | Toda partida tem 10, e a décima traz o boss. A quantidade é configurável, inclusive como faixa aleatória |
| Fim de uma wave | Quando todos os monstros dela morrem. A próxima começa após 3 segundos |
| Classe e cartas | A classe define o começo, não uma restrição: qualquer classe pode usar qualquer carta desbloqueada, como no GDD §2 |
| Total de cartas | 36 em vez de cerca de 30, para dar identidade às cinco classes |

### Lacunas menores, com padrão já adotado

| Tema | Padrão adotado |
|---|---|
| Carta elegível (termo usado, mas não definido) | Está no deck, não atingiu o nível máximo e tem seus requisitos atendidos. Ex.: *Projectile Pierce* exige uma arma ou habilidade de projétil |
| Vitória (§12 lista várias condições) | Derrotar o boss e os demais monstros da última wave |
| Vários níveis de uma vez | As escolhas entram em fila e são apresentadas uma a uma |
| Nova arma | Soma-se às atuais, e todas atacam em paralelo. Sem limite de slots no MVP |
| Experiência | Creditada na morte do monstro, como no GDD. Não há gemas para coletar |
| Abandonar a partida | Conta como derrota; vale o que já foi atingido |
| Coleção completa | A recompensa de carta vira fragmentos |
| Sistema encerra o app | A partida em curso se perde. Sair do app apenas pausa |
| Nome do personagem | 3 a 16 letras, números, espaço, hífen ou apóstrofo; sem repetir na mesma conta |
| Conquistas (§15 persiste, §17 não lista) | Cerca de seis marcos no MVP, exibidos no resultado e em Estatísticas |
| Idioma | Textos por chave de tradução desde o início, em pt-BR e inglês |

## 2. Situação do ambiente

| Item | Situação |
|---|---|
| Godot | **4.8 stable oficial** no Mac e no projeto |
| Renderizador | Compatibility em tudo: atende a 2D, é o usado na web e o único aceito pelo simulador de iOS |
| Ferramentas no Mac | Xcode e Android Studio instalados. SDK do Android e conta Apple Developer não verificados |

**Validação feita na 4.8.** As classes usadas neste plano foram conferidas na API exportada pelo próprio binário 4.8. Três pontos afetam o projeto:

- `VirtualJoystick` agora é nativo e aciona as input actions. Não precisamos de plugin nem de joystick próprio.
- O ajuste automático de fonte em `Label` chama-se `resize_font_to_fit`. O artigo do beta usava outro nome.
- O alvo padrão do Android já é API 36, o mínimo exigido pelo Google Play desde 31/08/2026.

## 3. Princípios de arquitetura

1. **Três tipos de dado que não se misturam:** definições (somente leitura), estado permanente (salvo) e estado da partida (descartável).
2. **Regras sem nós.** Cartas, atributos, sorteio, experiência e desbloqueios são classes `RefCounted`, testáveis sem abrir cena.
3. **Não existe rotina de reset.** `RunState` nasce no início da partida e é descartado no fim. Nada temporário precisa ser desfeito (GDD §10.1).
4. **Efeito é função de (carta, nível).** Ao subir de nível, o efeito anterior da carta sai e o total do novo nível entra. Não há soma incremental que acumule erro.
5. **Signals entre sistemas, chamadas diretas no caminho quente.** Movimento e dano de centenas de entidades não passam por signals globais.
6. **Balanceamento só em `.tres`.**
7. **Mobile desde a primeira fase**, nos emuladores e na web.

```
Interface (ui/)           lê estado, emite intenções
      |
Partida (run/)            cenas, nós, física, pooling
      |
Regras (core/)            RefCounted puro, sem SceneTree
      |
Definições (data/)        Resources .tres, somente leitura

Conta e progresso (meta/) serviços e repositórios -> disco local (depois, backend)
```

`core/` não conhece `run/`, `ui/` nem `meta/`. `run/` não acessa disco: recebe um `RunConfig` e devolve um `RunResult`.

## 4. Estrutura de diretórios

```
oliven-survival/
├── README.md
├── project.godot
├── addons/gut/
├── docs/                      GAME_DESIGN.md, DEVELOPMENT_PLAN.md
├── assets/                    sprites/, audio/, fonts/, themes/, i18n/
├── data/                      instâncias .tres
│   ├── cards/                 attribute/, weapon/, skill/, modifier/
│   ├── weapons/  skills/  enemies/  arenas/
│   ├── classes/  unlocks/
│   └── config/                game_rules.tres, rarity_table.tres, xp_curve.tres
├── src/
│   ├── app/                   app.gd, content_db.gd, scene_router.gd
│   ├── definitions/           classes Resource (CardDefinition etc.)
│   ├── core/                  stats/, cards/, combat/, progression/
│   ├── run/                   player/, enemies/, weapons/, skills/, projectiles/, spawning/, arena/, components/
│   ├── meta/                  auth/, persistence/, models/, rewards/
│   └── ui/                    screens/, hud/, card_select/, widgets/
├── tests/                     unit/, integration/, content/
├── build/                     saídas de exportação, fora do git
└── tools/                     run_tests.sh, export_web.sh, serve_web.sh
```

Cada cena `.tscn` fica ao lado do seu script.

## 5. Arquitetura do jogo

**Autoloads (apenas quatro)**

| Autoload | Responsabilidade |
|---|---|
| `ContentDB` | Carrega e indexa as definições por `id`; valida duplicatas e referências |
| `App` | Cria os serviços (autenticação, repositórios, recompensas) e guarda a sessão atual |
| `SceneRouter` | Troca de telas, transições e botão voltar do Android |
| `Audio` | Música com transição, ambiente, efeitos (`SoundBank`) e volumes salvos |

Não há barramento global de eventos. Os signals da partida ficam em `RunContext`, que deixa de existir com ela.

**Fluxo de uma partida**

```
Menu -> escolhe personagem, mapa e deck
     -> RunConfig (cópia dos ids do deck, classe, arena, semente)
     -> cena da partida: RunController cria RunState
     -> RunResult (wave, tempo, abates, nível, dano, cartas, vitória)
     -> RewardService calcula desbloqueios -> repositório salva -> tela de resultado
```

O deck é copiado para `RunConfig`; por isso, editá-lo não afeta uma partida em curso.

**Estados da partida:** `LOADING → WAVE ⇄ INTERMISSION`, `WAVE ⇄ CHOOSING_CARD`, `WAVE ⇄ PAUSED`, `WAVE → ENDED`. O boss é uma wave como as outras. A pausa usa `SceneTree.paused`, e as interfaces da escolha e da pausa seguem ativas por `process_mode`.

## 6. Arquitetura de cenas

```
ui/title/title_screen.tscn  login, personagens e criação na mesma cena (cena inicial)
ui/screens/               main_menu, run_setup,
                          collection, deck_list, deck_editor, statistics, settings, run_result
run/run.tscn
├── Arena                 TileMapLayer, limites, obstáculos
├── Entities (y-sort)
│   ├── Player
│   ├── Enemies           instâncias do pool
│   └── Summons
├── Projectiles / Effects instâncias dos pools
├── Camera2D              limites da arena, suavização
├── Systems               RunController, EnemyManager, WaveDirector
└── UI (CanvasLayers)     HUD, TouchControls, CardSelect, PauseMenu
```

**Tela.** Base de 1280×720 com `canvas_items` e `expand` (já configurados). Interfaces respeitam a área segura do aparelho (`DisplayServer.get_display_safe_area`). Como `expand` mostra mais arena em telas largas, o ponto de surgimento dos monstros se baseia na área visível real. Áreas de toque têm no mínimo 48 dp. No Android e no iOS, a orientação é `sensor_landscape`. **Navegadores de celular não permitem que uma página gire a tela sozinha**; por isso, na web, o jogo aberto em retrato mostra um aviso para virar o aparelho.

**Entrada.** Todo o jogo lê `move_left/right/up/down` por `Input.get_vector`. Teclado, gamepad e `VirtualJoystick` alimentam as mesmas actions. O joystick surge onde o dedo toca, em qualquer ponto da tela, e a base acompanha o dedo. Com entrada analógica o movimento é livre, e a animação usa oito direções.

## 7. Componentes

| Componente | Função | Usado por |
|---|---|---|
| `HealthComponent` | Vida, dano, cura, signal `died` | Todos com vida |
| `StatusComponent` | Veneno, lentidão e bônus temporários | Todos com vida |
| `WeaponMount` | Dispara armas e habilidades; os números finais vêm de `AttackLoadout` | Jogador |

Os atributos ficam em um `StatBlock` do próprio dono, sem nó dedicado. O comportamento dos monstros fica no `EnemyManager`, conforme `EnemyDefinition`.

O jogador é `CharacterBody2D`. Monstros comuns **não** são; veja a seção 11.

## 8. Modelos de dados

**Definições (`Resource`, somente leitura)**

| Classe | Campos principais |
|---|---|
| `CardDefinition` | `id`, `name_key`, `description_key`, `icon`, `category`, `rarity`, `tags`, `required_tags`, `max_level` (0 = ilimitado), `effects: Array[CardEffect]` |
| `CardEffect` (base) | `from_level`; subclasses `StatEffect`, `GrantAttackEffect`, `AttackParamEffect` |
| `LevelCurve` | `values: Array[float]` por nível, `step_beyond_last` para níveis ilimitados |
| `WeaponDefinition` | Arma ou habilidade (`is_skill`): `tags`, tipo de ataque (arco, projétil, onda, área), dano, intervalo, alcance e parâmetros |
| `EnemyDefinition` | `id`, custo na wave, vida, dano, velocidade, XP, resistências, `brain`, tipo de ataque, cena |
| `ArenaDefinition` | `id`, cena, `WaveRules`, dificuldade, miniatura, clima, música, ambiente, boss |
| `SoundCue` | `id`, variações, volume, variação de tom, intervalo mínimo |
| `WaveRules` | Quantidade de waves, orçamento por wave, moldes, curvas de atributos, intervalo |
| `ClassDefinition` | `id`, `name_key`, `description_key`, 12 cartas iniciais, arma inicial, aparência |
| `UnlockRule` | `id`, condição, recompensa, repetível ou única |
| `GameRules` | Mínimo e máximo do deck, opções por nível, limite de monstros, cura da D5, fragmentos por raridade |

**Estado permanente (salvo)**

| Classe | Campos |
|---|---|
| `AccountData` | `id` (UUID), nome, criação, ids dos personagens |
| `CharacterData` | `id`, nome, `class_id`, `CardCollection`, fragmentos, decks, estatísticas, marcos concluídos |
| `CardCollection` | Conjunto de `card_id` com data e origem do desbloqueio |
| `Deck` | `id`, nome, `card_ids` únicos |
| `RunRecord` | `run_id`, arena, resultado, wave, tempo, abates, nível, cartas oferecidas e escolhidas |

**Estado temporário**

| Classe | Campos |
|---|---|
| `RunState` | Wave, nível, XP, tempo, abates, dano, `Dictionary[StringName, RunCardState]` |
| `RunCardState` | `card_id`, `level` |

Os saves guardam apenas `id`, nunca caminhos de arquivo; assim, mover um `.tres` não quebra progresso. Um `id` publicado nunca muda. `Resource` carregado é compartilhado em memória: alterar uma definição durante a partida afetaria todas as seguintes. Um teste automatizado compara as definições antes e depois de uma partida simulada.

## 9. Sistemas de cartas e decks

**Exemplo: Fireball como dados, sem código específico**

| Efeito | N1 | N2 | N3 | N4 | N5 |
|---|---|---|---|---|---|
| `GrantAttackEffect(fireball)` | ativo | ativo | ativo | ativo | ativo |
| `AttackParamEffect` dano × | 1,0 | 1,4 | 1,4 | 1,4 | 1,4 |
| `AttackParamEffect` projéteis | 1 | 1 | 2 | 2 | 2 |
| `AttackParamEffect` cooldown × | 1,0 | 1,0 | 1,0 | 0,75 | 0,75 |
| `AttackParamEffect` raio de explosão | 0 | 0 | 0 | 0 | 64 |

**Sorteio (`CardDrawService`)**

1. Filtra as cartas elegíveis do deck.
2. Atribui a cada uma o peso da sua raridade, vindo de `rarity_table.tres`.
3. Sorteia até três sem repetição, com `RandomNumberGenerator.rand_weighted`.
4. Usa gerador próprio, separado do gerador de monstros. A mesma semente reproduz o mesmo sorteio.

A tabela de raridade tem pesos distintos para aparecimento na partida e para obtenção como recompensa. Valores de aparecimento: 50 / 35 / 25 / 10.

**Tela de escolha.** Cada carta mostra "NOVA" ou "Nível 2 → 3", com cor e ícone diferentes. O texto do benefício é gerado dos próprios efeitos, para nunca divergir do que é aplicado. Um bloqueio de 0,3 s evita toque acidental ao abrir.

**Decks (`DeckService`).** Valida posse, repetição, mínimo e máximo. Um deck com menos de 12 cartas pode ser salvo, mas não iniciar partida. O último deck não pode ser excluído.

### Catálogo inicial: 36 cartas

Cada classe começa com 12: as 5 comuns, 4 do grupo compartilhado e 3 próprias.

**Comuns (5):** Maximum Health, Movement Speed, Attack Speed, Critical Chance, Cooldown Reduction.

| Classe | Estilo | Arma inicial | Próprias (3) | Do grupo compartilhado (4) |
|---|---|---|---|---|
| Druid | Veneno e invocação | Broto (projétil mágico) | Thorn Staff, Poison Cloud, Summon Wolf | Magic Damage, Health Regeneration, Area Expansion, Lingering Effects |
| Sorcerer | Magia à distância | Faísca (projétil mágico) | Fire Staff, Fireball, Lightning Strike | Magic Damage, Area Expansion, Extra Projectile, Projectile Pierce |
| Paladin | Resistência e área | Maça (golpe curto) | War Hammer, Holy Nova, Divine Shield | Physical Damage, Health Regeneration, Area Expansion, Life Steal |
| Knight | Dano corpo a corpo | Lâmina (arco frontal) | Sword, Whirlwind, Battle Cry | Physical Damage, Critical Damage, Life Steal, Attack Range |
| Monk | Velocidade e críticos | Punhos (golpes rápidos) | Chi Fists, Palm Wave, Spirit Strikes | Physical Damage, Critical Damage, Attack Range, Extra Projectile |

**Só por desbloqueio (6):** Bow, Throwing Daggers, Ice Nova, Ricochet, Executioner, Pack Leader.

São 9 de atributo, 7 de arma, 11 de habilidade e 9 modificadoras. Cada personagem tem 24 a desbloquear, incluindo as próprias das outras classes. O máximo de 30 passa a ser alcançável após 18 desbloqueios.

## 10. Sistema de combate

**Atributos (`StatBlock`).** Cada modificador guarda atributo, operação, valor e origem.

```
valor = (base + Σ fixos) × (1 + Σ percentuais) × Π multiplicadores
```

"+10%" cinco vezes resulta em +50%, como na tabela do GDD §10. Remover por origem permite recalcular uma carta sem afetar as outras.

**Dano (`DamageResolver`, função pura)**

```
dano = dano da arma × bônus do tipo (físico ou mágico) × crítico × (1 − resistência)
```

Limites configuráveis: resistência máxima de 75%, redução de cooldown máxima de 60%.

**Ciclo de ataque:** cooldown termina → escolhe o alvo mais próximo no alcance → executa o ataque (arco corpo a corpo, projétil, área ou invocação) → resolve o dano → atualiza estatísticas.

Os modificadores atuam por tags. *Extra Projectile* altera `projectile_count` de tudo que tem a tag `projectile`, sem conhecer cada arma.

**Camadas de colisão:** só 1 (mundo) e 2 (jogador) estão em uso; monstros e projéteis usam a grade da seção 11.

## 11. Monstros e surgimento

**Movimento centralizado, sem física.** Um `EnemyManager` move todos os monstros em um único laço, e um `ProjectileManager` move e desenha todos os projéteis em um único nó. As colisões entre eles usam uma grade espacial própria (`SpatialGrid`); os obstáculos próximos de cada célula são calculados uma vez (`ObstacleMap`). Só o jogador usa a física do Godot.

| 300 monstros convergindo ao jogador, medição inicial | Custo por tick |
|---|---|
| `CharacterBody2D` com `move_and_slide` | 4,7 a 5,1 ms |
| `Area2D` com movimento central | cerca de 2,1 ms |
| Sem física, movimento central (**adotada na Fase 3**) | cerca de 1,3 ms |

Custo da lógica completa na versão web de lançamento, com 150 monstros: 2,3 ms por tick no servidor de testes e 11,3 ms com o processador limitado a 1/4. O limite para 60 FPS é 16,7 ms, somando o desenho. O botão "Teste de desempenho" do menu repete a medição em qualquer aparelho.

- **Obstáculos:** poucos e convexos, com desvio local. Sem malha de navegação no MVP. Tiros inimigos param neles; os do jogador passam por cima.
- **Limite inicial:** 150 monstros simultâneos, configurável.
- **Reutilização:** monstros e projéteis. Números de dano e desaparecimentos são desenhados por um só nó.

### Waves

O `WaveGenerator` é uma classe pura: recebe `WaveRules` e uma semente e devolve o plano das 10 waves. A mesma semente gera a mesma partida, o que permite testar e reproduzir problemas.

1. Cada wave tem um **orçamento** de pontos, crescente.
2. Sorteia-se um **molde** entre os liberados, sem repetir o da wave anterior.
3. O orçamento é gasto em monstros, conforme os pesos do molde e o custo de cada tipo.
4. Vida, dano e velocidade recebem o multiplicador da wave.

| Molde | Composição | A partir da wave |
|---|---|---|
| Patrulha | Maioria Common | 1 |
| Enxame | Maioria Runner, em grupos grandes | 2 |
| Artilharia | Ranged protegidos por Common | 3 |
| Muralha | Tank e Ranged | 4 |
| Mista | Todos os tipos | 5 |
| Boss | Boss com escolta aleatória | Última |

O `WaveDirector` executa o plano: respeita o limite de monstros simultâneos, coloca o excedente em fila e abre a próxima wave quando a atual acaba. O surgimento ocorre fora da área visível e dentro da arena; sem espaço, vale a distância mínima do jogador, com aviso no chão. A interface mostra "Wave 3/10".

O boss usa investida, disparo radial e invocação de Runners. Orçamentos, custos e multiplicadores são hipóteses de balanceamento, a ajustar com testes.

## 12. Progressão permanente e temporária

| | Temporária | Permanente |
|---|---|---|
| Dono | `RunState` | `CharacterData` |
| Conteúdo | Níveis de cartas, XP, armas, habilidades, atributos | Classe, coleção, fragmentos, decks, estatísticas, marcos |
| Fim da partida | Descartada | Atualizada só por `RewardService`, a partir do `RunResult` |

> **Alterado com a vila (24/12/2026).** A moeda única é a **oliva dourada**, no lugar dos fragmentos. Partidas pagam 4 por wave concluída, 1 a cada 10 abates e 40 pela vitória, com 25% a mais por ponto de dificuldade do mapa; sair no meio paga o que foi feito. Conquistas também pagam. Cartas são compradas no mercador pelos custos da tabela abaixo e quebradas pelos valores dela. As cartas sorteadas por vitória, da tabela a seguir, não foram implementadas. `ProgressService` faz o papel de `RewardService` e `CardBreakService`.

**Recompensas (plano original).** Regras `UnlockRule` avaliam o `RunResult` e as estatísticas acumuladas, sem conhecer a implementação das cartas (GDD §13).

| Regra inicial | Recompensa |
|---|---|
| Vitória | 1 carta sorteada entre as não desbloqueadas |
| Derrota após concluir a wave 5 | 1 carta Common ou Rare |
| Primeiro boss derrotado | Pack Leader |
| Marcos (abates totais, nível 15, partidas jogadas etc.) | Carta definida por marco |

Aplicar um resultado é idempotente por `run_id`: repetir a gravação não concede recompensa em dobro.

### Quebra de cartas (`CardBreakService`)

Quebrar remove a carta da coleção e concede fragmentos. Com eles, o jogador cria uma carta bloqueada à sua escolha. É a alternativa à sorte das recompensas.

| Raridade | Ganha ao quebrar | Custa para criar |
|---|---|---|
| Common | 10 | 40 |
| Rare | 25 | 100 |
| Epic | 60 | 240 |
| Legendary | 150 | 600 |

- A coleção nunca fica com menos de 12 cartas. No início, portanto, é preciso desbloquear uma antes de quebrar outra.
- Se a carta estiver em decks, a confirmação lista quais. Ela sai de todos, e os que ficarem com menos de 12 são marcados como incompletos.
- A carta quebrada volta a ficar bloqueada, e pode ser criada ou ganha de novo.
- Quebrar e criar são operações atômicas: carta e fragmentos mudam na mesma gravação.
- Isto altera o GDD §7: a carta continua permanente, exceto se o próprio jogador decidir quebrá-la. Morrer ou perder nunca remove cartas.

## 13. Autenticação e persistência

```
AuthService (interface)          DevAuthService      -> depois, RemoteAuthService
CharacterRepository (interface)  LocalCharacterRepo  -> depois, RemoteCharacterRepo
RunHistoryRepository (interface) LocalRunHistoryRepo -> depois, remoto
```

- **Conta fixa.** `DevAuthService` devolve sempre a mesma conta local, sem senha. Deve ser substituído antes de qualquer publicação.
- **Assíncrona desde já.** As chamadas usam `await` e devolvem um resultado com erro explícito. As telas já nascem com estados de carregamento e falha; trocar para rede não muda o jogo.
- **Formato:** JSON em `user://`, com `schema_version`, `revision`, `updated_at` e checksum. O checksum detecta corrupção, não trapaça.
- **Por que não `.tres` para saves:** um arquivo de `Resource` pode carregar scripts, o que é inseguro para dados que o usuário pode alterar.
- **Gravação segura:** arquivo temporário → `flush` → renomear, mantendo a cópia anterior. Se o principal estiver corrompido, a cópia é usada.
- **Quando salva:** ao confirmar edição de deck, ao quebrar ou criar carta, ao terminar a partida e ao receber `NOTIFICATION_APPLICATION_PAUSED`.
- **Migrações:** uma função por versão, cada uma com teste e arquivo de exemplo.
- **Na web,** `user://` fica no armazenamento do navegador: limpar os dados do site ou usar janela anônima apaga o progresso.
- **Exclusão de conta:** entra junto com o cadastro real, pois a Apple a exige de apps que permitem criar conta. Até lá, há um botão para apagar os dados locais.

**Limite conhecido:** sem backend, desinstalar o app pode apagar o progresso, e não há sincronização entre celular e desktop.

## 14. Estratégia de testes

**Framework: GUT 9.7.1.** Rodou corretamente na 4.8 em modo headless, com asserções, signals e código de saída de falha. A documentação dele lista oficialmente a 4.7.x, então a versão fica fixada no repositório. O gdUnit4 6.2.3 também rodou e é a alternativa.

| Camada | O que cobre |
|---|---|
| Unidade | Atributos, dano, curvas, elegibilidade, sorteio, XP, geração de waves, validação de deck, desbloqueios, quebra e criação |
| Conteúdo | Todo `.tres`: `id` único, traduções, curvas compatíveis com o nível máximo, requisitos possíveis, 36 cartas, 12 por classe |
| Persistência | Ida e volta, corrupção, cópia de segurança, migração, recompensa idempotente |
| Integração | Partida simulada com semente fixa: percorre as 10 waves, escolhe cartas, enfrenta o boss, gera resultado |
| Imutabilidade | Definições idênticas antes e depois da partida |
| Manual em aparelho | Toque, área segura, interrupções, FPS, temperatura |

`tools/run_tests.sh` roda tudo com um comando. Uma fase só termina com todos os testes passando.

**Metas de desempenho:** 60 FPS com 150 monstros e 100 projéteis, sem alocação perceptível durante a ação. Emuladores validam função, versão do sistema e layout, mas não desempenho, porque usam o processador do Mac. A medição se faz em um celular real, abrindo a versão web pela rede local.

## 15. Fases de desenvolvimento

Cada fase entrega algo executável. Tamanho relativo: P, M, G.

### Fase 0: Fundação (P)
Estrutura de pastas, GUT, input map, tela em paisagem, `ContentDB` mínimo, cinco classes registradas, conta fixa, exportação web.
- [x] `tools/run_tests.sh` passa.
- [x] O projeto abre na 4.8 sem erros nem avisos de tipagem.
- [x] A versão web abre no navegador, em paisagem, e pede para virar o aparelho em retrato.
- [ ] O app abre nos emuladores de Android e iOS, em paisagem.

### Fase 1: Movimento e arena (P)
Jogador, arena, câmera, obstáculos, teclado, gamepad e joystick virtual.
- [x] Movimento em oito direções, sem velocidade extra na diagonal.
- [x] O jogador não atravessa limites nem obstáculos, e a câmera não mostra o exterior da arena.
- [x] O joystick funciona na web por toque e some no desktop.
- [ ] O joystick funciona nos emuladores de Android e iOS.

### Fase 2: Combate básico (M)
`StatBlock`, `DamageResolver`, vida, arma inicial, monstro Common, morte e reinício.
- [x] O personagem ataca sozinho o alvo mais próximo no alcance.
- [x] Testes cobrem a fórmula de atributos, críticos e resistências.
- [x] É possível morrer e recomeçar sem fechar o jogo.

### Fase 3: Horda (M)
`EnemyManager`, pooling, `WaveGenerator`, `WaveDirector`, quatro tipos de monstro, dificuldade progressiva.
- [x] Os quatro tipos têm comportamento distinto.
- [x] Duas partidas têm waves diferentes, e a mesma semente repete a partida.
- [x] A dificuldade muda apenas editando `.tres`.
- [ ] **Portão técnico:** meta de FPS atingida em um celular real, pela versão web. Se falhar, reduzimos o limite de monstros simultâneos ou o custo por monstro antes de seguir.

### Fase 4: Experiência e cartas (G)
XP, `CardDefinition`, efeitos, `RunCardState`, sorteio, tela de escolha e 24 cartas nas quatro categorias (previstas: 10), para cada classe já ter arma e habilidade próprias.
- [x] Subir de nível pausa, oferece até três cartas distintas e aplica o efeito na hora.
- [x] Cartas no nível máximo não reaparecem, e zero elegíveis segue a D5.
- [x] A interface distingue carta nova de melhoria.
- [x] O teste de imutabilidade passa.
- [ ] **Portão de diversão:** jogar cinco partidas e decidir se o ciclo merece continuar como está.

Até a Fase 7, o deck da partida é o inicial da classe (`ClassDefinition.starting_cards`), com 10 a 12 cartas. As 12 cartas restantes entram na Fase 8: Lingering Effects, Summon Wolf, Lightning Strike, Divine Shield, Battle Cry, Spirit Strikes, Bow, Throwing Daggers, Ice Nova, Ricochet, Executioner e Pack Leader.

Vitórias de um robô de teste simples, que serve para comparar, não para prever: nas Ruínas, Druid e Sorcerer 5 de 5, Paladin e Knight 4 de 5, Monk 1 de 6. O Monk é a classe a observar.

### Vila (24/12/2026)
Entre a seleção de personagem e a partida: vila para andar, com portal das masmorras, biblioteca, mercador e monumento.
- [x] O personagem nasce na praça e, ao voltar de uma partida, ao lado do portal.
- [x] Biblioteca, mercador, monumento e portal abrem por teclado, gamepad ou toque.
- [x] Personagens criados antes da vila recebem coleção, deck e olivas iniciais.
- [ ] Mais moradores e interiores das casas.

### Bosses por masmorra (24/12/2026)
Ampliam a Fase 5: um boss por masmorra, na última wave, no lugar de um boss único.

| Masmorra | Boss | Vida | Cartas exclusivas (chance por vitória) |
|---|---|---|---|
| Ruínas de Oliven | Guardião Partido | 5200 | Pele de Pedra (25%), Punho do Guardião (8%) |
| Olival Noturno | Cervo Oco | 5400 | Raízes Famintas (25%), Cervo Espectral (8%) |
| Campo de Cinzas | Rei das Cinzas | 6800 | Chuva de Meteoros (25%), Coração em Brasa (8%) |

- [x] Três fases por boss, com golpes próprios e avisados no chão.
- [x] Cada carta tem sorteio independente e sem garantia; repetida vira olivas pelo valor de quebra.
- [x] Chances visíveis no portal e na biblioteca; tela de resultado com cartas, olivas e cartas usadas.
- [ ] Equilíbrio confirmado por partidas reais.

### Fase 5: Boss e fim de partida (M)
Boss na última wave, vitória, derrota, `RunResult`, tela de resultado, pausa.
- [x] Uma partida completa vai do início ao resultado, com todos os dados do GDD §14.6 disponíveis até aqui.
- [x] Sair do app pausa a partida, e a pausa tem controle de volume.
- [ ] Jogar dez partidas seguidas não vaza memória nem estado.

### Fase 6: Personagem e persistência (M)
Já prontos: `CharacterRepository` local, três vagas, criação com nome e classe, exclusão e gravação segura com cópia. Faltam os decks iniciais de 12 cartas e a preparação da partida.
- [x] Escolher nome e uma das cinco classes leva à primeira partida.
- [x] Cada classe começa com seu deck de 12 e sua arma.
- [x] Os dados sobrevivem à recarga da página na web.
- [ ] Os dados sobrevivem ao fechamento do app nos emuladores.
- [x] Um save corrompido é recuperado pela cópia.

### Fase 7: Coleção e decks (M)
Telas de coleção e editor, com filtros, busca e detalhes.
- [x] Criar, renomear, editar e excluir decks (até 6), com as regras do GDD §8.1 e a D4 aplicadas.
- [x] A partida oferece somente cartas do deck selecionado.
- [ ] Tudo é utilizável por toque em tela de 6 polegadas.

### Fase 8: Recompensas, quebra de cartas e conteúdo completo (G)
`RewardService`, `CardBreakService`, marcos, histórico, estatísticas e as cartas restantes, incluindo veneno e invocação. A arte final começa a entrar.
- [ ] As 36 cartas passam nos testes de conteúdo e funcionam em partida.
- [x] Partidas e conquistas pagam olivas, sem recompensa em dobro.
- [x] Comprar e quebrar cartas, estatísticas e conquistas, na vila.
- [ ] Cada uma das cinco classes consegue vencer com o deck inicial.

### Progressão permanente (entregue antes da Fase 9)
Substitui a escolha de cartas na partida (Fase 4). Regras no topo de `GAME_DESIGN.md`.
- [x] Itens, raridades, conjuntos, inventário e ferreira.
- [x] Nível permanente, cartas como drops com nível próprio e conversão dos saves antigos.
- [x] Dez objetivos de wave, elites, miniboss por masmorra e nível de masmorra.
- [ ] Ritmo de progressão aprovado por jogadores (só medido com partidas simuladas).

### Mundo aberto de caça (antes da Fase 9)
- [x] Oito áreas de caça com andares, tocas que renascem e gravação durante a caça.
- [x] Bestiário com carta, bônus e título por monstro; 24 monstros e 5 world bosses novos.
- [x] 29 quests, seis fendas e um diário para acompanhar.
- [x] Três idiomas (português do Brasil, inglês e espanhol), trocados nas Configurações ou na Pausa.
- [x] Tutorial guiado na criação do personagem, que pode ser pulado.
- [x] Sons por família de monstro, passos por piso, ambiente próprio por área e seis músicas de caça.
- [x] Quatro áreas novas (Costa, Dunas, Picos, Cidadela) com 15 monstros e quatro world bosses.
- [x] Masmorras com cerca do dobro de monstros, elenco próprio e loot que melhora a cada wave.
- [ ] Quests de escolta e de especialização; sistema de runas.
- [ ] Ritmo e dificuldade aprovados jogando.

### Fase 9: Acabamento e candidatos a lançamento (M)
Balanceamento, ajuste fino do áudio, configurações, conta real ou de convidado, traduções, ícones, assinatura e pacotes.
- [ ] Pacotes instaláveis para Android (AAB), iOS (TestFlight), macOS e Windows.
- [ ] Meta de FPS mantida em uma partida inteira em pelo menos um Android e um iPhone reais.
- [ ] Nenhum erro conhecido que impeça concluir uma partida ou perca progresso.

**Dependências.** A sequência 0 → 1 → 2 → 3 → 4 → 5 é o ciclo principal. Até a Fase 6, a partida usa uma classe fixa. A Fase 6 depende da 4 pelos decks iniciais e vem depois da 5 para salvar um resultado real. Sequência final: 6 → 7 → 8 → 9.

**Fora do MVP:** multiplayer, comércio, monetização, ranking, backend, sincronização, retomada de partida.

## 16. Riscos e dependências

| Risco | Impacto | Mitigação |
|---|---|---|
| Desempenho com muitos monstros em celular fraco | Alto | Colisão sem física e reutilização já adotadas; se faltar folga, reduzir o limite de monstros simultâneos |
| Ciclo não ser divertido | Alto | Portão na Fase 4, antes de construir menus e coleção |
| Deck de 12 dominar os maiores | Médio | Mínimo de 12; o histórico registra cartas oferecidas e escolhidas |
| Combinações de modificadores fora de controle | Médio | Limites configuráveis e partidas simuladas |
| Conta fixa chegar à publicação | Alto | Troca prevista na Fase 9; o pacote de lançamento falha se `DevAuthService` estiver ativo |
| Web ser mais lenta que o app nativo | Médio | Aprovar na web dá folga; se reprovar, medir o nativo antes de otimizar |
| Cinco classes ampliarem o conteúdo | Médio | Grupo compartilhado de cartas; só três próprias por classe |
| Godot 4.8 ter só duas semanas | Médio | Fixar a versão; adotar 4.8.x só com testes passando |
| GUT ainda não listar a 4.8 | Baixo | Versão fixada; gdUnit4 como alternativa |
| Perda de progresso sem backend | Médio | Aviso ao jogador; `revision` e UUID prontos para sincronizar |
| Arte final atrasar | Médio | Provisórios; a arte é trocada sem alterar regras |

**Dependências externas:** conta Apple Developer, conta Google Play Console, um celular real para medir desempenho.

## 17. Fontes técnicas

- [Migração da 4.7 para a 4.8](https://docs.godotengine.org/en/stable/tutorials/migrating/upgrading_to_godot_4.8.html)
- [Novidades da 4.8, artigo do beta 1](https://godotengine.org/article/dev-snapshot-godot-4-8-beta-1/)
- [Exportação para iOS](https://docs.godotengine.org/en/4.8/tutorials/export/exporting_for_ios.html) e [para Android](https://docs.godotengine.org/en/4.8/tutorials/export/exporting_for_android.html)
- [Requisito de API do Google Play](https://support.google.com/googleplay/android-developer/answer/11926878?hl=en)
- [Exclusão de conta na App Store](https://developer.apple.com/support/offering-account-deletion-in-your-app)
- Texto da diretriz 5.1.1(v) sobre uso sem login, [citado no fórum da Apple](https://developer.apple.com/forums/thread/738232); convém conferir a versão vigente antes do envio
- [Versões do GUT](https://github.com/bitwes/Gut)
