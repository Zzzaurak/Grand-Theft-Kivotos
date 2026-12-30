extends RefCounted

const Ride = preload("res://src/world/Ride.gd")
const Models = preload("res://src/world/Models.gd")
const CIRCUIT := [[0,0],[0,-34],[34,-36],[36,-2],[36,34],[1,36],[0,17]]
const ROUTES := {
	"m00":[[0,4],[-1,-10],[0,-24]],
	"m01":[[1,6],[-1,0]],
	"faust":[[-18,0],[-36,0],[-36,-35],[-18,-36],[0,-36],[0,0],[0,34]],
	"m04":[[-2,-36],[-34,-36],[-36,-5],[-10,0]],
	"m05":[[2,0],[2,35],[-29,36]],
	"m07":[[0,-33],[-31,-36],[-36,-2]],
	"m09":[[1,36],[-35,35],[-36,2]],
	"m10":[[1,-12],[0,9],[0,34]],
	"m14":[[0,1],[0,-20],[-2,-34]],
	"m15":[[3,-34],[32,-36],[36,-14]],
	"m16":[[0,3],[-1,-34],[31,-36]],
	"m19":[[-2,1],[-23,0],[-36,-2]],
	"e03":[[1,8],[-1,4],[0,0]],
	"e08":[[0,-32],[30,-36],[36,-13]],
	"escort":[[0,-14],[0,1],[-28,0]]
}
var world
var m:
	get: return world.mission
var mode := ""
var driving := false
var bike := false
var route := []
var stage_time := 0.0
var race_time := 0.0
var current := 0
var start_drift := 0.0
var drifted := 0.0
var ride_kind := ""
var ordered
var traffic: Ride.VehicleModel
var convoy_health := 100.0
var package := []
var velocity := 0.0
var proximity := 0.0
var siren := 0.0
var sensors := []
var exposure := 0.0
var lure: Node3D
var lure_time := 0.0
var saved_gift := 0
var repairing := false
var jump := false
var lift := 0.0
var lift_at := Vector3.ZERO
var rival_driver
var rival: Ride.VehicleModel
var rival_index := 0
var rival_done := false
var launch := Vector3.ZERO
var timer := -1.0

func clear() -> void:
	if mode=="stealth" and m.key=="m10":
		world.fight.cancel()
		world.fight.clear_fog()
		world.fight.chosen = saved_gift
		lure_time = 0
		lure = null
		world.crew.active.crouch = false
	mode = ""
	route.clear()
	sensors.clear()
	ordered = null
	rival = null
	rival_driver = null
	traffic = null
	driving = false
	bike = false
	timer = -1
	jump = false
	current = 0

func _mount(style: String, force_type := false) -> void:
	if not world.rides.mounted() or force_type and world.rides.current.kind!=style:
		world.rides.call_ride(style)
	driving = true

func _face(place: Vector3) -> void:
	var direction: Vector3 = place-m.where()
	if Vector2(direction.x,direction.z).length()>.01:
		world.yaw = atan2(-direction.x,-direction.z)
		world.pitch = -.22 if driving else -.16
		if world.rides.mounted():
			world.rides.current.heading = world.yaw
			world.rides.current.still()
		world.rides.auto_follow = 0

func _route(list: Array, text: String, radius := 3.65) -> void:
	route = list.map(func(p): return m.point(p))
	m.total = route.size()
	current = 0
	launch = m.where()
	_face(route[0])
	_mark(text,radius)

func _mark(text: String, radius: float) -> void:
	var marker: Dictionary = m.pin(route[current],text,m.GOLD if current+1<route.size() else m.TEAL,radius)
	if driving and not mode=="paint":
		var prev: Vector3 = route[current-1] if current>0 else launch
		var move: Vector3 = route[current]-prev
		marker.node.rotation.y = atan2(move.x,move.z)

