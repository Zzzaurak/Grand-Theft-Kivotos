extends Node3D
const Keys = preload("res://src/input/Bindings.gd")
const District = preload("res://src/world/District.gd")
const Models = preload("res://src/world/Models.gd")
const SkyCycle = preload("res://src/world/Sky.gd")
const Crew = preload("res://src/world/Crew.gd")
const MotorPool = preload("res://src/world/MotorPool.gd")
const Effects = preload("res://src/world/Effects.gd")
const Crowd = preload("res://src/world/Crowd.gd")
const Fight = preload("res://src/world/Fight.gd")
const Patrol = preload("res://src/world/Patrol.gd")
const Mission = preload("res://src/play/Mission.gd")
const Roam = preload("res://src/play/Roam.gd")
var app
var audio
var session
var camera := Camera3D.new()
var zone := District.new()
var sky := SkyCycle.new()
var crew := Crew.new()
var rides := MotorPool.new()
var effects := Effects.new()
var gps := preload("res://src/world/Navigation.gd").new()
var street_props := preload("res://src/world/StreetProps.gd").new()
var crowd := Crowd.new()
var fight := Fight.new()
var patrol := Patrol.new()
var mission := Mission.new()
var roam := Roam.new()
var boom := SphereShape3D.new()
var dev := {}
var ink: MeshInstance3D
var high_detail := true
var ended := false
var stopped := false
var yaw := 0.0
var pitch := -.155
var zoom := 5.76
var distance := 4.86
var pull := 0.0
var aiming := false
var triggers := {}
var held: bool:
	get: return not triggers.is_empty()
var leap := false
var interact := false
var point_requested := false
var wheel_mouse := Vector2.ZERO
var elapsed := 0.0
var banner_time := 3.6
var hud_time := 4.0
var fly_time := 0.0
var flash := 0.0
var toast := ""
var toast_time := 0.0
const LIMIT_TEXT := "前面的路，以后再探索吧"
var away_from_limit := 1.0
var limit_cooldown := 0.0
var radio := []
var radio_time := 0.0
var highlights := []
var fm := preload("res://src/world/Radio.gd").new()
var start_point := Vector3.ZERO
var landmark := Vector3.INF
var site := ""
var visited := {}
var scenic_time := 0.0

func assist_enabled(key: String) -> bool:
	return session.account.role=="admin" and session.account.get(key,false)

func build(owner_app, area: String, plan: Dictionary, start := "start", leader := 0, period := 0) -> void:
	app = owner_app
	audio = app.get("sound")
	session = app.session
	high_detail = app.options.get("quality",true)
	dev = session.workshop.studio.development
	add_child(camera)
	camera.fov = 55
	camera.near = .075
	camera.far = 370
	camera.current = true
	boom.radius = .21
	add_child(zone)
	var id: String = app.catalog.key(plan) if plan else ""
	var connected: bool = not plan or id in app.catalog.OPEN_ROAD
	zone.build(area,session.workshop.studio.interior.displayed,session.board.access.districts if connected else [])
	var party: Array = session.board.access.party.duplicate()
	if plan:
		zone.mark_limits()
		var data: Dictionary = app.catalog.story[id]
		period = data.period
		leader = data.lead
		if id=="m15" and not party.has("kei"):
			party.append("kei")
	sky.setup(self,camera,period)
	if area in zone.ZONES:
		sky.set_origin(zone.origin)
		camera.far = 2970
		ink = zone.Paint.contours(camera)
	if area=="club":
		zoom = 4.53
		pitch = -.30
		sky.set_period(0)
		sky.env.ambient_light_energy = .52
		sky.light.light_energy = .23
	if area=="eridu" and _rain_allowed(id):
		zone.add_rain(camera)
	sky.set_detail(high_detail)
	start_point = zone.point(start)
	if start in ["west","east","south","north"]:
		yaw = {"west":-PI*.5,"east":PI*.5,"north":PI,"south":0.0}[start]
		start_point += Vector3.FORWARD.rotated(Vector3.UP,yaw)*3.8
	start_point = zone.safe_point(start_point)
	effects.setup(self)
	gps.setup(self)
	crew.setup(self,party,start_point,leader)
	rides.setup(self)
	patrol.setup(self)
	fight.setup(self)
	crowd.setup(self)
	mission.setup(self,plan)
	if zone.bay:
		rides.traffic.setup(self)
	if not mission.active:
		roam.setup(self)
	add_child(street_props)
	street_props.setup(self)
	_follow(1)
	music_stage()

