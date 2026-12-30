class_name InvestDevelopmentMessage
extends "res://src/api/ArcadeRequest.gd"

var stamp: Dictionary
var track: String

func _init(p_stamp: Dictionary, p_track: String) -> void:
	stamp = p_stamp
	track = p_track

func payload() -> Dictionary:
	return {
		"stamp": stamp,
		"track": track
	}
