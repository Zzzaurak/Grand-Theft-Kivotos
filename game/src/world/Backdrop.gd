extends Node3D

const Models = preload("res://src/world/Models.gd")
const Lighting = preload("res://src/world/Sky.gd")
var city
var camera := Camera3D.new()
var sky := Lighting.new()
var index := 0
var actor: Node3D
var time := 0.0
var applause := 0.0

func _ready() -> void:
	city = preload("res://src/world/District.gd").new()
	add_child(city)
	city.build("sunny")
	add_child(camera)
	sky.setup(self,camera,1)
	sky.set_origin(city.origin)
	sky.set_hour(12.85)
	sky.env.ambient_light_energy = .87 if RenderingServer.get_current_rendering_method()!="gl_compatibility" else .56
	sky.light.light_energy = .41 if RenderingServer.get_current_rendering_method()!="gl_compatibility" else .235
	camera.fov = 44
	camera.far = 2150
	var shadow := Models.blob(self,.79)
	shadow.position += Vector3(.89,.04,1.12)
	preview(0)
	_process(0)
	camera.current = true

func preview(which: int) -> void:
	index = posmod(which,Models.CREW.size())
	if actor:
		actor.free()
	actor = Models.character(Models.CREW[index],2.04)
	add_child(actor)
	actor.position = Vector3(.89,.04,1.12)
	actor.rotation.y = -.21
	var ap := Models.idle(actor,["Cafe_Idle","Formation_Idle","Normal_Idle"] if index in [3,4] else ["Victory_End","Formation_Idle","Normal_Idle"])
	ap.seek(.55+index*.24,true)
	applause = 0

func _process(dt: float) -> void:
	time += dt
	sky.drift(dt)
	city.present(time,sky,camera)
	applause += dt
	if applause > 8.0:
		applause = 0.0
		var ap := Models.animation(actor)
		if ap.has_animation("Victory_Start") and ap.has_animation("Victory_End"):
			Models.play(ap,["Victory_Start"],false,1,.15)
			ap.get_animation("Victory_End").loop_mode = Animation.LOOP_LINEAR
			ap.queue("Victory_End")
	var t := time*.35
	camera.position = Vector3(sin(t)*.14,1.50+cos(t*.7)*.05,4.92+sin(t*.72)*.07)
	camera.look_at(Vector3(0,.935,.06))
