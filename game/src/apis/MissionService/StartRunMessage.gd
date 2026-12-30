class_name StartRunMessage
extends "res://src/api/ArcadeRequest.gd"

var stamp: Dictionary
var choice: Dictionary
var version: int

func _init(p_stamp: Dictionary, p_choice: Dictionary, p_version: int) -> void:
	stamp = p_stamp
	choice = p_choice
	version = p_version

func payload() -> Dictionary:
	return {
		"stamp": stamp,
		"choice": choice,
		"version": box(version)
	}
