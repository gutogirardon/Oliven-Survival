@abstract
class_name AuthService
extends RefCounted
## Contrato de autenticação. Quem chama deve usar await: a versão remota será assíncrona.

@abstract func sign_in() -> AccountData
