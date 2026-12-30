extends SceneTree
const District = preload("res://src/world/District.gd")
const SkyRig = preload("res://src/world/Sky.gd")
func _initialize():
	call_deferred("run")
func run():
	var headless := DisplayServer.get_name()=="headless"
	var dest := OS.get_cmdline_user_args()[-1] if not headless else ""
	if not headless:
		DirAccess.make_dir_recursive_absolute(dest)
	var atlas = Image.create_empty(2*480,5*270,false,Image.FORMAT_RGBA8)
	var problems := 0
	var zones := District.ZONES + ["club","liner","bridge","arena"]
	for i in zones.size():
		var id = zones[i]
		var district := District.new()
		root.add_child(district)
		district.build(id,[],District.ZONES if id in District.ZONES else [])
		for point in district.layout.points:
			if not district.is_clear(district.point(point),.38):
				print("OCCUPIED ",id," ",point," ",district.point(point))
				problems += 1
		if not headless:
			var camera := Camera3D.new()
			district.add_child(camera)
			var lighting := SkyRig.new()
			lighting.setup(district,camera, [0,0,1,2,0,3,0,2,2,3][i])
			camera.position = Vector3(3.2,2.4,12.76)
			camera.fov = 63
			camera.far = 525
			camera.look_at(Vector3(-16,7,-24))
			if i>=6:
				camera.position = [Vector3(0,4,7),Vector3(0,2.5,35),Vector3(4,3.8,11),Vector3(6,5.5,33)][i-6]
				camera.look_at([Vector3(0,1.3,-4),Vector3(0,1,-1),Vector3(0,6,-59),Vector3(0,4,0)][i-6])
			camera.current = true
			for frame in 10:
				await process_frame
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.save_png(dest+"/"+id+".png")
			img.resize(480,270,Image.INTERPOLATE_LANCZOS)
			img.convert(Image.FORMAT_RGBA8)
			atlas.blit_rect(img,Rect2i(0,0,480,270),Vector2i((i%2)*480,floori(i/2.)*270))
		district.queue_free()
		await process_frame
		print("SET ",id)
	if not headless:
		atlas.save_png(dest+"/overview.png")
	print("STAGE CHECK ",problems)
	quit(problems)
