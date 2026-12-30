extends RefCounted
## An occluded window can continue emitting process_frame without submitting
## a single draw. Do not report those idle ticks as fast rendered frames.
var frames := 0
var offscreen := 0

func _init():
	RenderingServer.frame_post_draw.connect(_presented)

func _presented() -> void:
	frames+=1

func next_frame(tree: SceneTree) -> void:
	var previous := frames
	await tree.process_frame
	if frames==previous:
		RenderingServer.force_draw(false,1./60.)
		offscreen+=1
		if frames==previous:
			printerr("FAIL no frame submitted by the renderer")
			tree.quit(1)
