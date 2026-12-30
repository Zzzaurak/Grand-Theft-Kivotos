class_name FitLiveryMessage
extends "res://src/api/ArcadeRequest.gd"

var stamp: Dictionary
var vehicle: String
var livery: String
var purchase: bool

func _init(p_stamp: Dictionary, p_vehicle: String, p_livery: String, p_purchase: bool) -> void:
	stamp = p_stamp
	vehicle = p_vehicle
	livery = p_livery
	purchase = p_purchase

func payload() -> Dictionary:
	return {"stamp":stamp,"vehicle":vehicle,"livery":livery,"purchase":purchase}
