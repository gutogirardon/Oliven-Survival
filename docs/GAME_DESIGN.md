# Game Design — Arena Survival & Deck Building

> **Alterações aprovadas em 24/12/2026.** Prevalecem sobre o texto original abaixo.
>
> - **Classes (§2, §8.2):** o jogador escolhe Druid, Sorcerer, Paladin, Knight ou Monk ao criar o personagem. A classe define o deck e a arma iniciais e substitui os três decks iniciais.
> - **Deck (§8.1):** mínimo de 12 cartas e máximo de 30. Todo personagem começa com 12.
> - **Partida (§4, §12):** waves geradas aleatoriamente, no máximo 10, no lugar de duração em minutos.
> - **Combate (§5):** todas as habilidades são automáticas, respeitando o intervalo de cada ataque.
> - **Cartas (§7):** o jogador pode quebrar cartas da coleção em troca de algo.
> - **Contas (§2, §14.1):** conta fixa durante os testes; login e cadastro ficam para depois.
> - **Plataformas (§16):** Android, iOS, desktop e web. Tela sempre em paisagem.
>
> **Progressão permanente (aprovada depois; prevalece sobre as linhas acima).**
>
> - **Nível:** só existe o nível permanente do personagem (até 100). A partida dá experiência a ele.
> - **Cartas (§6, §7):** são drops. Equipadas no deck, valem do início ao fim da partida; não há mais escolha ao subir de nível. Cópias repetidas sobem o nível da carta.
> - **Biblioteca e mercador:** a biblioteca trata só de cartas, que são passivas e só vêm de drops. O mercador só compra e vende equipamentos, sempre simples (comum e incomum).
> - **Deck (§8.1):** 12 espaços, mais 1 a cada 5 níveis, até 20. Sem mínimo além de uma carta.
> - **Equipamentos:** oito espaços (elmo, armadura, luvas, arma, amuleto, botas, anel, cinto), inventário de 30, seis raridades com 1 a 6 atributos.
> - **Conjuntos:** 2 peças dão vida, 3 dão defesa, 4 despertam um poder; um conjunto por masmorra.
> - **Ferreira:** aprimorar (+0 a +10), reciclar, reforjar, encantar e fabricar.
> - **Waves (§4):** dez objetivos. A 5 é sempre miniboss e a 10 é sempre o boss.
> - **Áreas de caça:** doze, do nível 1 ao 120, sem waves nem tempo, com monstros que renascem, andares cada vez mais fortes e acampamento com quests. Cada uma tem sua especialidade de loot. As três últimas abrem pela história.
> - **World bosses:** nove, em dez das doze áreas; despertam depois de um número de abates na área e deixam itens exclusivos. Enfrentados sozinho: o jogo é single player.
> - **Fendas:** abrem-se durante a caça e levam a três minutos com regra própria.
> - **Quests:** história em 7 capítulos e tarefas por área. **Bestiário:** 50, 250, 500, 1.000 e 5.000 abates.
> - **Tutorial:** oferecido ao criar o personagem, com botão de pular em todos os passos; pode ser revisto no menu da vila.
> - **Masmorra:** mais dura que uma área de caça do mesmo nível. Cada wave vencida aumenta a raridade do loot, e as elites aumentam ao longo das waves. Tem nível, escolhido no portal; vencer no nível N libera até o N+3.
>
> Detalhes em `docs/DEVELOPMENT_PLAN.md`.

## 1. Visão geral

Desenvolver um jogo 2D utilizando Godot 4 e GDScript, com perspectiva top-down, combinando elementos de sobrevivência, roguelite e deck building.

O jogador deverá sobreviver dentro de uma arena, derrotando monstros e adquirindo melhorias durante a partida através de um sistema de cartas.

Cada personagem possuirá uma coleção permanente de cartas e poderá montar diferentes decks. A composição do deck determinará quais melhorias, armas e habilidades poderão aparecer durante uma partida.

O objetivo é permitir que os jogadores desenvolvam diferentes estratégias e estilos de jogo, tanto na construção dos decks quanto nas decisões tomadas durante as partidas.

## 2. Contas e personagens

