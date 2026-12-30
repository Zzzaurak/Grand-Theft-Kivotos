extends Node3D
# F01 uses the existing south portico of ABYDOS BANK, in world coordinates.
const Models = preload("res://src/world/Models.gd")
const DOOR := Vector3(-23,.065,-12.35)
const GOLD := Color("ffc146")
const NIGHT := Color("142744")
const REVEAL_SECONDS := 2.15
var mission
var world
var team := Node3D.new()
var paper_bag := Node3D.new()
var masks := Node3D.new()
var hinge := Node3D.new()
var wheel := Node3D.new()
var posing := false
var opening := false
var drops: Array[Dictionary] = []
var extras: Array[Node3D] = []
var shiroko: Node3D
var hifumi: Node3D

func setup(owner_mission) -> void:
	mission = owner_mission
	world = mission.world
	add_child(team)
	shiroko = _student("Shiroko",-1.62)
	hifumi = _student("Hifumi",0)
	_student("Serika",1.62)
	team.position = Vector3(-6,.06,1)
	team.rotation.y = .31
	_headgear(hifumi,paper_bag)
	_headgear(shiroko,masks)
	draw_bag(paper_bag)
	_mask()
	_vault()

func _student(asset: String, offset: float) -> Node3D:
	var actor := Models.character(asset,1.54)
	team.add_child(actor)
	actor.position.x = offset
	actor.rotation.y = -offset*.12
	Models.idle(actor,["Formation_Idle","Normal_Idle","Cafe_Idle"])
	Models.blob(actor,.42)
	return actor

func _headgear(actor: Node3D, item: Node3D) -> void:
	for skeleton in actor.find_children("*","Skeleton3D",true,false):
		var idx: int = skeleton.find_bone("Bip001 Head")
		if idx<0:
			continue
		var socket := BoneAttachment3D.new()
		skeleton.add_child(socket)
		socket.bone_idx = idx
		socket.add_child(item)
		# In both supplied rigs X points up and Y points out of the face.
		item.basis = Basis(Vector3.BACK,Vector3.RIGHT,Vector3.UP)
		item.hide()
		return

static func draw_bag(prop: Node3D, flat := true) -> void:
	var kraft := Color("e7b676")
	Models.box(prop,Vector3(0,.063,.036),Vector3(.575,.525,.545),kraft,flat)
	Models.box(prop,Vector3(0,-.178,.036),Vector3(.586,.048,.554),Color("b47548"),flat)
	for s in [-1,1]:
		var eye := SphereMesh.new()
		eye.radius = .056
		eye.height = .14
		Models.shape(prop,eye,Vector3(.114*s,.034,.307),NIGHT).scale.z = .18
		Models.box(prop,Vector3(.269*s,.061,.312),Vector3(.012,.52,.012),Color("fcd598"),flat)
	Models.box(prop,Vector3(0,-.075,.312),Vector3(.064,.014,.01),NIGHT,true)
	_sign(prop,"F",Vector3(0,.216,.314),.0026,NIGHT)

func _mask() -> void:
	var aqua := Color("13b7b2")
	for s in [-1,1]:
		var center := Vector3(.065*s,.072,.163)
		var rim := world.effects.ring(masks,center,.062,aqua,.24) as Node3D
		rim.rotation = Vector3(PI/2,s*.29,0)
		var lens := CylinderMesh.new()
		lens.height = .007
		lens.top_radius = .052
		lens.bottom_radius = .052
		Models.shape(masks,lens,center,Color("305886a0")).rotation = rim.rotation
		Models.box(masks,Vector3(.143*s,.072,.099),Vector3(.09,.027,.024),aqua,true).rotation.y = s*1.08
	Models.box(masks,Vector3(0,.072,.176),Vector3(.036,.019,.023),aqua,true)
	Models.box(masks,Vector3(0,.002,.149),Vector3(.182,.064,.028),NIGHT,true)
	Models.box(masks,Vector3(0,.023,.164),Vector3(.185,.012,.01),aqua,true)

static func _sign(parent: Node3D, text: String, pos: Vector3, pixel: float, tint: Color) -> void:
	var label := Label3D.new()
	parent.add_child(label)
	label.text = text
	label.position = pos
	label.font = preload("res://assets/fonts/KivotosUI-Black.otf")
	label.font_size = 64
	label.pixel_size = pixel
	label.modulate = tint
	label.outline_size = 0

