class_name ChangePasswordMessage
extends "res://src/api/ArcadeRequest.gd"

var current_password: String
var new_password: String

func _init(current: String, replacement: String) -> void:
	current_password = current
	new_password = replacement

func payload() -> Dictionary:
	return {"currentPassword":current_password,"newPassword":new_password}
