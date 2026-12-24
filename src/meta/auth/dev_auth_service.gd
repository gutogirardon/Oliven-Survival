class_name DevAuthService
extends AuthService
## Conta fixa para testes. Substituir antes de qualquer publicação.

const ACCOUNT_ID: String = "00000000-0000-4000-8000-000000000001"
const ACCOUNT_NAME: String = "Dev"


func sign_in() -> AccountData:
	return AccountData.new(ACCOUNT_ID, ACCOUNT_NAME)