Cada jogador deverá possuir uma conta.

Após realizar o login, o jogador poderá criar um personagem.

Inicialmente, a criação do personagem terá duas etapas:

- Escolher o nome do personagem.
- Selecionar um dos três decks iniciais disponíveis.

Cada deck inicial deverá representar um estilo de jogo diferente.

Exemplos:

- **Warrior:** focado em combate físico, resistência e ataques próximos.
- **Mage:** focado em habilidades mágicas, projéteis e dano em área.
- **Ranger:** focado em ataques à distância, velocidade e mobilidade.

Esses decks não representam classes fixas. O jogador poderá modificar completamente seus decks conforme desbloquear novas cartas.

A arquitetura deverá estar preparada para futuramente suportar múltiplos personagens por conta.

## 3. Movimentação

- Perspectiva 2D top-down.
- Movimentação em oito direções.
- Animações de movimentação e idle.
- Colisão com os limites da arena e obstáculos.
- Câmera acompanhando o personagem.
- Suporte inicial a teclado.
- Arquitetura preparada para controles mobile e gamepad.

## 4. Arena

O jogo acontecerá inicialmente em uma arena pequena e fechada.

Monstros surgirão periodicamente em diferentes posições da arena e se movimentarão em direção ao jogador.

A dificuldade deverá aumentar progressivamente durante a partida, considerando:

- Quantidade de monstros.
- Frequência de aparecimento.
- Resistência dos monstros.
- Velocidade dos monstros.
- Dano causado pelos monstros.
- Aparecimento de monstros especiais e bosses.

Cada arena poderá possuir objetivos, duração, dificuldade e condições de vitória diferentes.

Inicialmente, será desenvolvida apenas uma arena.

## 5. Sistema de combate

O personagem iniciará cada partida com uma arma básica.

O combate será inicialmente automático, permitindo que o jogador concentre sua atenção na movimentação, posicionamento, sobrevivência e escolha de cartas.

O sistema de combate deverá suportar:

- Dano físico.
- Dano mágico.
- Velocidade de ataque.
- Alcance.
- Chance de crítico.
- Dano crítico.
- Vida máxima.
- Regeneração de vida.
- Velocidade de movimento.
- Diferentes armas.
- Habilidades passivas e ativas.
- Projéteis.
- Ataques em área.
- Efeitos temporários.
- Invocações.

Os atributos poderão ser modificados pelas cartas selecionadas durante a partida.

## 6. Sistema de cartas

As cartas representam melhorias, armas, habilidades e modificadores que podem ser adquiridos durante uma partida.

Cada carta deverá possuir uma definição única, contendo informações como:

- Identificador.
- Nome.
- Descrição.
- Imagem ou ícone.
- Categoria.
- Raridade.
- Efeito.
- Regras de escalabilidade.
- Nível máximo durante uma partida, quando aplicável.

### 6.1. Categorias de cartas

Inicialmente, as cartas serão divididas nas seguintes categorias:

**Attribute Cards**

Modificam diretamente os atributos do personagem.

Exemplos:

- Attack Speed.
- Physical Damage.
- Movement Speed.
- Critical Chance.
- Maximum Health.

**Weapon Cards**

Desbloqueiam ou melhoram armas.

Exemplos:

- Sword.
- Bow.
- Fire Staff.
- Throwing Daggers.

**Skill Cards**

Desbloqueiam ou melhoram habilidades.

Exemplos:

- Fireball.
- Lightning Strike.
- Poison Cloud.
- Ice Nova.
- Summon Wolf.

**Modifier Cards**

Modificam o comportamento de armas, ataques ou habilidades.

Exemplos:

- Extra Projectile.
- Projectile Pierce.
- Area Expansion.
- Cooldown Reduction.
- Life Steal.

### 6.2. Raridade das cartas

As cartas poderão possuir diferentes raridades:

- Common.
- Rare.
- Epic.
- Legendary.

A raridade poderá influenciar a dificuldade de aquisição, a complexidade e a natureza dos efeitos das cartas.

As probabilidades de obtenção e aparecimento deverão ser configuráveis.

## 7. Coleção permanente de cartas

