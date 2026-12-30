extends SubViewport
const Models = preload("res://src/world/Models.gd")
var camera := Camera3D.new()
var actor: Node3D
var actor_id := ""
var side := 1
var time := 0.0
var player: AnimationPlayer

func _ready() -> void:
	size = Vector2i(695,728)
	transparent_bg = true
	own_world_3d = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.environment = Environment.new()
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_energy = .85 if RenderingServer.get_current_rendering_method()=="mobile" else .66
	camera.environment.ambient_light_color = Color("edf6ff")
	camera.position = Vector3(0,.84,3.8)
	camera.look_at_from_position(Vector3(0,.84,3.8),Vector3(0,.59,0))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-26,-21,0)
	sun.light_energy = .35 if RenderingServer.get_current_rendering_method()=="mobile" else .22
	add_child(sun)
	add_child(camera)

func pose(id: String, sign_x: int) -> void:
	time = 0.0
	side = sign_x
	if id==actor_id:
		return
	actor_id = id
	if actor:
		actor.hide()
		actor.queue_free()
	actor = Models.character(id,1.0)
	add_child(actor)
	var options := ["Cafe_Idle","Formation_Idle","Normal_Idle","Normal_Idle_01","Idle"]
	if id in ["Momoi","Midori","Aru","Maki","Kei","Yuuka","Neru"]:
		options = ["Victory_End","Formation_Idle","Cafe_Idle","Normal_Idle"]
	player = Models.idle(actor,options)
	if player:
		player.seek(.43,true)
	var pivot := Vector3(0,.64,0)
	for rig in actor.find_children("*","Skeleton3D",true,false):
		var bone: int = rig.find_bone("Bip001 Head")
		if bone>=0:
			pivot = rig.global_transform*rig.get_bone_global_pose(bone).origin
			break
	camera.size = 1.24
	pivot.y -= .105
	if id=="Malkuth (Raid)":
		camera.size = 2.26
		pivot = Vector3(0,.78,0)
	camera.position = pivot+Vector3(0,.24,3.52)
	camera.look_at(pivot)
	actor.rotation.y = side*.26

func _process(dt: float) -> void:
	if actor:
		time += dt
		actor.rotation.y = side*(.24+.093*sin(time*1.52))
		actor.position.y = sin(time*2.7)*.008