func _city_route() -> Array:
	if mode=="drive" and m.key=="m22":
		var z: float = minf(-199,m.where().z-21)
		return [[-3,maxf(-304,z)],[2,-331],[0,-365]]
	if mode=="bridge":
		return [[0,-24],[4,-61],[-3,-107],[0,-151],[2,-192]]
	if mode=="circuit":
		if m.key=="m03":
			return [[0,0],[-18,0],[-36,0],[-36,-35],[-18,-36],[0,-36],[0,-5],[0,15]]
		if m.key=="b01":
			return [[-3,6],[1,-10],[0,-32],[20,-36]]
		return [[0,-24],[0,-36],[31,-36],[36,-22],[36,3],[36,34],[15,36],[0,35],[0,15]]
	if mode=="race":
		if m.key=="cycle":
			return [[0,-8],[0,-35],[-35,-36],[-36,-4],[-34,36],[0,35]]
		if m.key=="m04":
			return [[1,-6],[0,-29],[1,-36],[29,-36],[36,-29],[36,0],[4,0],[0,-17]]
		return CIRCUIT
	return ROUTES.get(m.key,[[0,0],[0,-27]])

func start(step: String) -> void:
	mode = step
	stage_time = 0
	ride_kind = "bike" if m.key in ["cycle","m03","faust"] else "light"
	repairing = false
	drifted = 0
	exposure = 0
	siren = 0
	velocity = 0
	proximity = 0
	race_time = 0
	rival_index = 0
	rival_done = false
	match mode:
		"sprint":
			m.show_task("冲到集合点","{forward} {left} {back} {right} 移动，按住 {sprint} 冲刺，{jump}跳跃")
			_route(_city_route(),"集合",1.82)
		"ride","bike":
			if world.rides.mounted():
				world.rides.leave()
			bike = mode=="bike"
			var p: Vector3 = world.zone.safe_point(m.where()+Vector3(1.7,0,-6),1.92)
			ordered = world.rides.park(ride_kind,p,0)
			m.pin(ordered.position,"上车",m.TEAL,2.1)
			m.show_task("骑上白子的单车" if bike else "驾驶十字军酱","靠近指定载具，按 {ride} 上车")
			_face(ordered.position)
		"drive","bridge","race","circuit":
			var kind := "heavy" if m.key in ["m14","m16","m19","m22"] else ride_kind
			_mount(kind,m.key in ["cycle","m03","m22"])
			if m.key=="m00":
				world.rides.current.position = m.point([0,17])
				world.crew.reset_position(world.rides.current.position)
			var title: String = {"drive":"驾驶战车沿导航线前进","bridge":"通过桥上五个路标","race":"沿赛道通过路标","circuit":"绕银行骑行踩点" if m.key=="m03" else "绕街区热身"}[mode]
			m.show_task(title,"{forward} 加速，{back} 倒车，{left} / {right} 转向，{sprint} 加速，{jump}漂移")
			_route(_city_route(),"通过")
			if mode=="race":
				timer = (127.0 if ride_kind=="bike" else 104.0) if not world.app.options.get("easy",false) else 174.0
				_rival()
			if m.key=="m16":
				world.patrol.set_level(5,true)
			if mode=="bridge":
				world.patrol.set_level(5,true)
				for i in 3:
					var v = world.patrol.spawn("convoy",Vector3(-5 if i%2==0 else 5,.06,-44-i*56),62,false)
					v.frozen = true
		"drift":
			_mount("light",true)
			start_drift = world.rides.current.drifting
			m.show_task("漂移累计 1.5 秒","按住 {forward} 提速，转弯时同时按 {left} 或 {right} 和{jump}",15)
		"paint":
			_mount("light")
			m.show_task("给十字军酱换涂装","驶入车库金圈按 {use}，等候 3 秒")
			_route([[-36,13]],"喷漆",4.1)
		"escape":
			var road: bool = m.key not in ["m10","e08"]
			if m.key=="faust":
				_mount("bike",true)
			elif road:
				_mount("van" if m.key=="escort" else "light")
			var level: int = {"m04":2,"m05":3,"m07":2,"m09":4,"m10":3,"m15":5,"escort":2,"e08":1}.get(m.key,2)
			world.patrol.set_level(level,true)
			m.show_task("穿过撤离点","避开粉色光球，沿着导航线抵达绿色终点")
			_route(_city_route(),"撤离",4.13 if road else 2.12)
			if m.key=="faust":
				m.instruction = "跟白子骑车撤离"
				m.detail = "沿导航线骑到海滨，{forward} 加速，{left} / {right} 转向"
				_rival()
		"escort":
			_escort()
		"stealth":
			_stealth()
		"jump":
			_mount("light",true)
			m.show_task("完成一次温泉飞跃","沿街道加速撞进泉眼，速度至少 30 km/h")
			_route([[0,-24]],"间歇泉",4.45)
			lift_at = route.front()
			for i in 8:
				var p := Vector3.FORWARD.rotated(Vector3.UP,i*TAU/8)*1.8
				var g := Models.box(world,lift_at+p,Vector3(.32,4,.32),Color("8aeafa8c"),true)
				m.entities.append(g)
				var bounce := g.create_tween().set_loops()
				bounce.tween_property(g,"position:y",2.4,.4+randf()*.3)
				bounce.tween_property(g,"position:y",.4,.51)

