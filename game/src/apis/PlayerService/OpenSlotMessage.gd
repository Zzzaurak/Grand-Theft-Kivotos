class_name OpenSlotMessage
extends "res://src/api/ArcadeRequest.gd"

var slot: int

func _init(p_slot: int) -> void:
	slot = p_slot

func payload() -> Dictionary:
	return {
		"slot": box(slot)
	}
