extends Node
## Autoload. Troca de telas e botão voltar do Android.

signal back_requested


func _ready() -> void:
	get_tree().quit_on_go_back = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		back_requested.emit()


func go_to(scene_path: String) -> void:
	var error: Error = get_tree().change_scene_to_file(scene_path)
	if error != OK:
		push_error("Falha ao abrir %s: %s" % [scene_path, error_string(error)])
