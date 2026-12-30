extends SubViewport
# Two live 3D stages. The game on the LCD keeps running during the dolly;
# it freezes when the real Yuuka opens the club door.
const Models = preload("res://src/world/Models.gd")
const SkyRig = preload("res://src/world/Sky.gd")
const SLAM := 1.51
const LENGTH := 3.62
const NIGHT := Color("182440")
const LILAC := Color("647ba9")
const PINK := Color("ff537e")
const MINT := Color("53efd1")
const YELLOW := Color("ffd659")

class GameHUD extends "res://src/ui/Paper.gd":
	var halted := false
	func _draw() -> void:
		slant(Rect2(23,28,246,40),GOLD,9)
		middle("M14    /    中央审计塔",Rect2(25,28,239,40),20,INK,heavy)
		panel(Rect2(299,23,364,67),Color("152745ed"),9)
		middle("优香   /   最终审计",Rect2(310,23,342,44),21,WHITE,heavy)
		slant(Rect2(319,68,321,9),FADE,3)
		slant(Rect2(319,68,129,9),PINK,3)
		for i in 5:
			star(Vector2(735+i*42,48),16,GOLD)
		for i in 5:
			var tile := Rect2(313+i*68,457,57,61)
			panel(tile,Models.PALETTE[i],8,3,INK)
			photo(Models.CREW[i],tile.grow(-3))
		if halted:
			panel(Rect2(0,0,960,540),Color("121d4e44"))
			slant(Rect2(313,219,354,92),GOLD,22)
			middle("PAUSE",Rect2(313,219,354,92),56,INK,latin)
		else:
			for i in 4:
				draw_arc(Vector2(480,272),21,PI*i*.5+.27,PI*i*.5+1.27,10,WHITE,3,true)

var room := Node3D.new()
var camera := Camera3D.new()
var door := Node3D.new()
var visitor: Node3D
var visitor_player: AnimationPlayer
var screen := SubViewport.new()
var game_hud := GameHUD.new()
var room_light := OmniLight3D.new()
var arrived := false

func _ready() -> void:
	size = Vector2i(1280,720)
	own_world_3d = true
	msaa_3d = Viewport.MSAA_2X
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(room)
	room.add_child(camera)
	camera.current = true
	camera.fov = 44
	var rig := SkyRig.new()
	rig.setup(room,camera,0)
	rig.env.ambient_light_color = Color("dde3ff")
	rig.env.fog_enabled = false
	rig.env.ambient_light_energy = .84
	rig.light.light_energy = .48
	rig.light.rotation_degrees = Vector3(-48,-21,0)
	_game()
	_room()
	_desk()
	visitor = Models.character("Yuuka",1.86)
	room.add_child(visitor)
	visitor_player = Models.idle(visitor,["Move_Ing","Cafe_Walk","Formation_Idle"])
	Models.blob(visitor,.45,.38)
	frame(0,false)

func _game() -> void:
	screen.size = Vector2i(960,540)
	screen.msaa_3d = Viewport.MSAA_2X
	screen.own_world_3d = true
	screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(screen)
	var set3d := Node3D.new()
	screen.add_child(set3d)
	var eye := Camera3D.new()
	set3d.add_child(eye)
	var sky := SkyRig.new()
	sky.setup(set3d,eye,3)
	sky.set_detail(false)
	sky.env.ambient_light_energy = .89
	set3d.add_child(preload("res://src/world/District.gd").scenery("millennium"))
	var boss := Models.character("Yuuka",2.97)
	set3d.add_child(boss)
	boss.position = Vector3(0,.08,1.2)
	boss.rotation.y = -.08
	var poses := Models.idle(boss,["Formation_Idle","Normal_Idle"])
	poses.seek(.57,true)
	_disguise(boss)
	Models.blob(boss,.56)
	var hero := Models.character("Momoi")
	set3d.add_child(hero)
	hero.position = Vector3(-1.54,.04,5.38)
	hero.rotation.y = PI-.3
	Models.idle(hero,["Normal_Attack_Ing"])
	Models.blob(hero,.5)
	eye.position = Vector3(0,2.05,9.6)
	eye.fov = 34
	eye.look_at(Vector3(0,1.53,1.2))
	eye.current = true
	screen.add_child(game_hud)

