class_name SetAssistsMessage
extends "res://src/api/ArcadeRequest.gd"

var invulnerable: bool
var oneShot: bool

func _init(p_invulnerable: bool, p_oneShot: bool) -> void:
	invulnerable = p_invulnerable
	oneShot = p_oneShot

func payload() -> Dictionary:
	return {"invulnerable": invulnerable, "oneShot": oneShot}