func board() -> void:
	if not is_instance_valid(ordered):
		world.rides.call_ride(ride_kind)
	elif m.where().distance_to(ordered.position)<5.4:
		world.rides.enter(ordered)
	else:
		world.notice("先走到地标旁边。")

func _rival() -> void:
	rival = Ride.vehicle("bike" if ride_kind=="bike" else "car")
	world.add_child(rival)
	rival.position = world.zone.safe_point(m.where()+Vector3(2.84,0,0))
	m.entities.append(rival)
	rival_driver = Ride.Rider.new()
	rival.add_child(rival_driver)
	rival_driver.setup(ride_kind=="bike")
	rival_driver.dress("Shiroko (Riding)" if ride_kind=="bike" else "Aru")

func _drive_rival(dt: float) -> void:
	if not rival or rival_done or rival_index>=route.size():
		return
	var diff: Vector3 = route[rival_index]-rival.position
	var pace := 6.85 if ride_kind=="bike" else 8.53
	rival_driver.animate(dt,pace)
	rival.follow_route(route[rival_index],dt*pace,minf(dt*8,1))
	if diff.length()<1.25:
		rival_index += 1
		if rival_index>=route.size():
			rival_done = true

func _escort() -> void:
	world.rides.call_ride("van")
	driving = true
	m.show_task("护送芯片货车","跟紧蓝色货车。距离太远会暂停，粉色干扰会削减护盾。",4)
	world.crew.reset_position(m.point([0,24]))
	world.rides.current.position = m.point([0,24])
	world.rides.current.heading = 0
	world.yaw = 0
	convoy_health = 100
	traffic = Ride.vehicle("convoy")
	world.add_child(traffic)
	traffic.position = m.point([0,16])
	traffic.rotation.y = PI
	m.entities.append(traffic)
	package = [[0,1],[0,-34],[-28,-36],[-36,-36]].map(func(p):return m.point(p))
	m.pin(traffic.position,"护送目标",m.BLUE,2.42)
	world.patrol.spawn("JTF Mob",m.point([4,-17]),45,false)
	world.patrol.spawn("JTF Mob",m.point([-21,-34]),45,false)

func _stealth() -> void:
	if world.rides.mounted():
		world.rides.leave()
	world.crew.active.crouch = true
	m.show_task("穿过值班区","{crouch} 蹲行，避开粉色检查圈。暴露满格将改变路线。" if m.quiet() else "{crouch} 蹲行，离开粉色检查圈。步行通过全部绿点。")
	if m.key=="m10":
		saved_gift = world.fight.chosen
		world.fight.chosen = 1
		m.detail = "{gift} 切换彩烟 / 甜甜圈，{throw} 投掷。避开粉色检查圈。"
	var data := [[2,21],[-2,8],[2,-3],[-1,-14]] if world.zone.id=="liner" else [[2,6],[-2,-7],[2,-20],[-1,-31]]
	_route(data,"通行",2.08)
	for i in 3:
		var at: Vector3 = route[i]
		var npc: Node3D = m.add_actor("Yuuka" if m.key=="e10" else ["Asuna","Karin","Akane"][i],at)
		var sensor: Node3D = world.effects.ring(world,at+Vector3.UP*.09,3.55,m.PINK,.043)
		m.entities.append(sensor)
		var ap := Models.idle(npc,["Cafe_Walk","Move_Ing","Formation_Idle"])
		sensors.append({"center":at,"actor":npc,"ring":sensor,"phase":i*2.4,"ap":ap,"distracted":false})