func _disguise(boss: Node3D) -> void:
	# Only the in-game double wears the sunglasses and gold calculator
	# described by the first line. The visitor uses the untouched materials.
	var skeleton := boss.find_child("Skeleton3D",true,false) as Skeleton3D
	var head := BoneAttachment3D.new()
	skeleton.add_child(head)
	head.bone_name = "Bip001 Head"
	Models.box(head,Vector3(.097,.17,0),Vector3(.014,.018,.075),YELLOW,true)
	for side in [-1,1]:
		var lens := Models.box(head,Vector3(.086,.167,side*.071),Vector3(.078,.016,.125),Color("13162c"),true)
		lens.rotation.x = side*.21
		Models.box(lens,Vector3(.035,.0,0),Vector3(.008,.019,.135),YELLOW,true)
		Models.box(lens,Vector3(.012,.009,.026),Vector3(.009,.002,.038),Color("7293b0"),true)
	for calc: MeshInstance3D in boss.find_children("Yuuka_Original_Calculator*","MeshInstance3D",true,false):
		var mat := ShaderMaterial.new()
		mat.shader = Shader.new()
		mat.shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D keys : source_color;
void fragment() {
	vec3 sample_color = texture(keys,UV).rgb;
	ALBEDO = mix(vec3(1.,.51,.038),vec3(.25,.092,.004),smoothstep(.033,.64,sample_color.b));
}"""
		mat.set_shader_parameter("keys",calc.get_active_material(0).albedo_texture)
		calc.material_override = mat

func _room() -> void:
	Models.box(room,Vector3(0,-.11,0),Vector3(16,.2,14),Color("7d91b0"))
	for i in range(-6,7):
		Models.box(room,Vector3(i,.001,0),Vector3(.013,.009,12),LILAC)
		Models.box(room,Vector3(0,.002,i),Vector3(15,.009,.013),LILAC)
	for wall in [[-2.88,9.8],[6.34,4.74]]:
		Models.box(room,Vector3(wall[0],2.3,-2.56),Vector3(wall[1],4.6,.24),Color("3b527c"))
		Models.box(room,Vector3(wall[0],.42,-2.415),Vector3(wall[1],.85,.09),NIGHT)
		Models.box(room,Vector3(wall[0],.85,-2.345),Vector3(wall[1],.045,.05),MINT,true)
	Models.box(room,Vector3(3,3.92,-2.55),Vector3(2.2,2,.3),Color("3b527c"))
	Models.box(room,Vector3(3,2,-6.3),Vector3(10,6,.17),Color("ffecba"),true)
	Models.box(room,Vector3(3,.94,-6.13),Vector3(10,.21,.12),Color("f3b67d"))
	for i in 4:
		var x := 2.06+i*.89
		Models.box(room,Vector3(x,2.17,-6.13),Vector3(.81,1.69,.13),Color("80b9e4"),true)
		Models.box(room,Vector3(x,1.98,-6.05),Vector3(.82,.05,.12),Color("fff4d2"),true)
	Models.box(room,Vector3(3,.33,-6.0),Vector3(10,.65,.17),Color("ae826c"))
	for x in [1.99,4.01]:
		Models.box(room,Vector3(x,1.49,-2.36),Vector3(.13,3.02,.36),Color("f4f1ef"))
	Models.box(room,Vector3(3,2.98,-2.36),Vector3(2.18,.13,.36),Color("f4f1ef"))
	room.add_child(door)
	door.position = Vector3(3.95,0,-2.36)
	Models.box(door,Vector3(-.95,1.47,0),Vector3(1.91,2.94,.11),Color("7d93be"))
	Models.box(door,Vector3(-.95,1.94,.06),Vector3(1.51,1.21,.06),NIGHT)
	Models.box(door,Vector3(-.95,1.94,.1),Vector3(1.39,1.09,.046),Color("a5def6"))
	Models.box(door,Vector3(-1.57,1.1,.135),Vector3(.4,.073,.18),YELLOW)
	room.add_child(room_light)
	room_light.position = Vector3(3,1.7,-1.7)
	room_light.light_color = Color("ffce89")
	room_light.omni_range = 5.4
	Models.box(room,Vector3(.02,3.31,-2.32),Vector3(3.32,.59,.11),NIGHT)
	var sign := Label3D.new()
	sign.font = preload("res://assets/fonts/KivotosUI-Black.otf")
	sign.font_size = 96
	sign.pixel_size = .0044
	sign.text = "P L A Y !"
	sign.modulate = YELLOW
	sign.outline_size = 0
	sign.position = Vector3(.02,3.31,-2.21)
	room.add_child(sign)
	for i in 7:
		Models.box(room,Vector3(-.1+i*.26,2.8,-2.26),Vector3(.2,.13,.055),Models.PALETTE[i%5],true)
	Models.box(room,Vector3(1.19,.6,-.96),Vector3(1.7,1.18,1.23),Color("405784"))
	for i in 4:
		Models.box(room,Vector3(1.16,.17+i*.28,-.31),Vector3(1.48,.235,.04),Color("95abc4"))
		Models.box(room,Vector3(1.16,.17+i*.28,-.26),Vector3(.36,.056,.05),NIGHT)
	for i in 6:
		Models.box(room,Vector3(1.11+i*.158,1.48,-.78),Vector3(.125,.61+i%2*.14,.53),Models.PALETTE[i%5])

func _desk() -> void:
	for x in [-1.39,1.39]:
		Models.box(room,Vector3(x,.38,.37),Vector3(.15,.76,1.2),NIGHT)
	Models.box(room,Vector3(0,.753,.42),Vector3(3.42,.146,1.47),Color("ede7db"))
	Models.box(room,Vector3(0,.68,1.15),Vector3(3.42,.047,.067),MINT,true)
	Models.box(room,Vector3(0,.85,0),Vector3(.82,.061,.48),NIGHT)
	Models.box(room,Vector3(0,1.17,-.18),Vector3(.22,.69,.15),NIGHT)
	Models.box(room,Vector3(0,1.78,-.046),Vector3(2.46,1.49,.141),NIGHT)
	Models.box(room,Vector3(0,1.032,.04),Vector3(2.36,.055,.086),LILAC)
	Models.box(room,Vector3(1.05,1.052,.091),Vector3(.13,.02,.022),MINT,true)
	var lcd := QuadMesh.new()
	lcd.size = Vector2(2.28,1.2825)
	var panel := Models.shape(room,lcd,Vector3(0,1.78,.034),Color.WHITE)
	panel.material_override.albedo_texture = screen.get_texture()
	var keyboard := Models.box(room,Vector3(0,.87,.78),Vector3(1.44,.072,.49),NIGHT)
	for row in 4:
		for col in 13:
			var key_color: Color = PINK if row==0 and col==0 else (MINT if col==12 else Color("c2d6fc"))
			Models.box(keyboard,Vector3((col-6)*.104,.048,(row-1.5)*.105),Vector3(.087,.046,.084),key_color)
	for side in [-1,1]:
		Models.box(room,Vector3(side*1.44,1.12,.15),Vector3(.31,.55,.36),NIGHT)
		Models.box(room,Vector3(side*1.44,.92,.344),Vector3(.22,.027,.04),PINK if side>0 else MINT,true)
		var speaker := CylinderMesh.new()
		speaker.top_radius = .12
		speaker.bottom_radius = .12
		speaker.height = .052
		Models.shape(room,speaker,Vector3(side*1.44,1.17,.335),LILAC).rotation.x = PI*.5
	var mouse := Models.shape(room,SphereMesh.new(),Vector3(1.03,.89,.79),Color("49639a"),false)
	mouse.scale = Vector3(.21,.106,.31)

func frame(time: float, shake: bool) -> void:
	var pull := smoothstep(.31,1.55,time)
	var push := smoothstep(1.56,3.49,time)
	if time>=SLAM and not game_hud.halted:
		game_hud.halted = true
		screen.get_child(0).process_mode = Node.PROCESS_MODE_DISABLED
		game_hud.queue_redraw()
	var opening := smoothstep(1.39,1.68,time)
	door.rotation.y = opening*1.51+.078*maxf(0,1-absf(time-1.67)*6.5)
	room_light.light_energy = 1.4*opening
	var entrance := smoothstep(1.52,3.12,time)
	visitor.position = Vector3(3.04-.23*entrance,0,lerpf(-3.61,.82,entrance))
	visitor.rotation.y = -.3-.44*entrance
	if entrance>.93 and not arrived:
		arrived = true
		Models.play(visitor_player,["Formation_Idle","Cafe_Idle"],true,1.0,.16)
	var start := Vector3(0,1.78,1.61)
	camera.position = start.lerp(Vector3(1.57,1.78,4.54),pull)+push*Vector3(.64,.05,-.65)
	var aim := Vector3(1.47*pull+push*.35,1.78-.41*pull,.12)
	if shake:
		var jolt := clampf(1-absf(time-1.56)*4.6,0,1)
		camera.position += Vector3(sin(time*103),cos(time*86),0)*.093*jolt
	camera.look_at(aim)
