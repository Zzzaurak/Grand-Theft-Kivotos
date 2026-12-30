extends Node3D
# The encounter is a local vignette. The mission, quote and settlement
# remain the ones advertised by the player's current board.
const Models = preload("res://src/world/Models.gd")
const Ride = preload("res://src/world/Ride.gd")
const SETS := {
	"e01":["my_event057_fishbox","Haruka","这箱海鲜跑得比外卖还快！快帮忙拦住它！"],
	"e02":["my_hotsprings_01_woodenbathtub","Megu","间歇泉快喷了！谁想来一趟空中温泉？"],
	"e03":["my_event085_giveawaytable","","最后几个草莓圈……别让它们滚进下水道！"],
	"e04":["my_gamecenter_01_p_vendingmachine_01","Kayoko","佳代子，这台机器连我的袖口也吞了！"],
	"e05":["sweeper","Hibiki","扫地车又跑了！小心，它连路牌都想扫走。"],
	"e06":["my_event12_gamemachine","","猜猜看，一枚代币能不能换一百枚？"],
	"e07":["car","","我调好了新颜色，开辆车来试试？"],
	"e08":["my_autumnsports_01_storagebox","JTF Mob","请退到安全线外！补给又空投错地方了！"],
	"e09":["my_event070_djtable","","烟花只为今晚点亮。来比一场吧。"],
	"e10":["my_event065_chairmandesk","Noa","我只想知道，谁把预算表改成了游戏地图？"]
}
var key: String
var guest: String
var lead: Node3D
var partner: Node3D
var display: Node3D
var accent: Node3D
var age := 0.0
var greeted := false
var pulse := 0.0
var world

func build(parent, id: String, at: Vector3) -> void:
	world = parent
	key = id
	position = at
	var data: Array = SETS[key]
	guest = world.app.catalog.story[id].guest
	var local: Vector3 = at-world.zone.offset
	var to_street := Vector3(-local.x,0,0) if absf(local.x)<absf(local.z) else Vector3(0,0,-local.z)
	rotation.y = atan2(to_street.x,to_street.z)
	lead = _cast(guest,-1.12)
	if data[1]:
		partner = _cast(data[1],1.12)
	if key in ["e05","e07"]:
		display = Ride.vehicle(data[0])
		display.scale = Vector3.ONE*.61
	else:
		display = Models.prop(data[0],1.84)
	add_child(display)
	display.position.z = -.92
	display.rotation.y = .48 if key in ["e04","e06"] else 0.0
	accent = Node3D.new()
	add_child(accent)
	match key:
		"e01","e02":
			for i in 6:
				var puff := Models.shape(accent,world.effects.round_mesh,Vector3.ZERO,Color("cefbff86"))
				puff.scale = Vector3.ONE*.18
		"e03":
			for i in 3:
				var donut: MeshInstance3D = world.effects.ring(accent,Vector3.ZERO,.21,Color("ff8ba2"),.54)
				donut.rotation.x = PI*.38
		"e04","e06":
			var token: MeshInstance3D = world.effects.ring(accent,Vector3.UP*.5,.24,Color("ffd752"),.57)
			token.rotation.x = PI*.5
		"e10":
			world.effects.ring(accent,Vector3.UP*.04,1.24,Color("ff779d"),.045)

func _cast(who: String, x: float) -> Node3D:
	var actor := Models.character(who)
	add_child(actor)
	actor.position = Vector3(x,0,.06)
	actor.rotation.y = -signf(x)*.88
	Models.idle(actor,["Cafe_Idle","Formation_Idle","Normal_Idle"])
	Models.blob(actor,.46)
	return actor

func _greet() -> void:
	greeted = true
	world.say([guest,SETS[key][2]],3.1)
	var ap := Models.animation(lead)
	if ap and ap.has_animation("Cafe_Reaction") and ap.has_animation("Cafe_Idle"):
		Models.play(ap,["Cafe_Reaction"],false)
		ap.queue("Cafe_Idle")
	world.effects.wave(position+Vector3.UP*.09,1.84,Color("ff86c1"))

func visit(dt: float, player: Vector3) -> void:
	var gap := position.distance_to(player)
	visible = gap<42
	if not visible:
		return
	age += dt
	pulse -= dt
	if gap<11 and not greeted and world.radio_time<=0:
		_greet()
	var local := to_local(player)
	var look := local-lead.position if gap<8 else Vector3(1,0,-.36)
	lead.rotation.y = lerp_angle(lead.rotation.y,atan2(look.x,look.z),minf(dt*5,1))
	if partner:
		partner.rotation.y = -1.22+.29*sin(age*2)
	match key:
		"e01","e02":
			var height := 1.12 if key=="e01" else .68
			for i in accent.get_child_count():
				var u := fposmod(.67*age+i/6.0,1)
				var puff := accent.get_child(i) as Node3D
				puff.position = Vector3(.38*sin(i*27+u*2),height+u*1.46,-.87+.29*cos(i+u*2))
				puff.scale = Vector3.ONE*maxf(.001,.48*sin(PI*u))
			if key=="e01":
				display.rotation.z = sin(age*11)*.05
			elif pulse<=0:
				pulse = 1.6
				world.effects.wave(display.global_position+Vector3.UP*.67,.66,Color("6ce9ff"))
		"e03":
			for i in accent.get_child_count():
				var donut := accent.get_child(i) as Node3D
				donut.position = Vector3((i-1)*.55,.29+absf(sin(age*4+i))*.64,.52)
				donut.rotation.y += dt*2.1
		"e04","e06":
			display.rotation.z = .044*sin(age*25)*maxf(0,sin(age*3))
			accent.position.y = .38+.33*cos(age*4)
			accent.rotation.y += dt*3.6
		"e05":
			display.rotation.y = PI+.69*sin(age*2.3)
			display.position.x = .71*sin(age*2.3)
			display.roll(dt*2.46)
		"e07":
			display.rotation.y = age*.68
			display.apply_finish(["sakura","lagoon","voltage","midnight"][int(age/2)%4])
		"e08":
			display.position.y = 2.6*pow(maxf(0,1-fmod(age,3.0)*1.2),2)
		"e09":
			if pulse<=0:
				pulse = .89
				var color := Models.PALETTE[int(age)%5] as Color
				world.effects.burst(position+Vector3(sin(age*4),3.6,0),color,10,1.32)
		"e10":
			accent.position.x = 1.52*sin(age*1.4)
