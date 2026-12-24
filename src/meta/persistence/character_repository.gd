@abstract
class_name CharacterRepository
extends RefCounted
## Contrato de armazenamento de personagens. Quem chama deve usar await:
## a versão com backend será assíncrona.

## Personagens da conta, em ordem de vaga.
@abstract func load_all(account_id: String) -> Array[CharacterData]

@abstract func save(account_id: String, character: CharacterData) -> Error

@abstract func delete(account_id: String, character_id: String) -> Error
