extends RefCounted

const Models = preload("res://src/world/Models.gd")
const TeamVolley = preload("res://src/play/TeamVolley.gd")
const LEADS := {"front":0,"air":1,"link":2}
const NAMES := {"front":"前线","air":"高台","link":"机房"}
const ANCHORS := {"front":[-12,9],"air":[12,9],"link":[0,-6]}
var world
var m:
	get: return world.mission
var lane := ""
var waves := []
var stage := ""
var cooldown := 0.0
var next_wave := 0.0
var remaining := 0
var defense := 100.0
var defense_location := Vector3.ZERO
var boss
var beacon
var pulses := 0
var finale := {}
var volley: TeamVolley
var last_delay := 0.0
var evaded := 0
var moving := false
var installation: Node3D
var last_link := 0.0

func start(code: String) -> void:
	stage = code
	waves = []
	cooldown = 0
	next_wave = 0
	remaining = 0
	pulses = 0
	evaded = 0
	boss = null
	var keys: Array = []
	if world.crew.dress:
		world.crew.set_outfit(false)
	var controls := "按 {lock} 转向对手，{shoot}或 {fire} 连发，{skill} 使用技能"
	match stage:
		"wave":
			match m.key:
				"faust": waves = [["Haruka","Kayoko"],["Mutsuki","Aru"]]
				"m01": waves = [["Kirino","Fubuki"],["JTF Mob","Kirino","Fubuki"]]
				"m10": waves = [["Asuna","Akane"],["Karin","Akane","Asuna"]]
				"m11": waves = [["Neru","Akane"],["Toki (Battle)","Asuna"]]
				"m14": waves = [["Neru","Toki (Battle)"],["mech","Akane","Karin"]]
				"e09": waves = [["patrol","JTF Mob"],["light","patrol","JTF Mob"]]
				_: waves = [["JTF Mob","JTF Mob","Haruna"]]
			_waves("击退便利屋 68" if m.key=="faust" else "赢下街头表演赛",controls)
		"duel","boss":
			var id: String = {"m00":"heli","m02":"Aru","m10":"Karin","m12":"Miyako","m14":"Yuuka",
				"b04":"Shiroko","secret":"mech" if code=="boss" else "Shiroko Terror (Boss)","e05":"light"}.get(m.key,"Kanna")
			var hp: int = {"m00":112,"m02":188,"m10":335,"m12":235,"m14":540,"secret":480 if code=="boss" else 725,"e05":225}.get(m.key,258)
			if m.key=="m00":
				world.patrol.set_level(3,true)
				world.crew.select(3)
				controls = "按 {lock} 对准天空，再按 {skill} 发动爱丽丝的光束"
			if m.key=="m14":
				world.patrol.set_level(3,true)
			if m.key=="secret" and code=="duel":
				world.patrol.reset()
			boss = _spawn(id,0,1,hp,true)
			m.show_task("击退"+boss.title,controls)
			_look_at(boss.center())
		"defend":
			waves = [["Miyu","Moe"],["Saki","Miyako"]] if m.key=="m12" else [["patrol","JTF Mob"],["mech","JTF Mob"]]
			_defend()
		"chase":
			if m.key=="e05":
				waves = [["patrol","light"]]
			elif m.key=="m22":
				waves = [["heli","heli"],["heli"]]
			elif m.key=="e09":
				waves = [["heli","mech"]]
			else:
				waves = [["heli","heli"],["heli"]]
			world.patrol.set_level(3 if m.key!="m22" else 5,true)
			_waves("击退追上来的增援","松开加速，按 {lock} 追踪，按住 {fire} 或{shoot}")
		"convoy":
			waves = [["convoy","patrol","convoy"]]
			world.patrol.set_level(2,true)
			_waves("拦下预算车队","{lock} 锁定，按 {fire} 或撞停蓝金车，击退护卫后收箱")
		"evade":
			if m.key=="m20":
				var shadow: Node3D = m.add_actor("Kei (Prototype)",m.point([0,-4]),1.84)
				world.effects.ring(shadow,Vector3.UP*.1,1.64,m.PINK,.09)
				_look_at(shadow.position+Vector3.UP)
			if m.key=="m16":
				world.patrol.set_level(3,true)
			m.show_task("离开闪烁的粉色范围","连续移动或在亮起前跳跃，躲过三轮脉冲",3)
			cooldown = .55
		"split":
			_show_lanes()
		"break":
			boss = world.patrol.spawn("Malkuth (Raid)",m.point([0,-10]),1150,true,true)
			m.show_task("Ⅰ   击破核心护盾","{lock} 锁定，轮流切换队员按 {skill} 连携，跳出粉色区域")
			_look_at(boss.center())
		"finale":
			world.patrol.reset()
			boss = world.patrol.spawn("Malkuth (Raid)",m.point([0,-10]),500,true,true)
			boss.puppet = true
			for member in world.crew.members:
				member.cooldown = 0
				member.recover()
			m.show_task("Ⅲ   PRESS START","{team} 切人，每人按一次 {skill} 点亮各自的颜色",5)
			_look_at(boss.center())
			last_delay = 1.4