func bait(point: Vector3) -> void:
	if is_instance_valid(lure):
		lure.queue_free()
	lure_time = 6.0
	lure = Node3D.new()
	world.add_child(lure)
	m.entities.append(lure)
	lure.position = point
	world.effects.ring(lure,Vector3.UP*.06,.52,Color("d97b38"),.52)
	world.effects.ring(lure,Vector3.UP*.14,.52,Color("ff8aae"),.49)
	for i in 8:
		var p := Vector3.FORWARD.rotated(Vector3.UP,i*TAU/8)*.38
		Models.box(lure,p+Vector3.UP*.254,Vector3(.12,.041,.05),m.GOLD if i%2 else Color.WHITE,true).rotation.y = i
	for guard in sensors:
		if guard.actor.position.distance_to(point)<11:
			guard.distracted = true
			world.effects.popup(guard.actor.position+Vector3.UP*2,"甜甜圈！",m.GOLD)
	world.notice("诱饵落地  ·  趁值班生离开时通过")

func goal() -> Vector3:
	if mode=="escort" and traffic:
		return traffic.position
	return Vector3.INF

func _tick_scan(dt: float) -> void:
	var seen := false
	var masked: bool = m.key=="m10" and world.fight.obscured(m.where())
	if lure_time>0:
		lure_time = maxf(0,lure_time-dt)
		lure.rotation.y += dt*1.6
		if lure_time==0:
			lure.queue_free()
			lure = null
	for p in sensors:
		var loc: Vector3 = p.center
		loc.x = sin(stage_time*1.23+p.phase)*4.52
		p.distracted = p.distracted and lure_time>0
		if p.distracted:
			loc = lure.position+Vector3.RIGHT.rotated(Vector3.UP,p.phase)*1.1
			loc.y = p.center.y
		var delta: Vector3 = loc-p.actor.position
		p.actor.position = p.actor.position.move_toward(loc,dt*5.7)
		if delta.length_squared()>.0002:
			p.actor.rotation.y = lerp_angle(p.actor.rotation.y,atan2(delta.x,delta.z),minf(dt*9,1))
		if p.ap:
			p.ap.speed_scale = clampf(delta.length()/maxf(.001,dt*2.6),.0,1.8)
		p.ring.position = p.actor.position+Vector3.UP*.09
		var covered: bool = p.distracted or (m.key=="m10" and world.fight.obscured(p.actor.position))
		p.ring.material_override.albedo_color = Color("49fbe3") if covered else m.PINK
		p.ring.scale = Vector3.ONE*(.41 if covered else 1.0)
		if not masked and not covered and m.where().distance_to(p.actor.position)<3.54:
			seen = true
	var quiet: bool = world.crew.active.crouch or world.crew.dress
	exposure = clampf(exposure+dt*((.375 if quiet else .79) if seen else -.57),0,1.0)
	if seen:
		m.hint = "曝光  "+str(roundi(exposure*100))+"%    离开粉色区域"
	elif masked:
		m.hint = "彩烟掩护   %.1f s"%world.fight.fog
	elif lure_time>0:
		m.hint = "甜甜圈诱饵   %.1f s"%lure_time
	if exposure>=1:
		if m.quiet():
			m.divert()
		else:
			world.failed("优香发现你了！蹲下后绕开检查圈再试。")

