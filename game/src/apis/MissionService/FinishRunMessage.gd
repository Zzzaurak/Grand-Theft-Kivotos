class_name FinishRunMessage
extends "res://src/api/ArcadeRequest.gd"

var stamp: Dictionary
var run_id: String
var report: Dictionary
var highlights: Array

func _init(p_stamp: Dictionary, p_run_id: String, p_report: Dictionary, p_highlights: Array) -> void:
	stamp = p_stamp
	run_id = p_run_id
	report = p_report
	highlights = p_highlights

func payload() -> Dictionary:
	return {
		"stamp": stamp,
		"runId": box(run_id),
		"report": report,
		"highlights": highlights
	}
