class_name SaveCareerCardMessage
extends "res://src/api/ArcadeRequest.gd"

var hero: String
var badge: String

func _init(selected_hero: String, selected_badge: String) -> void:
	hero = selected_hero
	badge = selected_badge

func payload() -> Dictionary:
	return {"card":{"hero":hero, "badge":null if badge.is_empty() else badge}}
