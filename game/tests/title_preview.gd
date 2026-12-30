extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	var scene = preload("res://src/world/Backdrop.gd").new()
	root.add_child(scene)
	var hud := CanvasLayer.new()
	root.add_child(hud)
	var title := preload("res://src/ui/Title.gd").new()
	title.app = {"backdrop":scene,"keys":preload("res://src/input/Bindings.gd").new()}
	hud.add_child(title)
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[-1])
	quit(0)
