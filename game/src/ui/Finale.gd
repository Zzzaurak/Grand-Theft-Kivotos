extends SubViewport

const Models = preload("res://src/world/Models.gd")
const SkyRig = preload("res://src/world/Sky.gd")
const GOLD := Color("ffcd32")
const NAVY := Color("171b49")
const MINT := Color("45fadc")
const PINK := Color("ff5084")
var ending := ""
var camera := Camera3D.new()
var sun := SkyRig.new()
var actors := Node3D.new()
var runners := []
var pads := []
var age := 0.0
var cup := Node3D.new()

func _ready() -> void:
	size = Vector2i(992,678)
	own_world_3d = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(camera)
	add_child(actors)
	add_child(cup)
	camera.fov = 40
	var area := "millennium" if ending=="award" else "sunny"
	var city := preload("res://src/world/District.gd").new()
	add_child(city)
	city.build(area)
	sun.setup(city,camera,2 if ending=="chaos" else 0)
	sun.env.ambient_light_energy = .87 if RenderingServer.get_current_rendering_method()!="gl_compatibility" else .66
	sun.light.light_energy = .38 if RenderingServer.get_current_rendering_method()!="gl_compatibility" else .22
	match ending:
		"chaos": _chase()
		"award": _podium()
		"together": _arcade()
	_process(0.0)

func _cast(id: String, x: float, y: float, z: float, action: String, turn := 0.0) -> Node3D:
	var actor := Models.character(id,1.52)
	actors.add_child(actor)
	actor.position = Vector3(x,y+.045,z)
	actor.rotation.y = turn
	var ap := Models.idle(actor,[action,"Cafe_Idle","Formation_Idle","Normal_Idle"])
	if ap and not ap.current_animation.is_empty():
		ap.seek(fmod(absf(x*.39)+.24,ap.current_animation_length),true)
	var shadow := Models.blob(actors,.67)
	shadow.position += Vector3(x,y,z)
	return actor

func _sign(text: String, spot: Vector3, size_px: float, color: Color) -> void:
	var stamp := Label3D.new()
	stamp.text = text
	stamp.position = spot
	stamp.font = preload("res://assets/fonts/KivotosUI-Black.otf")
	stamp.font_size = 110
	stamp.outline_size = 0
	stamp.pixel_size = size_px/110.0
	stamp.modulate = color
	actors.add_child(stamp)

func _chase() -> void:
	var order := ["Momoi","Yuuka","Midori","Noa","Yuzu","Arisu","Kei"]
	for i in order.size():
		var p: Vector2 = [Vector2(-.37,1),Vector2(.94,-.6),Vector2(-1.65,-1.7),Vector2(2.31,-3),
			Vector2(-.39,-4.55),Vector2(1.05,-5.17),Vector2(-2.97,-4)][i]
		var runner := _cast(order[i],p.x,0,p.y,"Move_Ing")
		runners.append({"actor":runner,"start":p})
		Models.animation(runner).speed_scale = 1.15+i*.053

func _podium() -> void:
	for i in 3:
		Models.box(actors,Vector3(0,.15+i*.28,-1.9),Vector3(8-i*1.6,.29,3.8-i*1.17),[NAVY,GOLD,Color("2773ec")][i])
	Models.box(actors,Vector3(0,1.82,-3.9),Vector3(7.5,3.64,.2),NAVY)
	for side in [-1,1]:
		Models.box(actors,Vector3(3.62*side,1.82,-3.74),Vector3(.1,3.64,.2),GOLD,true)
	_sign("MILLENNIUM    GAME    AWARDS",Vector3(0,3.19,-3.72),.389,GOLD)
	_sign("★     ★     ★",Vector3(0,2.77,-3.72),.235,MINT)
	_cast("Yuzu",0,.85,-1.94,"Victory_End")
	_cast("Momoi",-1.27,.57,-1.05,"Victory_End",.24)
	_cast("Midori",1.33,.57,-1.05,"Victory_End",-.23)
	_cast("Arisu",-2.5,.28,-.48,"Cafe_Idle",.31)
	_cast("Kei",2.5,.28,-.48,"Cafe_Idle",-.31)
	for ring in [[.12,.32,.32,NAVY],[.07,.27,.34,GOLD],[.37,.11,.08,GOLD],[.32,.353,.108,GOLD],[.08,.38,.38,Color("fff7a4")]]:
		var mesh := CylinderMesh.new()
		mesh.height = ring[0]
		mesh.top_radius = ring[1]
		mesh.bottom_radius = ring[2]
		Models.shape(cup,mesh,Vector3(0,cup.get_meta("base",0.0)+mesh.height*.5,0),ring[3],false)
		cup.set_meta("base",cup.get_meta("base",0.0)+mesh.height)
	for sign_x in [-1,1]:
		var torus := TorusMesh.new()
		torus.inner_radius = .104
		torus.outer_radius = .155
		Models.shape(cup,torus,Vector3(.304*sign_x,.69,0),GOLD).rotation.x = PI/2

