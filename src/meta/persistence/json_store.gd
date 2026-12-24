class_name JsonStore
## Grava e lê dicionários em JSON com segurança: escreve em arquivo temporário,
## renomeia e mantém a versão anterior como cópia (.bak).

const SCHEMA_VERSION: int = 1
const BACKUP_SUFFIX: String = ".bak"
const TEMPORARY_SUFFIX: String = ".tmp"


static func write(path: String, data: Dictionary) -> Error:
	var error: Error = DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if error != OK:
		return error
	var payload: String = JSON.stringify(data)
	var envelope: Dictionary = {
		"schema_version": SCHEMA_VERSION,
		"updated_at": int(Time.get_unix_time_from_system()),
		"checksum": payload.sha256_text(),
		# Como texto: o checksum confere exatamente o que foi gravado.
		"payload": payload,
	}
	var temporary: String = path + TEMPORARY_SUFFIX
	var file: FileAccess = FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(envelope))
	file.flush()
	error = file.get_error()
	file.close()
	if error != OK:
		return error
	# Só um arquivo íntegro vira cópia: um corrompido não pode apagar a cópia boa.
	if _read_file(path) != null:
		DirAccess.rename_absolute(path, path + BACKUP_SUFFIX)
	return DirAccess.rename_absolute(temporary, path)


## Dados gravados, ou null se não houver versão íntegra.
static func read(path: String) -> Variant:
	var data: Variant = _read_file(path)
	if data == null:
		data = _read_file(path + BACKUP_SUFFIX)
	return data


static func remove(path: String) -> Error:
	for target: String in [path + TEMPORARY_SUFFIX, path + BACKUP_SUFFIX, path]:
		if FileAccess.file_exists(target):
			var error: Error = DirAccess.remove_absolute(target)
			if error != OK:
				return error
	return OK


static func _read_file(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var parser: JSON = JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK or parser.data is not Dictionary:
		return null
	var envelope: Dictionary = parser.data
	var payload: String = str(envelope.get("payload", ""))
	if payload.sha256_text() != envelope.get("checksum", ""):
		return null
	if int(envelope.get("schema_version", 0)) > SCHEMA_VERSION:
		return null
	if parser.parse(payload) != OK or parser.data is not Dictionary:
		return null
	return parser.data