func _vault() -> void:
	var frame := StaticBody3D.new()
	add_child(frame)
	frame.position = DOOR
	# The vault projects beyond the bank's original footprint. Let both
	# the camera boom and the player capsule see its outer face.
	var block := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4.52,3.47,1.45)
	block.shape = box
	block.position = Vector3(0,1.71,-.33)
	frame.add_child(block)
	Models.box(frame,Vector3(0,1.71,-.54),Vector3(4.5,3.45,1.02),NIGHT)
	Models.box(frame,Vector3(0,3.11,.06),Vector3(4.19,.53,.16),GOLD,true)
	_sign(frame,"BLACK MARKET  /  金库",Vector3(0,3.11,.151),.0056,NIGHT)
	for i in 4:
		for j in 3:
			Models.box(frame,Vector3((i-1.5)*.79,.53+j*.76,.02),Vector3(.73,.63,.12),GOLD,true)
			Models.box(frame,Vector3((i-1.5)*.79,.53+j*.76,.10),Vector3(.29,.09,.06),NIGHT,true)
	frame.add_child(hinge)
	hinge.position = Vector3(-1.84,1.38,.2)
	Models.box(hinge,Vector3.RIGHT*1.84,Vector3(3.74,2.66,.22),Color("4875a6"))
	hinge.add_child(wheel)
	wheel.position = Vector3(1.84,0,.18)
	world.effects.ring(wheel,Vector3.ZERO,1.12,Color("82ffdf"),.072).rotation.x = PI/2
	world.effects.ring(wheel,Vector3(0,0,.11),.69,GOLD,.15).rotation.x = PI/2
	for j in 3:
		Models.box(wheel,Vector3(0,0,.11),Vector3(1.53,.086,.12),GOLD,true).rotation.z = j*PI/3
	Models.box(wheel,Vector3(0,0,.19),Vector3(.39,.39,.22),NIGHT).rotation.z = PI/4

func mask_up() -> void:
	posing = true
	world.release_inputs()
	world.crew.body.hide()
	# Hide only passers-by in front of the camera for the short group portrait.
	for person in world.crowd.walkers:
		var point := team.to_local(person.node.global_position)
		if person.node.visible and absf(point.x)<3.0 and point.z>-.8 and point.z<3.5:
			extras.append(person.node)
			person.node.hide()
	paper_bag.show()
	masks.show()
	var rest := paper_bag.position
	paper_bag.position += paper_bag.basis.y*.4
	paper_bag.create_tween().tween_property(paper_bag,"position",rest,.38).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	world.sfx("switch")
	closeup()

func open_vault() -> void:
	opening = true
	mission.transition = REVEAL_SECONDS
	world.release_inputs()
	team.position = DOOR+Vector3(5.2,0,1.71)
	team.rotation.y = -.82
	world.toast_time = 0
	world.sfx("switch")
	var turn := create_tween()
	turn.tween_property(wheel,"rotation:z",TAU,.32)
	turn.tween_property(hinge,"rotation:y",-1.87,.47).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	closeup()

func _scatter() -> void:
	world.sfx("cannon")
	world.effects.wave(DOOR+Vector3.UP,4.1,GOLD,.65,true)
	for offset in [Vector3(-5,0,5.2),Vector3(0,0,9),Vector3(6,0,6)]:
		var end: Vector3 = world.zone.safe_point(DOOR+offset,1.56)
		var piece: Node3D = world.effects.budget_case(DOOR+Vector3(0,1.4,.7),end)
		drops.append({"at":end,"piece":piece})

func filming() -> bool:
	return posing or opening

func closeup() -> void:
	if opening:
		var elapsed: float = REVEAL_SECONDS-mission.transition
		var dolly := smoothstep(.18,1.68,elapsed)
		if elapsed>=.62 and drops.is_empty():
			_scatter()
		var from := DOOR+Vector3(2.6-3.4*dolly,2.4+3.3*dolly,6.4+9.5*dolly)
		world.camera.look_at_from_position(from,DOOR+Vector3(0,1.67,3.2*dolly))
		return
	var target := team.to_global(Vector3(0,1.0,0))
	var progress := clampf(1-mission.transition/1.65,0,1)
	var eye := team.to_global(Vector3(-.32+.6*progress,1.38,3.08-.38*progress))
	world.camera.look_at_from_position(eye,target)

func stage(step: String) -> void:
	match step:
		"mask":
			mission.show_task("带上头套，集合蒙面泳装团","靠近日富美，按 {use} 把纸袋交给她")
			mission.pin(team.position,"交出纸袋",mission.TEAL,1.77)
			world.focus_on(team.position+Vector3.UP)
		"vault":
			posing = false
			world.crew.body.show()
			for walker in extras:
				walker.show()
			extras.clear()
			mission.show_task("打开黑市银行金库","走到银行门前按 {use}，记住彩灯的顺序")
			mission.pin(DOOR+Vector3.BACK*2.42,"打开金库",GOLD,1.63)
		"collect":
			opening = false
			hinge.create_tween().tween_property(hinge,"rotation:y",-PI,.36)
			mission.show_task("抢走三个钱箱","靠近钱箱自动装包，按 {lock} 找最近的一箱",3)
			for i in drops.size():
				var pin: Dictionary = mission.pin(drops[i].at,"钱箱 "+str(i+1),GOLD,1.5)
				pin.piece = drops[i].piece
				mission.entities.append(pin.piece)
			drops.clear()
		"wave":
			world.sfx("siren")
		"escape":
			team.hide()
