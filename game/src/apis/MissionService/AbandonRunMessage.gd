class_name AbandonRunMessage
extends "res://src/api/ArcadeRequest.gd"

var stamp: Dictionary
var run_id: String

func _init(p_stamp: Dictionary, p_run_id: String) -> void:
	stamp = p_stamp
	run_id = p_run_id

func payload() -> Dictionary:
	return {
		"stamp": stamp,
		"runId": box(run_id)
	}
