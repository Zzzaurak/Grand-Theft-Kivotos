class_name DecorateMessage
extends "res://src/api/ArcadeRequest.gd"

var stamp: Dictionary
var slot: String
var item: int

func _init(p_stamp: Dictionary, p_slot: String, p_item: int) -> void:
	stamp = p_stamp
	slot = p_slot
	item = p_item

func payload() -> Dictionary:
	return {
		"stamp": stamp,
		"slot": slot,
		"item": box(item) if item > 0 else null
	}