func _look_at(place: Vector3) -> void:
	if world.rides.mounted():
		world.rides.current.still()
	world.focus_on(place)

func _spawn(kind: String, i: int, n: int, hp := 0, elite := false):
	var center: Vector3 = m.where()
	var forward: Vector3 = Vector3.FORWARD.rotated(Vector3.UP,world.yaw)
	var lateral := forward.cross(Vector3.UP)
	var spread := i-(n-1)*.5
	var ahead: Vector3 = center+forward*(12.0+absf(spread)*1.3)+lateral*spread*4.6
	if stage=="defend":
		ahead = defense_location+Vector3.FORWARD.rotated(Vector3.UP,TAU*i/n-.37*remaining)*14
	if stage=="split":
		ahead = center+Vector3(spread*5,0,-13)
	if kind!="heli":
		var candidate: Vector3 = world.zone.safe_point(ahead,1.38)
		for j in 12:
			if candidate.distance_to(center)>4 and world.zone.visible_path(candidate,center):
				break
			var offset := forward.rotated(Vector3.UP,(1 if j%2==1 else -1)*ceili(j/2.)*.49)
			candidate = world.zone.safe_point(center+offset*(11+randf()*3)+lateral*spread*2.7,.95)
		ahead = candidate
	var max_hp := hp
	if max_hp==0:
		max_hp = {"convoy":143,"light":121,"mech":172,"heli":135,"patrol":86}.get(kind,58)
	return world.patrol.spawn(kind,ahead,max_hp,true,elite)

func _waves(title: String, help: String) -> void:
	for wave in waves:
		remaining += wave.size()
	m.show_task(title,help,remaining)
	_next()

func _next() -> void:
	var team: Array = waves.pop_front()
	var first
	for i in team.size():
		var foe = _spawn(team[i],i,team.size())
		if i==0:
			first = foe
	next_wave = .94
	if first and stage!="defend":
		_look_at(first.center())
	if stage!="split":
		world.notice("新一轮到场！  × "+str(team.size()),1.2)

func _defend() -> void:
	defense = 100
	defense_location = world.zone.safe_point(m.where()+Vector3(3.1,0,-2.4),1.6)
	var locker := Models.prop("my_event22_locker",2.0)
	world.add_child(locker)
	locker.position = defense_location
	m.entities.append(locker)
	m.pin(defense_location,"保护",m.TEAL,3.8)
	_waves("保护"+("移动储物柜" if m.key=="m12" else "信号终端"),"击退两波干扰，留在绿圈内能恢复目标护盾")

