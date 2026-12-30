extends Node3D
## A local conversation and two furnished promenades beside each turning court.
## They never own a run or grant a reward, including on repeat visits.
const Models := preload("res://src/world/Models.gd")
const SITES := {
	"orbit":["Himari","my_event091_strategytable","my_event23_workbench","63ecff",
		"望远镜的焦点调好啦。看见远处的小亮点了吗？那是优香在加班。"],
	"dunes":["Serika","my_event058_parasolandsunbed","my_poolparty_01_b_parasol","ffb45d",
		"晚班要开始了。白子要是问起，就说我今天真的没空去银行。"],
	"market":["Haruna","my_event087_ramentable","my_event061_market_table","ff7778",
		"让拉面保持最佳温度的办法？把整条街的红灯都改成绿灯。"],
	"garden":["Hasumi","my_event094_sakurabench","my_event067_bandkeyboardset","ff9fc6",
		"风从管子里吹过去，会响起放学铃。再坐一会儿吧，红茶才刚泡好。"],
	"vault":["Eimi","my_event22_locker","my_event076_board","67ffc7",
		"旧机房的空调还在转。柜子里有五个手柄，最小的那个也充满电了。"],
	"relay":["Kotama","my_gamedevdept_01_monitor_02","my_event070_djtable","bfa4ff",
		"嘘，退潮时能接到对岸的信号。听，游戏开发部又在争谁先试玩了。"]
}
const STAND := Vector3(-10.5,.05,-2)
const PLATFORM := Vector3(3.9,.36,6.8)
var host: Node3D
var guest := ""
var line := ""
var prompt := ""
var point := {}
var platforms: Array[Rect2] = []
var props := []
var tint: Color

func build(zone, code: String, road: Dictionary) -> void:
	name = "Visit_"+code
	position = road.at-Vector3.UP*.06
	rotation.y = atan2(road.axis.x,road.axis.z)
	zone.add_child(self)
	var data: Array = SITES[code]
	guest = data[0]
	line = data[4]
	tint = Color(data[3])
	var body := StaticBody3D.new()
	add_child(body)
	for side in [-1,1]:
		for i in 2:
			var base := Vector3(side*14.35,.18,i*18-7)
			platforms.append(Rect2(base.x-PLATFORM.x*.5,base.z-PLATFORM.z*.5,PLATFORM.x,PLATFORM.z))
			var hull := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size = Vector3(PLATFORM.x,2.03,PLATFORM.z)
			hull.shape = shape
			hull.position = Vector3(base.x,1,base.z)
			body.add_child(hull)
			_stage(base,code)
			props.append([data[1+i],base+Vector3.UP*.22,3.3,PI if side==1 else 0.0])
			props.append(["my_cafe_01_b_flowerpot",base+Vector3(side*.61,.22,-2.53),1.31,0.0])
			props.append(["my_event058_lemontree",base+Vector3(side*.52,.22,2.6),1.81,0.0])
	visible = false

static var wood: BoxMesh
static var strip: BoxMesh

static func _unit(edge: bool) -> BoxMesh:
	var block := BoxMesh.new()
	var paint := Models.solid_color(Color.WHITE,edge)
	paint.vertex_color_use_as_albedo=true
	block.material=paint
	return block

func _batch(base: Vector3, cube: BoxMesh, parts: Array) -> void:
	var row := MultiMeshInstance3D.new()
	var boxes := MultiMesh.new()
	boxes.transform_format=MultiMesh.TRANSFORM_3D
	boxes.use_colors=true
	boxes.mesh=cube
	boxes.instance_count=parts.size()
	for i in parts.size():
		var entry: Array=parts[i]
		boxes.set_instance_transform(i,Transform3D(Basis.from_scale(entry[1]),entry[0]))
		boxes.set_instance_color(i,entry[2].srgb_to_linear())
	row.multimesh=boxes
	row.position=base
	if cube==strip:
		row.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(row)

func _stage(base: Vector3,code: String) -> void:
	# Desks and café furniture rest on planks. Keep the district colour on
	# the edge. All boards and brass trim share one instanced draw per stage.
	if DisplayServer.get_name()=="headless": return
	if not wood:
		wood=_unit(false)
		strip=_unit(true)
	var oak := code in ["market","dunes","garden"]
	var stain := Color("b56f50" if oak else "728fa4")
	var grain := Color("ce8960" if oak else "89a4b9")
	const BOARDS := 12
	var deck := [[Vector3.ZERO,PLATFORM,Color("30445d")]]
	var brass := []
	for i in BOARDS:
		var center := Vector3((i+.5-BOARDS*.5)*PLATFORM.x/BOARDS,.187,0)
		deck.append([center,Vector3(PLATFORM.x/BOARDS-.015,.066,PLATFORM.z),stain if i%3 else grain])
	for s in [-1.,1.]:
		brass.append([Vector3(s*1.958,.105,0),Vector3(.022,.046,6.8),tint])
		brass.append([Vector3(0,.105,s*3.408),Vector3(3.92,.046,.022),tint])
		deck.append([Vector3(s*1.91,.182,0),Vector3(.074,.08,6.84),Color("e5bf85")])
	_batch(base,wood,deck)
	_batch(base,strip,brass)

func clear_path(p: Vector3, margin: float) -> bool:
	var rel := to_local(p)
	for rect in platforms:
		if rect.grow(margin).has_point(Vector2(rel.x,rel.z)):
			return false
	return true

func detail(near: bool) -> void:
	if visible==near:
		return
	visible = near
	process_mode = Node.PROCESS_MODE_INHERIT if near else Node.PROCESS_MODE_DISABLED
	if not near or host:
		return
	for layout in props:
		var prop := Models.prop(layout[0],layout[2],false)
		add_child(prop)
		prop.position = layout[1]
		prop.rotation.y = layout[3]
	host = Models.character(guest)
	add_child(host)
	host.position = STAND
	Models.idle(host)
	Models.blob(host,.42)
	var at := to_global(STAND)
	point = {"at":at,"name":"街角对话","action":"chat","color":tint}
	if not get_parent().scenic:
		preload("res://src/world/Effects.gd").landing(self,STAND,tint,1.04)

func visit(world, dt: float) -> void:
	prompt = ""
	var local := to_local(world.crew.body.position)-STAND
	if local.length_squared()>11*11:
		host.rotation.y = PI*.62
		return
	host.rotation.y = lerp_angle(host.rotation.y,atan2(local.x,local.z),minf(1,dt*5))
	if local.length()>(3.55 if world.rides.mounted() else 2.54):
		return
	if world.rides.mounted() and absf(world.rides.current.speed)>2.2:
		return
	prompt = "{use}  和"+world.app.catalog.names[guest]+"聊聊"
	if world.interact:
		world.interact = false
		world.say([guest,line],4.4)
