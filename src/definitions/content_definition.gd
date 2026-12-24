class_name ContentDefinition
extends Resource
## Base de todo conteúdo definido em .tres. Somente leitura em tempo de jogo.

## Identificador estável, usado nos saves. Nunca muda depois de publicado.
@export var id: StringName = &""
@export var name_key: StringName = &""
@export var description_key: StringName = &""