func _tick_waves(dt: float) -> void:
	var live: int = world.patrol.count_tracked()
	var upcoming := 0
	for wave in waves:
		upcoming += wave.size()
	m.count = remaining-live-upcoming
	if live<=0:
		if waves.is_empty():
			m.complete()
			return
		next_wave -= dt
		if next_wave<=0:
			_next()
	if stage=="defend":
		var near := false
		for foe in world.patrol.foes:
			if foe.tracked and foe.alive() and foe.position.distance_to(defense_location)<12:
				near = true
		defense = clampf(defense+dt*((2.0 if m.where().distance_to(defense_location)<4.4 else .0)-(3.75 if near else 0.0)),0,100)
		if defense<=0:
			world.failed("目标护盾归零！靠近绿色区域保护它。")

func _show_lanes() -> void:
	lane = ""
	m.show_task("三线协同  ·  顺序自由","走到任一标记按 {use}，完成后再选择其他战线",3)
	m.count = m.lanes.size()
	for line in LEADS:
		if line not in m.lanes:
			m.pin(m.point(ANCHORS[line]),NAMES[line],{"front":m.PINK,"air":m.GOLD,"link":m.TEAL}[line],2.7,line)

func _air_lift() -> void:
	var platform := StaticBody3D.new()
	world.add_child(platform)
	installation = platform
	platform.position = m.point(ANCHORS.air)
	var col := CollisionShape3D.new()
	var slab := CylinderShape3D.new()
	slab.height = 3.4
	slab.radius = 5.2
	col.shape = slab
	col.position.y = 1.7
	platform.add_child(col)
	var plate := CylinderMesh.new()
	plate.top_radius = 5.2
	plate.bottom_radius = 5.2
	plate.height = 3.4
	Models.shape(platform,plate,Vector3.UP*1.7,Color("263664"))
	for height in [.14,2.93,3.415]:
		world.effects.ring(platform,Vector3.UP*height,5.21,m.GOLD,.13)
	world.effects.ring(platform,Vector3.UP*3.431,3.65,m.TEAL,.06)
	world.crew.body.position.y += 3.52

func _server_room() -> void:
	installation = Node3D.new()
	world.add_child(installation)
	installation.position = m.point([0,-19])
	var desk := Models.prop("my_gamedevdept_01_monitor_02",2.4)
	installation.add_child(desk)
	desk.position = Vector3(0,0,-1.5)
	for side in [-1,1]:
		for i in 5:
			var here := Vector3(4.2*side,1.9,-1.1+i*2.85)
			Models.box(installation,here,Vector3(1.43,3.8,2.31),Color("18244b"))
			for j in 7:
				var mark := here+Vector3(-.72*side,1.47-.43*j,0)
				Models.box(installation,mark,Vector3(.09,.053,1.81),m.TEAL if (j+i)%2 else m.BLUE,true)

func _launch_lane(id: String) -> void:
	lane = id
	for item in m.pins.duplicate():
		m.remove_pin(item)
	for member in world.crew.members:
		if member.present:
			member.recover()
	world.crew.select(LEADS[lane])
	world.yaw = 0
	world.pitch = -.17
	world.crew.reset_position(m.point(ANCHORS[id]))
	world.fly_time = .88
	world.sfx("switch")
	match lane:
		"front":
			world.rides.call_ride("heavy")
			m.instruction = "前线  ·  突破机甲阵列"
			m.detail = "驾驶虎丸，按 {lock} 追踪，{fire} 连发"
			_spawn("mech",0,2,245)
			_spawn("mech",1,2,245)
		"air":
			_air_lift()
			m.instruction = "高台  ·  击退航空队"
			m.detail = "按 {lock} 对准高空，推荐小绿用 {skill} 多重连携"
			_look_at(_spawn("heli",0,2,146).center())
			_spawn("heli",1,2,146)
		"link":
			_server_room()
			m.instruction = "机房  ·  写入最终补丁"
			m.detail = "避开脉冲，在绿色终端按 {use} 接入核心"
			m.pin(m.point([0,-19]),"写入",m.TEAL,2.4)
			last_link = 2.44
			world.focus_on(m.point([0,-19]))

