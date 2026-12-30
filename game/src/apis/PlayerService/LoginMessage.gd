class_name LoginMessage
extends "res://src/api/ArcadeRequest.gd"

var username: String
var password: String
var importGuest: bool

func _init(p_username: String, p_password: String, p_importGuest: bool) -> void:
	username = p_username
	password = p_password
	importGuest = p_importGuest

func payload() -> Dictionary:
	return {"username": username, "password": password, "importGuest": importGuest}