Cada personagem possuirá sua própria coleção permanente de cartas.

Ao criar um personagem, todas as cartas pertencentes ao deck inicial selecionado serão adicionadas à sua coleção.

O jogador poderá desbloquear novas cartas através de:

- Vitória em partidas.
- Conclusão de objetivos.
- Derrota de bosses.
- Marcos de progressão.
- Conquistas.
- Desafios.
- Recompensas especiais.

Uma vez desbloqueada, a carta pertencerá permanentemente ao personagem.

O jogador não perderá cartas ao morrer ou perder uma partida.

Uma mesma carta desbloqueada poderá ser utilizada em diferentes decks do personagem, sem ser consumida.

## 8. Sistema de decks

Cada personagem poderá possuir múltiplos decks personalizados.

Antes de iniciar uma partida, o jogador deverá selecionar qual deck deseja utilizar.

Somente as cartas presentes no deck selecionado poderão aparecer como opções de melhoria durante aquela partida.

### 8.1. Regras dos decks

- Cada deck deverá possuir um limite máximo de cartas.
- Inicialmente, utilizar um limite de 20 cartas por deck.
- O limite deverá ser configurável.
- O jogador poderá criar, editar, renomear e excluir decks.
- O jogador poderá adicionar e remover cartas livremente fora das partidas.
- Somente cartas desbloqueadas pelo personagem poderão ser adicionadas.
- Inicialmente, cada carta poderá ocupar apenas uma posição dentro de um mesmo deck.
- Uma carta poderá estar presente em múltiplos decks simultaneamente.
- O deck não poderá ser modificado durante uma partida.
- O deck deverá possuir um número mínimo de três cartas elegíveis para iniciar uma partida.

O sistema deverá permitir que o jogador crie decks especializados em diferentes estratégias.

Exemplos:

- Deck focado em dano crítico.
- Deck focado em velocidade de ataque.
- Deck focado em invocações.
- Deck focado em dano em área.
- Deck focado em sobrevivência.
- Deck focado em efeitos de veneno.

### 8.2. Decks iniciais

Ao criar um personagem, o jogador deverá escolher um dos três decks iniciais disponíveis.

Cada deck deverá possuir uma combinação equilibrada de cartas, permitindo que o jogador tenha uma experiência funcional desde sua primeira partida.

Os decks iniciais poderão ser modificados posteriormente.

## 9. Progressão durante a partida

Cada monstro derrotado concederá uma determinada quantidade de pontos de experiência.

Ao atingir a quantidade necessária de experiência, o jogador subirá de nível.

A cada nível adquirido:

1. A partida será pausada.
2. Três cartas distintas serão selecionadas aleatoriamente entre as cartas elegíveis do deck ativo.
3. As três cartas serão apresentadas ao jogador.
4. O jogador deverá escolher uma delas.
5. O efeito da carta selecionada será aplicado imediatamente.
6. A partida continuará.

As cartas não serão consumidas ou removidas do deck após serem selecionadas.

Uma mesma carta poderá aparecer novamente em futuras escolhas durante a mesma partida.

Caso existam menos de três cartas elegíveis, o sistema deverá apresentar apenas as opções disponíveis.

## 10. Escalabilidade das cartas

Cada carta poderá possuir múltiplos níveis durante uma partida.

Quando uma carta for selecionada pela primeira vez, ela será ativada no nível 1.

Caso seja selecionada novamente durante a mesma partida, seu nível será incrementado e seus efeitos serão recalculados.

Exemplo de escalabilidade:

**Attack Speed**

| Nível | Efeito total |
|---|---|
| 1 | +10% de velocidade de ataque |
| 2 | +20% de velocidade de ataque |
| 3 | +30% de velocidade de ataque |
| 4 | +40% de velocidade de ataque |
| 5 | +50% de velocidade de ataque |

**Fireball**

| Nível | Efeito |
|---|---|
| 1 | Desbloqueia Fireball |
| 2 | Aumenta o dano |
| 3 | Adiciona um projétil |
| 4 | Reduz o cooldown |
| 5 | Adiciona uma explosão em área |

Cada carta deverá possuir suas próprias regras de escalabilidade.