func freeze(value: bool) -> void:
	stopped = value
	if value:
		release_inputs()
	process_mode = Node.PROCESS_MODE_DISABLED if value else Node.PROCESS_MODE_INHERIT
	for player in find_children("*","AudioStreamPlayer3D",true,false):
		player.stream_paused = value
		if value:
			player.volume_linear = 0.0

func release_inputs() -> void:
	triggers.clear()
	aiming = false
	leap = false
	interact = false
	point_requested = false
	crew.wheel = -1
	fight.cancel()

func sfx(id: String) -> void:
	app.sfx(id)

func notice(text: String, length := 1.94) -> void:
	toast_time = length
	toast = text

func say(parts: Array, length := 4.2) -> void:
	if parts.size()==2:
		if audio:
			audio.dialogue(parts[0],true)
		fm.presenter = false
		radio = parts
		radio_time = length

func music_stage() -> void:
	if rides.mounted():
		music_station()
		return
	var track := "city"
	if zone.id=="club":
		track = "home"
	elif zone.id=="arena" or zone.id=="bridge":
		track = "core"
	elif patrol.stars>1 or mission.step in ["duel","boss","wave","defend","convoy","chase"]:
		track = "chase"
	elif zone.id=="eridu" or zone.id=="liner":
		track = "rain"
	elif zone.bay:
		track = {"sunny":"city","millennium":"ride","abydos":"beach","gehenna":"chase","trinity":"home","eridu":"rain"}[zone.id]
	elif zone.id in ["abydos","trinity"]:
		track = "beach"
	app.music(track)

func music_station() -> void:
	if zone.bay and fm.station==0:
		app.music({"sunny":"ride","millennium":"city","abydos":"beach","gehenna":"chase","trinity":"home","eridu":"rain"}[zone.id])
	elif zone.id in ["bridge","arena"] and fm.station==0:
		app.music("core")
	else:
		app.music(fm.STATIONS[fm.station][2])

func highlight(id: String) -> void:
	if not highlights.has(id):
		highlights.append(id)
		fm.schedule(id)
	elif id=="broadcast" or id=="showdown":
		fm.schedule(id)

func failed(reason: String) -> void:
	if ended:
		return
	ended = true
	freeze(true)
	app.call_deferred("failed",reason)

func completed(report: Dictionary) -> void:
	if ended:
		return
	ended = true
	freeze(true)
	app.call_deferred("won",report,highlights)

func hint() -> String:
	if site and zone.bay.sites[site].lookout.prompt:
		return app.keys.describe(Keys.FIELD,zone.bay.sites[site].lookout.prompt)
	return app.keys.describe(Keys.FIELD,mission.hint if mission.active else roam.hint)

func points() -> Array:
	var pins := mission.pins if mission.active else roam.pins
	if site:
		return pins+[zone.bay.sites[site].lookout.point]
	return pins

func destination() -> Vector3:
	if landmark.is_finite():
		return landmark
	return mission.goal() if mission.active else Vector3.INF

func _rain_allowed(id: String) -> bool:
	return id not in ["m17","m21"]

func region_title() -> String:
	if site: return zone.bay.sites[site].title
	if zone.bay and not zone.bay.tile_at(crew.body.position):
		var street := zone.bay.waterfront.street_at(crew.body.position)
		if street: return zone.bay.waterfront.NAMES[street.area]
	return zone.NAMES[zone.id]

func destination_name() -> String:
	var dest := destination()
	if not zone.bay or not dest.is_finite():
		return ""
	var location := zone.bay.site_at(dest)
	if location:
		return zone.bay.sites[location].title
	var street := zone.bay.waterfront.street_at(dest)
	if street: return zone.bay.waterfront.NAMES[street.area]
	return District.NAMES.get(zone.bay.region(dest),"")

