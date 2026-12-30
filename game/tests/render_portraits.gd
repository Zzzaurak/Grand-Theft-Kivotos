extends SceneTree
# Offline art pass. Render the player's own GLBs into transparent portrait textures.
const Models = preload("res://src/world/Models.gd")
const DEST = "res://assets/portraits"
var portraits: SubViewport
var camera: Camera3D

func _initialize():
	call_deferred("run")

func capture(asset: String) -> Image:
	var model := Models.character(asset, 1)
	portraits.add_child(model)
	var poses := ["Cafe_Idle","Formation_Idle","Normal_Idle","Normal_Idle_01","Idle"]
	if asset=="Yuzu (Maid)":
		# Cafe_Idle hides her in a carton. Her unboxed pose faces the camera.
		poses = ["ST_Formation_Idle","Formation_Idle"]
	elif asset in ["Shiroko","Momoi","Midori"]:
		poses = ["Formation_Idle","Normal_Idle"]
	var ap := Models.idle(model,poses)
	if ap:
		ap.seek(.88 if asset == "Momoi" else .18,true)
		ap.pause()
	var pivot := Vector3(0,.70,0)
	for rig in model.find_children("*","Skeleton3D",true,false):
		var idx: int = rig.find_bone("Bip001 Head")
		if idx >= 0:
			pivot = rig.global_transform * rig.get_bone_global_pose(idx).origin + Vector3(0,.08,0)
			break
	camera.size = 0.81
	camera.position = pivot + Vector3(0,.17,3)
	camera.look_at(pivot)
	portraits.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var rendered = portraits.get_texture().get_image()
	rendered.convert(Image.FORMAT_RGBA8)
	rendered.fix_alpha_edges()
	model.queue_free()
	await process_frame
	return rendered

func run():
	if DisplayServer.get_name() == "headless":
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DEST))
	portraits = SubViewport.new()
	root.add_child(portraits)
	portraits.size = Vector2i(320,320)
	portraits.transparent_bg = true
	portraits.own_world_3d = true
	portraits.msaa_3d = Viewport.MSAA_4X
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.environment = Environment.new()
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("edf3ff")
	camera.environment.ambient_light_energy = .64
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28,-20,0)
	sun.light_energy = .21
	portraits.add_child(sun)
	portraits.add_child(camera)
	await process_frame
	var files = DirAccess.get_files_at("res://assets/actors")
	var atlas := Image.create_empty(8*128,8*128,false,Image.FORMAT_RGBA8)
	atlas.fill(Color("8bb5cc"))
	var count := 0
	for file in files:
		if file.ends_with(".glb"):
			var id = file.trim_suffix(".glb")
			var dest := DEST + "/" + str(id) + ".png"
			var image: Image
			var args := OS.get_cmdline_user_args()
			if FileAccess.file_exists(dest) and "--force" not in args and ("--actor="+id) not in args:
				image = Image.new()
				image.load_png_from_buffer(FileAccess.get_file_as_bytes(dest))
			else:
				image = await capture(id)
				image.save_png(dest)
			image.resize(128,128,Image.INTERPOLATE_LANCZOS)
			atlas.blend_rect(image,Rect2i(0,0,128,128),Vector2i(count%8, floori(count/8.0))*128)
			print(count," ",id)
			count += 1
	atlas.save_png(OS.get_cmdline_user_args()[-1])
	quit(0)