O aumento de nível não precisa representar apenas um incremento numérico. Poderá também modificar o comportamento de uma arma ou habilidade.

Algumas cartas poderão possuir níveis ilimitados, enquanto outras poderão possuir um nível máximo.

Cartas que atingirem seu nível máximo não deverão aparecer novamente durante aquela partida.

### 10.1. Reset das cartas

Todos os níveis adquiridos pelas cartas durante uma partida serão temporários.

Ao finalizar uma partida, independentemente de vitória ou derrota:

- Os níveis temporários das cartas serão resetados.
- Os atributos temporários serão resetados.
- As armas adquiridas durante a partida serão removidas.
- As habilidades adquiridas durante a partida serão removidas.
- O deck permanecerá com sua composição original.
- A coleção permanente de cartas será preservada.
- Novas cartas desbloqueadas como recompensa serão adicionadas à coleção permanente.

O jogador sempre iniciará uma nova partida sem os níveis e melhorias adquiridos nas partidas anteriores.

## 11. Sistema de monstros

Cada tipo de monstro deverá possuir suas próprias características:

- Vida.
- Dano.
- Velocidade de movimento.
- Experiência concedida.
- Comportamento.
- Frequência de aparecimento.
- Tipo de ataque.
- Resistências.

Inicialmente, serão desenvolvidos quatro tipos de monstros:

- **Common:** monstro básico.
- **Runner:** monstro rápido com pouca vida.
- **Tank:** monstro lento com muita vida.
- **Ranged:** monstro que realiza ataques à distância.

Futuramente, poderão ser adicionados monstros especiais, elites e bosses.

## 12. Sistema de partidas

Cada partida será uma experiência independente.

Antes de iniciar uma partida, o jogador deverá:

1. Selecionar seu personagem.
2. Selecionar uma arena.
3. Selecionar um deck.
4. Iniciar a partida.

Durante a partida, o jogador deverá sobreviver, derrotar monstros, acumular experiência e selecionar cartas para fortalecer seu personagem.

A partida poderá terminar por:

- Morte do personagem.
- Conclusão do objetivo da arena.
- Derrota do boss final.
- Alcance do tempo necessário de sobrevivência.

Inicialmente, a condição de vitória será sobreviver por um período determinado e derrotar o boss final.

A duração e as condições de vitória deverão ser configuráveis.

## 13. Sistema de recompensas

Ao finalizar uma partida, o jogador poderá receber recompensas de acordo com seu desempenho.

Os critérios poderão considerar:

- Tempo de sobrevivência.
- Quantidade de monstros derrotados.
- Nível alcançado.
- Bosses derrotados.
- Objetivos concluídos.
- Marcos atingidos.
- Vitória ou derrota.

As recompensas poderão incluir novas cartas para a coleção permanente do personagem.

Inicialmente, cartas repetidas na coleção não gerarão cópias adicionais. O sistema de recompensas deverá priorizar cartas ainda não desbloqueadas.

Os critérios de desbloqueio deverão ser configuráveis e independentes da implementação das cartas.

## 14. Interface

### 14.1. Menu principal

- Login.
- Cadastro.
- Criação de personagem.
- Seleção de personagem.
- Iniciar partida.
- Coleção de cartas.
- Gerenciamento de decks.
- Estatísticas.
- Configurações.

### 14.2. Coleção de cartas

A interface deverá permitir:

- Visualizar todas as cartas desbloqueadas.
- Visualizar cartas ainda não desbloqueadas.
- Filtrar por categoria.
- Filtrar por raridade.
- Pesquisar cartas pelo nome.
- Visualizar os efeitos e a escalabilidade de cada carta.

### 14.3. Gerenciamento de decks

A interface deverá permitir:

- Criar novos decks.
- Renomear decks.
- Excluir decks.
- Adicionar cartas.
- Remover cartas.
- Visualizar a quantidade de cartas disponíveis.
- Visualizar a quantidade de cartas utilizadas.
- Visualizar os detalhes de cada carta.

### 14.4. Interface durante a partida

