extends RefCounted

# These locations keep the original Sunny Quarter circuit. The other cities use their own road spacing.
const SPOTS := [[.65,7],[-3.3,-1],[3.6,-15],[17,-2.6],[-16,2.7],[33,14],[-33,-16],[-1,33],[2,-33],[23,-35],[-20,35],[-36,16]]
const HEIGHT := [1.38,1.75,1.5,1.6,1.8,1.45,1.6,1.6,1.5,1.7,1.6,1.55]
const Ride = preload("res://src/world/Ride.gd")
var world
var m:
	get: return world.mission
var pads := []
var stage := ""
var required_member := -1
var budget_truck: Node3D

func start(mode: String) -> void:
	stage = mode
	if world.rides.mounted():
		world.rides.leave()
	world.crew.set_outfit(false)
	var positions: Array = SPOTS
	match mode:
		"stars":
			m.show_task("点亮十二颗星靶","{shoot}或 {fire} 发射彩弹，{lock} 转向目标，{aim}放大",12)
		"snipe":
			world.crew.select(1)
			required_member = 1
			if m.key=="m05":
				m.show_task("小绿  ·  点亮预算车上的印章","{lock} 对准金星再按 {fire}，打偏就会改线",2)
				var prop := Ride.vehicle("convoy")
				budget_truck = prop
				world.add_child(prop)
				prop.position = m.point([1,-16])
				prop.rotation.y = PI*.5
				m.entities.append(prop)
				positions = [[-.46,-14.5],[2.32,-14.5]]
			else:
				m.show_task("小绿  ·  精准点亮标记","回到中央街道，按 {lock} 定位下一个目标",4)
				positions = [[-3.3,-15],[.4,-5],[2.1,14],[16,.86]]
		"rally":
			m.show_task("小桃  ·  点亮路口的星星","按 {lock} 转向金星，{shoot}或 {fire} 发射彩弹",3)
			positions = [[.38,5],[-2.2,-2],[2.4,-7]]
			required_member = 0
	for i in positions.size():
		var p: Vector3 = m.point(positions[i])
		p.y = HEIGHT[i] if mode=="stars" else (2.31 if mode=="snipe" else 1.63)
		var token: Node3D = world.effects.star_target(p,m.GOLD)
		var id: int = world.app.catalog.contract.stars[i]
		var item := {"at":p,"height":p.y,"node":token,"pad":id,"r":.69,"color":m.GOLD,"name":"星靶 "+str(id),"action":"star"}
		pads.append(item)
		m.pins.append(item)
	if mode!="stars":
		world.focus_on(pads[0].at)

func nearest() -> Vector3:
	var d := INF
	var at := Vector3.INF
	var pos: Vector3 = m.where()
	for item in pads:
		var gap := pos.distance_to(item.at)
		if not world.zone.wall(pos+Vector3.UP,item.at).is_empty() or not world.zone.wall(world.fight.origin(),item.at).is_empty():
			gap += 90
		if gap<d:
			at = item.at
			d = gap
	return at

func clear() -> void:
	pads.clear()
	budget_truck = null
	required_member = -1

func available() -> Array:
	return pads.duplicate()

func pop(target: Dictionary) -> void:
	if not target in pads:
		return
	if required_member>=0 and required_member!=world.crew.selected:
		world.notice("请按 "+("{hero%d}"%(required_member+1))+" 切换到"+world.crew.members[required_member].data.name,1.5)
		return
	world.sfx("star")
	world.fight.streak_gain()
	world.effects.burst(target.at,m.GOLD,14)
	world.effects.wave(target.at,1.34,m.TEAL,.3,true)
	pads.erase(target)
	m.remove_pin(target)
	m.count += 1
	if stage=="stars":
		m.completed_targets.append({"value":target.pad})
	if pads.is_empty():
		if is_instance_valid(budget_truck):
			m.drop_budget(budget_truck,3)
		if stage=="stars":
			world.highlight("broadcast")
			m.records.append({"name":"星靶用时（秒）","score":ceili(m.time)})
		m.complete()
	elif stage=="rally":
		required_member = 1 if m.count==1 else 3
		var title: String = world.crew.members[required_member].data.name
		m.instruction = title+"  ·  接力点亮星星"
		m.detail = "按 "+("{hero%d}"%(required_member+1))+" 切换到"+title+"，再按 {lock} 转向，{fire} 命中"
		world.notice("轮到"+title+"了！按 "+("{hero%d}"%(required_member+1))+" 换人",2.4)

func update(_dt: float) -> void:
	if required_member>=0 and world.crew.selected!=required_member:
		m.hint = ("{hero%d}"%(required_member+1))+"   换到"+world.crew.members[required_member].data.name
	for target in pads:
		var node: Node3D = target.node
		node.position.y = target.height+sin(m.time*2.35+target.pad)*.11
		target.at = node.position
		var dir: Vector3 = world.camera.position-node.position
		if dir.length()>.02:
			node.look_at(world.camera.position,Vector3.UP if absf(dir.normalized().y)<.997 else Vector3.RIGHT)
		var hot: bool = world.fight.focus.get("pad",-1)==target.pad
		node.get_child(2).material_override.albedo_color = m.TEAL if hot else m.GOLD
