class_name AccountData
extends RefCounted

var id: String
var display_name: String


func _init(p_id: String, p_display_name: String) -> void:
	id = p_id
	display_name = p_display_name
