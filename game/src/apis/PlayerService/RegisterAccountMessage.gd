class_name RegisterAccountMessage
extends "res://src/api/ArcadeRequest.gd"

var username: String
var password: String

func _init(p_username: String, p_password: String) -> void:
	username = p_username
	password = p_password

func payload() -> Dictionary:
	return {"username": username, "password": password}