func _pad(color: Color) -> void:
	var pad := Node3D.new()
	actors.add_child(pad)
	pads.append(pad)
	Models.box(pad,Vector3.ZERO,Vector3(.67,.31,.14),color)
	for i in [-1,1]:
		var round_end := CylinderMesh.new()
		round_end.height = .14
		round_end.top_radius = .181
		round_end.bottom_radius = .181
		Models.shape(pad,round_end,Vector3(.315*i,-.023,0),color,false).rotation.x = PI/2
	for d in [Vector3(.225,.071,.036),Vector3(.071,.219,.036)]:
		Models.box(pad,Vector3(-.278,.01,.079),d,NAVY)
	for i in 4:
		var dot := CylinderMesh.new()
		dot.top_radius = .038
		dot.bottom_radius = .038
		dot.height = .038
		var point := Vector3(.289+cos(i*PI*.5)*.084,sin(i*PI*.5)*.084,.079)
		Models.shape(pad,dot,point,[GOLD,NAVY,NAVY,Color.WHITE][i]).rotation.x = PI/2
	Models.box(pad,Vector3(0,.014,.079),Vector3(.095,.046,.023),NAVY)

func _arcade() -> void:
	for i in [-1,1]:
		Models.box(actors,Vector3(3.37*i,1.6,-2.62),Vector3(.23,3.2,.23),PINK)
	Models.box(actors,Vector3(0,2.83,-2.62),Vector3(7.24,.94,.33),NAVY)
	Models.box(actors,Vector3(0,2.35,-2.62),Vector3(7.28,.074,.34),MINT,true)
	_sign("PLAY!",Vector3(0,2.83,-2.41),.848,GOLD)
	for side in [-1,1]:
		_sign("///",Vector3(side*2.35,2.85,-2.4),.604,PINK)
	for i in 8:
		_cast(["Aru","Shiroko","Yuuka","Kanna","Noa","Maki","Rio","Utaha"][i],(i-3.5)*.99,0,-3.19-absf(i-3.5)*.18,"Cafe_Idle",(.5-i/7.0)*.62)
	for i in 3:
		_cast(["Momoi","Yuzu","Midori"][i],(i-1)*1.86,0,-.8,"Victory_End" if i!=1 else "Cafe_Idle",(.5-i*.5)*.43)
	_cast("Arisu",-.706,0,.98,"Cafe_Idle",.11)
	_cast("Kei",.706,0,.98,"Cafe_Idle",-.11)
	_pad(MINT)
	_pad(PINK)

func _process(dt: float) -> void:
	age += dt
	var t := age
	match ending:
		"chaos":
			var z := -36.0+t*3.1
			actors.position.z = z
			for i in runners.size():
				var runner: Dictionary = runners[i]
				runner.actor.position.x = runner.start.x+.16*sin(2*t+i)
				runner.actor.position.z = runner.start.y+.226*sin(1.4*t+i*.82)
			camera.position = Vector3(.97*cos(t*.62),1.24+.12*sin(t),z+4.49+.43*sin(t*.71))
			camera.look_at(Vector3(-.21,1.06,z+.05))
		"award":
			cup.position = Vector3(0,.35+.056*sin(2.98*t),.15)
			cup.rotation.y = .48*sin(t*1.3)
			camera.position = Vector3(sin(t*.39)*1.43,1.848+.14*cos(t),5.41+.36*cos(t*.81))
			camera.look_at(Vector3(0,1.55,-1.38))
		"together":
			var take := smoothstep(13.5,17.0,age)
			camera.position = Vector3(.76*sin(t*.64)*(1.0-take),1.693+.14*sin(t*.73),5.31+.46*cos(t*.83)*(1-take)-take*1.14)
			camera.look_at(Vector3(0,1.31-.37*take,-.31+1.82*take))
			for i in 2:
				var side := 2*i-1
				var pad: Node3D = pads[i]
				pad.position = Vector3((.656-.118*take)*side,.652+.043*sin(t*2.8+i*2)+take*.253,1.53+take*.28)
				pad.rotation = Vector3(-.35,-side*.19,side*.11+.065*sin(t*1.75+i))