func focus_on(at: Vector3) -> void:
	if not at.is_finite():
		return
	var offset := at-crew.body.position
	if offset.length_squared()<.001:
		return
	yaw = atan2(-offset.x,-offset.z)
	var car := rides.mounted() and not rides.visible_driver()
	var span := maxf(2,Vector2(offset.x,offset.z).length())
	var aim_height := 2.26 if car else (1.72 if not aiming else 1.79)
	if rides.visible_driver():
		aim_height = 1.41
	var pitch_to := atan2(offset.y-aim_height,span)
	var arm_length := (5.27 if aiming else 8.3) if car else (2.58 if aiming else zoom)
	var floor_limit := 3.35 if car else 1.08
	if aim_height-sin(pitch_to)*arm_length<floor_limit:
		pitch_to = atan2(offset.y-floor_limit,span+arm_length)
	pitch = clampf(pitch_to,-.62,.65)
	rides.auto_follow = 1.62

func focus_goal() -> void:
	var point := destination()
	var best := INF
	for foe in patrol.foes:
		if not foe.alive() or foe.puppet or not foe.tracked and point.is_finite():
			continue
		var d := crew.body.position.distance_to(foe.position)
		if d<best and zone.wall(crew.body.position+Vector3.UP*1.03,foe.center()).is_empty():
			point = foe.center()
			best = d
	if not point.is_finite():
		if rides.mounted():
			yaw = rides.current.heading
		pitch = -.17
		return
	if best==INF and (zone.bay or not zone.visible_path(crew.body.position,point)):
		var next := zone.waypoint(crew.body.position,point,1.7 if rides.mounted() else .48)
		if next!=point:
			point = next+Vector3.UP
	focus_on(point)

func _follow(dt: float) -> void:
	var riding := rides.mounted()
	var vehicle := riding and rides.current.kind!="bike"
	var power := 0.0
	var impact := 0.0
	var drift := .0
	if riding:
		var car := rides.current
		power = clampf(absf(car.speed)/float(car.INFO[car.kind][1]),0,1.25)
		drift = minf(power,.95) if car.drift else 0.0
		impact = car.impact
		if car.boosting:
			power *= 1.16
	pull = lerpf(pull,power+drift*.41,1-exp(-dt*5.2))
	var blend := sin(clampf(fly_time/.88,0,1)*PI)
	var rot := Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,lerpf(pitch,-1.34,blend))
	var target := crew.body.position
	if riding:
		target = rides.current.position+Vector3.UP*rides.current.model.position.y
	var up := 2.26 if vehicle else (1.72 if not aiming else 1.79)
	if rides.visible_driver():
		up = 1.41
	if crew.active.crouch:
		up -= .42
	var pivot := target+Vector3.UP*up
	if not riding and not aiming:
		pivot.y -= crew.lift*.65
	var z := (8.3+pull*1.57 if vehicle else zoom+pull*.57) if not aiming else (5.27 if vehicle else 2.58)
	var shoulder := .0 if vehicle else (.63 if aiming else .72)
	if rides.visible_driver() and not aiming:
		shoulder = .36
		z = maxf(z,3.54)
	var arm := rot*Vector3(shoulder,0,z+blend*17)
	# Keep the orbit above the road and the roof when an airborne target is selected.
	pivot.y = maxf(pivot.y,target.y+(3.35 if vehicle else 1.08)-arm.y)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = boom
	query.transform = Transform3D(Basis.IDENTITY,pivot)
	query.collision_mask = 1 | District.CAMERA_LAYER
	query.motion = arm
	var safe := get_world_3d().direct_space_state.cast_motion(query)[0]
	var wanted := arm.length()*safe
	distance = minf(wanted,lerpf(distance,wanted,1-exp(-14*dt)))
	var pos := pivot+arm.normalized()*distance
	if app.options.get("shake",true):
		pos += Vector3(sin(elapsed*93.0),cos(elapsed*77.0),0)*(.15*flash+.21*fight.shot_time+.64*fight.kick+.15*impact)
		pos += rot.z*(fight.kick*.92-.46*impact)
	camera.global_transform = Transform3D(rot,pos)
	camera.fov = lerpf(camera.fov,43.0 if aiming else 55.0+pull*7.1+drift*1.45,1-exp(-dt*12.2))
	if riding:
		rides.current.visible = distance>(2.66 if vehicle else .92)
	else:
		crew.body.visible = distance>1.0

