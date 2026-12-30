extends "res://src/ui/Paper.gd"

func _draw() -> void:
	if not app or not app.busy:
		return
	panel(Rect2(0,0,1440,810),Color("0c1932a8"))
	panel(Rect2(491,348,458,114),INK,17,3,WHITE)
	var angle := fposmod(elapsed*5,TAU)
	draw_arc(Vector2(547,405),20,angle,angle+4.8,29,TEAL,6,true)
	label(app.status,599,414,23,WHITE,320)
