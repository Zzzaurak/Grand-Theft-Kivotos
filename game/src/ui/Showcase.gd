extends SubViewport
const Models = preload("res://src/world/Models.gd")
const Ride = preload("res://src/world/Ride.gd")
var camera := Camera3D.new()
var product: Node3D
var last_id := ""
var angle := 0.0
var rotating := true
var variant := ""

func _ready() -> void:
	size = Vector2i(700,500)
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.47
	camera.environment = Environment.new()
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_energy = .82 if RenderingServer.get_current_rendering_method()=="mobile" else .59
	camera.environment.ambient_light_color = Color("edf6ff")
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-39,-38,0)
	light.light_energy = .36 if RenderingServer.get_current_rendering_method()=="mobile" else .24
	add_child(light)
	add_child(camera)
	camera.position = Vector3(3.2,3.8,5.3)
	camera.look_at(Vector3(0,.82,0))

func exhibit(asset: String, kind := "furniture") -> void:
	if asset==last_id:
		return
	last_id = asset
	if product:
		product.hide()
		product.queue_free()
	variant = kind
	angle = -.39
	if kind=="ride":
		product = Ride.vehicle(asset)
		camera.size = 4.77 if asset!="bike" else 1.81
		camera.position = Vector3(4.05,3.35,6.2)
		camera.look_at(Vector3(0,.88 if asset!="bike" else .42,0))
	else:
		product = Models.prop(asset,2.38)
		var data: Array = Models.posed_bounds.get(asset,[0,0,0,2,2,2])
		var max_span: float = maxf(data[3],maxf(data[4],data[5]))
		camera.look_at(Vector3(0,1.19*data[4]/maxf(max_span,.01),0))
	add_child(product)
	_process(0)

func _process(dt: float) -> void:
	if product:
		if rotating:
			angle += dt*.35
		product.rotation.y = angle
