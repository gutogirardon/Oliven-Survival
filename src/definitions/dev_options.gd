class_name DevOptions
extends Resource
## Atalhos de teste. Ligue e desligue em data/config/dev_options.tres.
## Desligue todos antes de publicar o jogo.

## Mostra no portal o botão que leva direto à luta com o boss.
@export var boss_shortcut: bool = false
## Multiplica a chance de itens e cartas caírem. 1 = normal; 10 é bom para testar.
@export_range(0.0, 100.0) var loot_multiplier: float = 1.0
