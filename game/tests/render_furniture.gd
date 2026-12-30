extends SceneTree
# Bake actual idle-pose bounds as the GLB bind pose can be offset by the parent bones.
const Models = preload("res://src/world/Models.gd")
const DEST = "res://assets/items"
const BOUNDS = "res://data/prop_bounds.json"
var bounds := {}
var stage: SubViewport
var camera: Camera3D

func _initialize():
	call_deferred("run")

func capture(asset: String, number: int) -> void:
	var model: Node3D = load("res://assets/props/"+asset+".glb").instantiate()
	stage.add_child(model)
	Models.decorate_materials(model,asset)
	var ap := Models.animation(model)
	Models.pose_furniture(ap,asset)
	if ap and ap.is_playing():
		ap.advance(.085)
		ap.pause()
	stage.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var box := AABB()
	for mesh in model.find_children("*","MeshInstance3D",true,false):
		var raw: Mesh = mesh.mesh
		if mesh.skin and mesh.get_node_or_null(mesh.skeleton) is Skeleton3D:
			var baked = mesh.bake_mesh_from_current_skeleton_pose()
			if baked:
				raw = baked
		var b: AABB = mesh.global_transform*raw.get_aabb()
		if b.size.length()>.016:
			box = b if box.size==Vector3.ZERO else box.merge(b)
	assert(box.size.length()>.001)
	bounds[asset] = [box.position.x,box.position.y,box.position.z,box.size.x,box.size.y,box.size.z]
	var span := box.size[box.size.max_axis_index()]
	camera.size = span*1.35
	camera.position = box.get_center()+Vector3(1.43,1.31,2.52)*span
	camera.look_at(box.get_center())
	stage.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var rendered = stage.get_texture().get_image()
	rendered.convert(Image.FORMAT_RGBA8)
	rendered.fix_alpha_edges()
	rendered.save_png(DEST+"/%03d.png"%number)
	model.queue_free()
	await process_frame

func run():
	if DisplayServer.get_name()=="headless":
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DEST))
	if FileAccess.file_exists(BOUNDS):
		bounds = JSON.parse_string(FileAccess.get_file_as_string(BOUNDS))
	stage = SubViewport.new()
	root.add_child(stage)
	stage.size = Vector2i(250,250)
	stage.transparent_bg = true
	stage.own_world_3d = true
	stage.msaa_3d = Viewport.MSAA_4X
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.environment = Environment.new()
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("edf3ff")
	camera.environment.ambient_light_energy = .58
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28,-20,0)
	sun.light_energy = .23
	stage.add_child(sun)
	stage.add_child(camera)
	await process_frame
	var props: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/props.json"))
	for i in props.size():
		var id: String = props[i]
		if bounds.has(id) and FileAccess.file_exists(DEST+"/%03d.png"%(i+1)) and "--force" not in OS.get_cmdline_user_args():
			continue
		await capture(id,i+1)
		print(i+1," ",id)
		if i%10==0 or i==props.size()-1:
			var f := FileAccess.open(BOUNDS,FileAccess.WRITE)
			f.store_string(JSON.stringify(bounds,"\t"))
			f.close()
	quit(0)
