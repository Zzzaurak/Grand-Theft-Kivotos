class_name CollectTapeMessage
extends "res://src/api/ArcadeRequest.gd"

var stamp: Dictionary
var tape: int

func _init(p_stamp: Dictionary, p_tape: int) -> void:
	stamp = p_stamp
	tape = p_tape

func payload() -> Dictionary:
	return {
		"stamp": stamp,
		"tape": box(tape)
	}