- Barra de vida.
- Barra de experiência.
- Nível atual.
- Quantidade de monstros derrotados.
- Tempo de sobrevivência.
- Armas adquiridas.
- Habilidades adquiridas.
- Cartas selecionadas e seus respectivos níveis.

### 14.5. Seleção de cartas

Ao subir de nível, uma interface deverá apresentar três cartas lado a lado.

Cada carta deverá apresentar:

- Nome.
- Imagem.
- Raridade.
- Descrição.
- Nível atual.
- Próximo nível.
- Benefício que será aplicado ao selecioná-la.

O jogador deverá conseguir identificar claramente a diferença entre adquirir uma nova carta e melhorar uma carta já adquirida durante a partida.

### 14.6. Resultado da partida

Ao finalizar uma partida, apresentar:

- Vitória ou derrota.
- Tempo de sobrevivência.
- Monstros derrotados.
- Nível alcançado.
- Dano causado.
- Cartas utilizadas.
- Níveis finais das cartas.
- Novas cartas desbloqueadas.
- Marcos e conquistas atingidos.

## 15. Persistência de dados

O sistema deverá persistir permanentemente:

- Contas.
- Personagens.
- Coleções de cartas.
- Decks personalizados.
- Histórico de partidas.
- Estatísticas.
- Conquistas.
- Marcos de progressão.

Os dados temporários de uma partida deverão ser mantidos separadamente dos dados permanentes do personagem.

A arquitetura deverá permitir que autenticação e persistência sejam integradas a um backend posteriormente, sem exigir alterações significativas na lógica do jogo.

## 16. Arquitetura e requisitos técnicos

- Utilizar Godot 4 e GDScript com tipagem estática.
- Priorizar composição e componentes reutilizáveis.
- Utilizar Signals para comunicação entre sistemas.
- Utilizar Godot Resources para definir cartas, armas, habilidades, monstros e arenas.
- Adotar uma arquitetura orientada a dados.
- Evitar valores de balanceamento diretamente no código.
- Separar lógica de negócio, estado da partida e interface.
- Separar dados permanentes dos dados temporários.
- Implementar sistemas independentes e reutilizáveis.
- Utilizar object pooling para monstros, projéteis e efeitos quando necessário.
- Preparar a arquitetura para desktop e dispositivos mobile.
- Validar a compatibilidade das APIs com a versão instalada do Godot.
- Implementar testes automatizados para os sistemas de cartas, decks, atributos e progressão.

### 16.1. Separação das entidades relacionadas às cartas

A arquitetura deverá distinguir claramente quatro conceitos:

**CardDefinition**

Representa a definição original de uma carta, incluindo seus atributos, efeitos, categoria, raridade e regras de escalabilidade.

**CardCollection**

Representa as cartas permanentemente desbloqueadas pelo personagem.

**Deck**

Representa uma seleção de cartas da coleção do personagem que poderão aparecer durante uma partida.

**RunCardState**

Representa o estado temporário de uma carta durante uma partida, incluindo seu nível atual e efeitos aplicados.

O estado temporário de uma carta nunca deverá modificar sua definição original ou sua representação permanente na coleção.

## 17. Escopo inicial — MVP

A primeira versão jogável deverá possuir:

- Sistema básico de contas.
- Criação de personagem.
- Três decks iniciais.
- Coleção permanente de cartas.
- Gerenciamento de múltiplos decks.
- Uma arena.
- Movimentação em oito direções.
- Combate automático.
- Quatro tipos de monstros.
- Um boss.
- Sistema de experiência e níveis.
- Seleção aleatória de três cartas do deck.
- Escalabilidade temporária das cartas.
- Aproximadamente 30 cartas diferentes.
- Sistema de vitória e derrota.
- Desbloqueio permanente de novas cartas.
- Persistência de dados.
- Interface básica de gerenciamento de decks.

O desenvolvimento deverá acontecer incrementalmente, priorizando inicialmente o ciclo principal de gameplay.

Não implementar sistemas complexos de multiplayer, comércio entre jogadores, monetização ou ranking competitivo nesta primeira versão.

O objetivo inicial é validar se o combate, a construção de decks, a escolha de cartas e a progressão permanente proporcionam uma experiência divertida e com alta rejogabilidade.