func can_drive() -> bool:
	return (zone.id in zone.ZONES or zone.id in ["bridge","arena"]) and mission.allows_rides()

func _change(index: int) -> void:
	if index<0 or index>=crew.members.size():
		return
	if not crew.members[index].present:
		notice("这位队员暂时不在现场。")
	elif crew.members[index].stunned>0:
		notice("光环恢复中，稍后再切换。")
	else:
		crew.select(index)

func wardrobe() -> void:
	if rides.mounted():
		notice("下车后再换装。")
		return
	if not crew.dress and patrol.visible and patrol.stars>0:
		notice("等到追兵看不见你再换。")
		return
	crew.set_outfit(not crew.dress)
	notice("换上工作服  ·  便于通过检查，行动受限" if crew.dress else "换回社团制服")
	sfx("switch")
	if crew.dress and not patrol.visible:
		patrol.relieve(2)

func quick_travel(area: String, start: String) -> void:
	# Tile coordinates are relative to the original bay, even after a
	# second or third jump. Use the normal crossing path for district logic.
	var target: Vector3 = zone.bay.centers[area]+zone.bay.tiles[area].point(start)
	var driving := rides.mounted()
	var landing := zone.safe_point(target,2.35 if driving else .55)
	# Returning to the same street from the club can put us on top of a
	# vehicle we parked at the entrance. Try nearby points on the same road.
	for offset in [0.,5.,-5.,10.,-10.]:
		var point := zone.safe_point(target+Vector3.BACK*offset,2.35 if driving else .55)
		if not rides.parked.any(func(car):return car!=rides.current and car.position.distance_to(point)<(4.9 if driving else 2.65)):
			landing=point
			break
	release_inputs()
	if driving:
		rides.current.position = landing
		rides.current.still()
		rides.current.reset_physics_interpolation()
		yaw = rides.current.heading
	crew.reset_position(landing)
	crew.body.reset_physics_interpolation()
	_crossing()
	patrol.visible = false
	patrol.exposure = 0.
	fight.focus = {}
	gps.update(1.)
	_follow(1.)
	camera.reset_physics_interpolation()
	zone.present(sky.wind,sky,camera)
	music_stage()

func return_to_road() -> void:
	var road: Vector3 = crew.body.position
	if not road.is_finite() or road.y<zone.height(road)-4 or zone.bay and not zone.bay.region(road):
		road = start_point
	road.y = zone.height(road)+.12
	if rides.mounted():
		rides.current.still()
		rides.current.position = zone.safe_point(road,2.38)
		rides.current.heading = snappedf(yaw,.5*PI)
		road = rides.current.position
	else:
		road = zone.safe_point(road,1.35)
	crew.reset_position(road)
	focus_goal()
	notice("已回到路面。")

func handle(event: InputEvent, code: int) -> void:
	if stopped or ended:
		return
	if (mission.arena.volley or mission.bank and mission.bank.filming()) and code not in [KEY_ESCAPE,KEY_F1]:
		return
	if event is InputEventMouseMotion:
		if crew.wheel>=0:
			wheel_mouse = (wheel_mouse+event.relative).limit_length(195)
			if wheel_mouse.length()>22:
				crew.wheel = posmod(roundi((wheel_mouse.angle()+PI/2)*5/TAU),5)
			return
		var sense := .00285*float(app.options.get("sensitivity",1.0))*(.62 if aiming else 1.0)
		yaw -= event.relative.x*sense
		pitch = clampf(pitch-event.relative.y*sense*(-1 if app.options.get("inverse",false) else 1),-1.11,.82)
		rides.auto_follow = 1.57
	elif code!=0:
		press(code,event.is_pressed())

