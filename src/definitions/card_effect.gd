@abstract
class_name CardEffect
extends Resource
## Parte do que uma carta faz. O efeito depende apenas do nível: nada é acumulado aqui.

## A partir de qual nível da carta vale.
@export_range(1, 20) var from_level: int = 1


## Acrescenta à partida o efeito total deste nível.
@abstract func apply(level: int, output: CardOutput) -> void


## Linhas que explicam o que muda ao passar de level - 1 para level.
@abstract func describe(level: int) -> PackedStringArray


## 0,075 vira "7,5" em português e espanhol e "7.5" em inglês; inteiros saem sem casas.
static func format_number(value: float) -> String:
	var text: String = String.num(snappedf(value, 0.1), 1).trim_suffix(".0")
	return text.replace(".", ",") if GameLanguage.uses_decimal_comma() else text


static func format_change(before: String, after: String) -> String:
	return after if before.is_empty() else "%s → %s" % [before, after]