func _tick_escort(dt: float) -> void:
	var distance := traffic.position.distance_to(m.where())
	if distance<24:
		var dir: Vector3 = package[0]-traffic.position
		traffic.follow_route(package[0],dt*6.37,minf(1,dt*6))
		m.pins[0].at = traffic.position
		m.pins[0].node.position = traffic.position
		if dir.length()<.82:
			package.pop_front()
			m.count += 1
			world.sfx("star")
			if package.is_empty():
				m.complete()
				return
	else:
		m.hint = "货车正在等你   ·   "+str(roundi(distance))+" m"
	var danger := false
	for foe in world.patrol.foes:
		if foe.alive() and foe.position.distance_to(traffic.position)<9:
			danger = true
			break
	if danger:
		convoy_health -= dt*(2 if distance<13 else 6)
	else:
		convoy_health = minf(100,convoy_health+dt*1.4)
	if convoy_health<=0:
		world.failed("货车护盾没电了，下次离它近一点。")

func update(dt: float) -> void:
	stage_time += dt
	if mode in ["ride","bike"]:
		if world.rides.mounted() and world.rides.current.kind==ride_kind:
			m.complete()
		elif not world.rides.mounted() and (not is_instance_valid(ordered) or m.where().distance_to(ordered.position)<5.4):
			m.hint = "{ride}   驾驶"+Ride.INFO[ride_kind][0]
			if world.interact:
				board()
		else:
			m.hint = "靠近地标，按 {ride} 上车"
		return
	if driving and not world.rides.mounted():
		m.hint = "{ride}   上车      {garage}   呼叫载具"
		return
	if mode=="escort":
		_tick_escort(dt)
		return
	if mode=="stealth":
		_tick_scan(dt)
		if mode!="stealth" or world.ended:
			return
	if mode=="escape" and m.key=="faust":
		_drive_rival(dt)
	if mode=="race":
		race_time += dt
		timer -= dt
		if timer<=0:
			world.failed("计时结束！入弯前松开加速会更容易转向。")
			return
		_drive_rival(dt)
	if mode=="drift":
		if world.rides.current.drift:
			drifted += dt
			m.count = mini(15,floori(drifted*10))
			m.hint = "DRIFT    %.1f / 1.5 s"%drifted
		if drifted>=1.5:
			world.highlight("driver")
			m.complete()
		return
	if mode=="paint" and repairing:
		if world.rides.repair<=0:
			m.complete()
		return
	if mode=="jump" and jump:
		lift += dt
		if lift>.81 and world.rides.current.is_on_floor():
			world.highlight("driver")
			m.complete()
		return
	if m.pins.is_empty():
		return
	var pin: Dictionary = m.pins[0]
	var dist: float = m.where().distance_to(pin.at)
	if dist>pin.r+(1.35 if driving else .68):
		return
	if mode=="paint":
		m.hint = "{use}   开始喷漆"
		if world.interact:
			repairing = true
			world.rides.repair = 3.0
			world.sfx("ride")
		return
	if mode=="jump":
		if absf(world.rides.current.speed)<8.23:
			m.hint = "先倒车拉开距离，按 {forward} + {sprint} 加速"
		else:
			world.rides.current.velocity.y = 11.5
			world.rides.current.position.y += .18
			jump = true
			lift = 0
			world.sfx("skill")
		return
	world.sfx("star")
	world.effects.burst(pin.at+Vector3.UP, m.GOLD,9)
	m.remove_pin(pin)
	current += 1
	m.count = current
	if mode=="circuit" and m.key=="m03" and current in [2,5]:
		world.effects.popup(m.where()+Vector3.UP*2,"踩点  %d / 2"%(1 if current==2 else 2),m.GOLD)
		world.say(["Shiroko (Riding)","嗯，正门。顺便记一下。" if current==2 else "嗯，后门。两边的空调都很凉。"])
	if current>=route.size():
		if mode=="race":
			m.records.append({"name":"完成赛道（秒）","score":ceili(race_time)})
			if not rival_done:
				world.highlight("driver")
				world.notice("获得第一名！")
		if mode=="stealth":
			world.crew.active.crouch = false
		m.complete()
	else:
		_mark(pin.name,pin.r)