func link_done() -> void:
	m.lanes.append(lane)
	if world.rides.mounted():
		world.rides.leave()
	for pin in m.pins.duplicate():
		m.remove_pin(pin)
	world.patrol.reset()
	if is_instance_valid(installation):
		installation.queue_free()
	var completed_lane := lane
	lane = ""
	world.crew.reset_position(m.point([0,17]))
	world.yaw = 0
	world.pitch = -.16
	world.sfx("ok")
	world.notice(NAMES[completed_lane]+"已完成   ·   "+str(m.lanes.size())+" / 3")
	m.count = m.lanes.size()
	if m.lanes.size()==3:
		world.highlight("link")
		m.complete()
	else:
		_show_lanes()

func _tick_split(dt: float) -> void:
	if lane=="":
		for pin in m.pins:
			if pin.at.distance_to(m.where())<3.41:
				m.hint = "{use}   接手"+pin.name
				if world.interact:
					_launch_lane(pin.action)
				return
	elif lane=="link":
		last_link -= dt
		if last_link<=0:
			last_link = 3.14
			world.patrol.warning(m.where(),2.85,9,1.56)
		if m.where().distance_to(m.pins[0].at)<3.22:
			m.hint = "{use}   接通主控室"
			if world.interact:
				m.open_puzzle("signal")
	elif world.patrol.count_tracked()==0:
		link_done()

func patch(dt: float) -> void:
	last_delay -= dt
	if last_delay<=0:
		last_delay = 2.65
		world.patrol.warning(m.where(),3.4,11,1.48)

func _tick_evade(dt: float) -> void:
	cooldown -= dt
	if cooldown<=0:
		cooldown = 2.37
		beacon = m.where()
		pulses += 1
		world.patrol.warning(beacon,3.54,10,1.56)
	if pulses>0 and cooldown<=.81:
		if beacon is Vector3:
			var delta: Vector3 = m.where()-beacon
			if Vector2(delta.x,delta.z).length()>=3.44 or m.where().y-world.zone.height(m.where())>.75:
				evaded += 1
				m.count = evaded
				world.sfx("star")
				if evaded>=3:
					world.patrol.clear_hazards()
					m.complete()
			else:
				world.notice("看到粉圈就往外跑！")
			beacon = null

func _finale(dt: float) -> void:
	if volley:
		if volley.advance(dt):
			volley.queue_free()
			volley = null
			boss.puppet = false
			world.patrol.hit(boss,2,m.where())
			world.highlight("link")
			world.sfx("reward")
			m.complete()
		return
	if world.fight.cut_in>1.16 and not finale.has(world.fight.artist):
		var i: int = world.fight.artist
		finale[i] = true
		m.count = finale.size()
		world.effects.trace(world.fight.origin(),boss.center(),Models.PALETTE[i],.27,.67)
		boss.hp = maxf(1,500-finale.size()*100)
		if finale.size()==5:
			volley = TeamVolley.new()
			world.add_child(volley)
			volley.gather(world,boss.center())
			return
	var missing := []
	for i in 5:
		if not finale.has(i):
			missing.append(str(i+1)+" "+Models.NAMES[i])
	m.hint = "尚未连携    "+"   ".join(missing)
	last_delay -= dt
	if last_delay<=0:
		last_delay = 3.25
		world.patrol.warning(m.where(),3.26,12,1.49)

func goal() -> Vector3:
	if stage=="defend" and world.patrol.count_tracked()==0:
		return defense_location
	if stage=="split" and lane in ["","link"]:
		return Vector3.INF
	var best := INF
	var at := Vector3.INF
	for foe in world.patrol.foes:
		if not foe.alive() or not foe.tracked:
			continue
		var distance: float = m.where().distance_to(foe.position)
		if distance<best:
			best = distance
			at = foe.center()
	return at

func update(dt: float) -> void:
	match stage:
		"wave","chase","convoy","defend": _tick_waves(dt)
		"split": _tick_split(dt)
		"evade": _tick_evade(dt)
		"finale": _finale(dt)
		_:
			if not is_instance_valid(boss) or not boss.alive():
				m.complete()