func press(key: int, down: bool) -> void:
	# Logical actions arrive after binding resolution. A short tap between
	# consecutive rendered frames must still wake the entire combat display.
	if key in [-MOUSE_BUTTON_RIGHT,-MOUSE_BUTTON_LEFT,KEY_J,KEY_CTRL,KEY_G,KEY_X,KEY_R,KEY_B,KEY_Z,KEY_V]:
		hud_time = 4.0
	elif down and (key in [KEY_Q,KEY_E,KEY_T,KEY_ALT,KEY_L] or key>=KEY_1 and key<=KEY_5):
		hud_time = maxf(hud_time,2.5)
	if key==-MOUSE_BUTTON_RIGHT:
		aiming = down
		return
	if key==KEY_ALT:
		if down:
			crew.wheel = crew.selected
			wheel_mouse = Vector2.ZERO
		elif crew.wheel>=0:
			_change(crew.wheel)
			crew.wheel = -1
		return
	if key==KEY_G and zone.id!="club":
		if down:
			fight.hold()
		else:
			fight.release()
		return
	if key in [KEY_J,KEY_CTRL,-MOUSE_BUTTON_LEFT] and zone.id!="club":
		if down:
			triggers[key] = true
			fight.tap = true
		else:
			triggers.erase(key)
		return
	if not down:
		return
	if key>=KEY_1 and key<=KEY_5:
		if crew.wheel>=0:
			crew.wheel = key-KEY_1
		else:
			_change(key-KEY_1)
		return
	match key:
		-MOUSE_BUTTON_WHEEL_UP: zoom = maxf(2.84,zoom-.42)
		-MOUSE_BUTTON_WHEEL_DOWN: zoom = minf(7.7,zoom+.42)
		KEY_ESCAPE: app.open_panel("pause")
		KEY_TAB,KEY_M: app.open_panel("map")
		KEY_F1: app.open_panel("help")
		KEY_P:
			if not mission.active:
				app.open_panel("board")
			else:
				app.open_panel("pause")
		KEY_I:
			if not mission.active:
				app.open_panel("studio")
		KEY_Q,KEY_E:
			_change(crew.next_living(crew.selected,-1 if key==KEY_Q else 1))
		KEY_SPACE: leap = true
		KEY_F,KEY_ENTER: interact = true
		KEY_Z: point_requested = true
		KEY_R: crew.active.begin_reload()
		KEY_X:
			if zone.id!="club":
				fight.next_cast = true
		KEY_B: fight.next_gift()
		KEY_C:
			if not rides.mounted():
				crew.active.crouch = not crew.active.crouch
		KEY_L: wardrobe()
		KEY_T:
			_change(crew.previous if crew.available(crew.previous) else crew.next_living(crew.selected,-1))
		KEY_V:
			if rides.mounted() or can_drive():
				mission.ride_toggle()
			else:
				notice("本段需要步行。")
		KEY_Y:
			if can_drive():
				app.open_panel("garage")
			else:
				notice("这里暂停叫车。")
		KEY_H:
			if rides.honk<=0:
				rides.honk = 1
				sfx("siren" if rides.mounted() and rides.current.kind=="patrol" else "horn")
				crowd.startled(crew.body.position)
				patrol.cancel_upload()
		KEY_N:
			if rides.mounted():
				fm.announce(self)
		KEY_K:
			if not mission.active:
				roam.select_offer()
			elif mission.quiet():
				mission.divert()
		KEY_U:
			if session.board.access.postgame and not mission.active and zone.id!="club":
				sky.set_period(sky.index+1)
				notice(sky.TIMES[sky.index])
		KEY_O:
			if session.board.access.postgame and not mission.active and zone.id!="club":
				patrol.set_level((patrol.stars+1)%6)
				notice("沙盒追逐  ·  "+str(patrol.stars)+" 星")

func _down(code: int) -> bool:
	return app.keys.down(Keys.FIELD,code)

func _process(_dt: float) -> void:
	if ink:
		ink.visible = high_detail and camera.current
	if not stopped and camera.current:
		zone.present(sky.wind,sky,camera)

