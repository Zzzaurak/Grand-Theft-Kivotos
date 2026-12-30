class_name GetStudioMessage
extends "res://src/api/ArcadeRequest.gd"

var save_id: String

func _init(p_save_id: String) -> void:
	save_id = p_save_id

func payload() -> Dictionary:
	return {
		"saveId": box(save_id)
	}