func _physics_process(dt: float) -> void:
	if ended or stopped or not app:
		return
	if mission.bank and mission.bank.filming():
		mission.update(dt)
		if mission.bank.filming():
			mission.bank.closeup()
		else:
			focus_goal()
			_follow(dt)
		return
	if mission.arena.volley:
		elapsed += dt
		effects.tick(dt)
		mission.update(dt)
		return
	# Freeze this battle for a few physics ticks. Leave menu, audio,
	# animation and every other scene on the normal engine clock.
	if fight.hit_stop>0:
		fight.hit_stop = maxf(0,fight.hit_stop-dt)
		return
	if crew.wheel>=0:
		dt *= .12
	elapsed += dt
	flash = maxf(0,flash-dt)
	radio_time = maxf(0,radio_time-dt)
	toast_time = maxf(0,toast_time-dt)
	banner_time = maxf(0,banner_time-dt)
	if held or aiming or fight.charging or fight.cut_in>0 or crew.active.reload_time>0 or flash>0:
		hud_time = 4.0
	else:
		hud_time = maxf(0,hud_time-dt)
	fly_time = maxf(0,fly_time-dt)
	if not mission.active and zone.id!="club":
		sky.advance(dt)
	else:
		sky.drift(dt)
	if point_requested:
		focus_goal()
		point_requested = false
	var axes := Vector2(int(_down(KEY_D))-int(_down(KEY_A)),int(_down(KEY_S))-int(_down(KEY_W)))
	if _down(KEY_LEFT) or _down(KEY_RIGHT):
		yaw += dt*2.35*(int(_down(KEY_LEFT))-int(_down(KEY_RIGHT)))
		rides.auto_follow = 1.32
	pitch = clampf(pitch+dt*1.53*(int(_down(KEY_UP))-int(_down(KEY_DOWN))),-1.11,.82)
	if crew.wheel>=0:
		axes = Vector2.ZERO
	var motion := Vector3(axes.x,0,axes.y).normalized().rotated(Vector3.UP,yaw)
	var shift := _down(KEY_SHIFT)
	rides.update(dt,axes,shift,_down(KEY_SPACE))
	var speed := 2.45 if crew.active.crouch else (7.5 if shift else (3.3 if aiming else 4.65))
	crew.update(dt,motion,speed,leap)
	if zone.bay:
		_crossing(dt)
	leap = false
	_follow(dt)
	if zone.id!="club":
		fight.update(dt)
		patrol.update(dt)
		crowd.update(dt)
		fm.tick(self,dt)
	effects.tick(dt)
	if ended:
		return
	if mission.active:
		mission.update(dt)
	else:
		roam.update(dt)
	gps.update(dt)
	_check_limit(dt)
	interact = false
	if crew.body.position.y<zone.height(crew.body.position)-4:
		return_to_road()

func _check_limit(dt: float) -> void:
	var actor: CharacterBody3D = rides.current if rides.mounted() else crew.body
	limit_cooldown = maxf(0.0,limit_cooldown-dt)
	if actor.is_on_wall():
		for i in actor.get_slide_collision_count():
			var hit := actor.get_slide_collision(i)
			for j in hit.get_collision_count():
				var obstacle := hit.get_collider(j)
				if is_instance_valid(obstacle) and obstacle.has_meta(District.LIMIT):
					if away_from_limit>=.36 and limit_cooldown<=0:
						notice(LIMIT_TEXT,2.25)
						limit_cooldown = 2.65
					away_from_limit = 0
					return
	away_from_limit += dt

func _crossing(dt := 0.0) -> void:
	var pos := crew.body.position
	if zone.bay.access!=session.board.access.districts:
		zone.bay.set_access(session.board.access.districts)
	zone.bay.update_detail(pos)
	if landmark.is_finite() and pos.distance_to(landmark)<(3.7 if rides.mounted() else 1.86):
		landmark = Vector3.INF
	scenic_time = maxf(0,scenic_time-dt)
	var name_of_site := zone.bay.site_at(pos)
	if name_of_site!=site:
		site = name_of_site
		scenic_time = 0.0
	if site:
		var stop: Dictionary = zone.bay.sites[site]
		stop.lookout.visit(self,dt)
		if not visited.has(site) and pos.distance_squared_to(stop.at)<17*17:
			visited[site] = true
			scenic_time = 3.0
	var area := zone.bay.region(pos)
	if not area or area==zone.id or area not in zone.bay.access:
		return
	zone.select_area(area)
	app.last_district = area
	start_point = zone.point("start")
	if area=="eridu" and not zone.rain and _rain_allowed(mission.key):
		zone.add_rain(camera)
	if zone.rain:
		zone.rain.emitting = area=="eridu" and _rain_allowed(mission.key)
	rides.relocate()
	crowd.relocate()
	# A live run owns the pins, encounters and interactions. Changing
	# districts must never start another job, collect a tape or reset progress.
	if not mission.active:
		roam.populate()
	street_props.relocate()
	banner_time = 3.6
	music_stage()
