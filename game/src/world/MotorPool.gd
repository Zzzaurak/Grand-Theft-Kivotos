extends RefCounted
const Ride = preload("res://src/world/Ride.gd")
var world
var traffic := preload("res://src/world/Traffic.gd").new()
var current: Ride
var parked: Array[Ride] = []
var sustained := 0.0
var last_spark := 0.0
var auto_follow := 0.0
var repair := 0.0
var honk := 0.0
var reserve: Array[Ride] = []

func setup(parent: Node3D) -> void:
	world = parent
	world.zone.roadside = parked
	_curbs()

func relocate() -> void:
	# Retain the player's actual chassis, passengers, paint and damage.
	traffic.fleet.clear()
	traffic.vacancies.clear()
	for ride in parked.duplicate():
		if ride==current or traffic.approaching(ride) or not ride.automatic and ride.position.distance_to(world.crew.body.position)<24:
			continue
		if ride.automatic or ride.age==0 and not ride.rider:
			parked.erase(ride)
			reserve.append(ride)
		else:
			_remove(ride)
	_curbs()
	traffic.setup(world)
	for extra in reserve:
		_remove(extra)
	reserve.clear()

func _curbs() -> void:
	if not world.zone.id in world.zone.ZONES:
		return
	var types := ["light","bike","car","patrol"]
	if world.zone.id=="gehenna" or world.zone.id=="eridu":
		types = ["heavy","van","light","patrol"]
	for i in 4:
		var at: Vector3 = world.zone.street([[-5,28],[5,-25],[-40.8,8],[40.6,-15]][i])
		park(types[i],at,[0.0,PI,PI,0.0][i])

func mounted() -> bool:
	return is_instance_valid(current)

func sync_finish() -> void:
	if mounted():
		current.repaint(Ride.fitted(world.session.workshop.get("garage",[]),current.kind))

func visible_driver() -> bool:
	return mounted() and current.kind=="bike"

func park(kind: String, pos: Vector3, angle: float) -> Ride:
	for spare in reserve:
		if spare.kind==kind:
			reserve.erase(spare)
			spare.stop_engine()
			spare.automatic = false
			spare.age = 0
			spare.model.headlights(0,false)
			spare.position = world.zone.safe_point(pos,.68 if kind=="bike" else 1.62)
			spare.heading = angle
			spare.rotation.y = angle+PI
			spare.align_road()
			parked.append(spare)
			return spare
	var ride := Ride.new()
	world.add_child(ride)
	ride.build(kind,world.zone.safe_point(pos, .68 if kind=="bike" else 1.62),angle,world.zone)
	parked.append(ride)
	return ride

func nearest() -> Ride:
	var at: Vector3 = world.crew.body.position
	var found: Ride
	var dist := 4.64
	for vehicle in parked:
		var d := at.distance_to(vehicle.position)
		if d<dist:
			found = vehicle
			dist = d
	return found

func _remove(ride: Ride) -> void:
	# queue_free runs at the end of the frame. Release the space before
	# spawning a replacement, even when two physics ticks share a frame.
	parked.erase(ride)
	ride.collision_layer = 0
	ride.collision_mask = 0
	ride.hide()
	ride.queue_free()

func recycle_distant() -> bool:
	var player: Vector3 = world.crew.body.position
	for ride in parked:
		if ride.automatic or ride.driven or ride.position.distance_to(player)<24:
			continue
		if not world.camera.is_position_in_frustum(ride.position+Vector3.UP):
			_remove(ride)
			return true
	return false

func call_ride(kind: String) -> void:
	if mounted():
		var old := current
		leave()
		_remove(old)
	if parked.size()>11:
		recycle_distant()
	var previous := nearest()
	var point: Vector3 = world.crew.body.position
	if previous:
		point=previous.position
		_remove(previous)
	var where: Vector3 = world.zone.safe_point(point,2.2)
	# If close to the curb align the ride with the nearest street before taking control.
	var facing: float = world.yaw if world.zone.bay and not world.zone.bay.tile_at(where) else snappedf(world.yaw, PI*.5)
	enter(park(kind,where,facing))

func toggle() -> void:
	if mounted():
		leave()
		return
	var ride := nearest()
	if ride:
		enter(ride)
	else:
		world.notice("靠近载具按 {ride}，或按 {garage} 打开车库。")

func enter(ride: Ride) -> void:
	current = ride
	sync_finish()
	var hailed := ride.automatic
	ride.automatic = false
	ride.driven = true
	ride.start_engine(world.audio)
	if ride.hp<=0:
		ride.hp = float(Ride.INFO[ride.kind][2])*.5
	current.safe = 1.4
	world.yaw = current.heading
	world.pitch = -.21
	world.crew.active.crouch = false
	world.sfx("ride")
	world.notice(("临时征用  ·  " if hailed else "")+Ride.INFO[current.kind][0]+"   ·   {ride} 下车    {radio} 换台")
	world.crew.reset_position(ride.position)
	world.crew.body.hide()
	world.crew.body.collision_layer = 0
	pose_driver(world.crew.active)
	world.music_station()

func leave() -> void:
	if not mounted():
		return
	var ride := current
	if ride.rider:
		ride.rider.hide()
	ride.driven = false
	ride.stop_engine()
	ride.model.headlights(0,false)
	ride.still()
	ride.show()
	current = null
	repair = 0
	var out_at: Vector3 = ride.position + Vector3.RIGHT.rotated(Vector3.UP,ride.heading)*2.12
	out_at = world.zone.safe_point(out_at)
	if out_at.distance_to(ride.position)<1.9:
		out_at = world.zone.safe_point(ride.position-Vector3.RIGHT.rotated(Vector3.UP,ride.heading)*2.1)
	world.crew.reset_position(out_at)
	world.crew.body.show()
	world.crew.body.collision_layer = 2
	world.crew.active.safe = 1.15
	world.pitch = -.14
	world.sfx("switch")
	world.music_stage()

func pose_driver(actor) -> void:
	current.seat(actor.data.id+(" (Maid)" if actor.outfit else ""))

func update(dt: float, axis: Vector2, boost: bool, slide: bool) -> void:
	traffic.update(dt)
	honk = maxf(0,honk-dt)
	if not mounted():
		return
	current.model.flash_lights(current.age,honk>0)
	current.model.headlights(world.sky.night,world.high_detail)
	auto_follow = maxf(0,auto_follow-dt)
	if repair>0:
		current.drive(dt,Vector2.ZERO,false,false,world.yaw)
		repair = maxf(0,repair-dt)
		if repair<=0:
			current.hp = Ride.INFO[current.kind][2]
			if world.mission.key=="e07" and world.mission.step=="paint":
				current.repaint("festival")
			else:
				sync_finish()
			world.patrol.relieve(4)
			world.sfx("reward")
			world.notice("车况已恢复！按 {garage} 可预览和切换涂装。")
		return
	current.drive(dt,axis,boost,slide,world.yaw)
	world.street_props.ram(current)
	world.crowd.ram(current)
	if auto_follow<=0 and not world.aiming and not world.held and absf(current.speed)>.3:
		world.yaw = lerp_angle(world.yaw,current.heading,1-exp(-dt*5.7))
		world.pitch = lerpf(world.pitch,-.20,1-exp(-dt*2.35))
	if absf(current.speed)>6:
		sustained += dt
		if sustained>4:
			world.highlight("driver")
		last_spark -= dt
		if last_spark<=0 and (current.drift or boost):
			last_spark = .1
			world.effects.burst(current.position+Vector3.UP*.36+Vector3.BACK.rotated(Vector3.UP,current.heading)*1.84,Color("79f6fc"),4,.35)
	for foe in world.patrol.foes:
		if absf(current.speed)>5 and foe.alive() and foe.position.distance_to(current.position)<2.33:
			if foe.bump<=0:
				foe.bump = .9
				world.patrol.hit(foe,58,current.position)
				current.speed *= .85

func hurt(amount: float) -> void:
	if world.assist_enabled("invulnerable") or not mounted() or current.safe>0:
		return
	current.safe = .39
	current.hp -= amount
	world.flash = .21
	if current.hp<=0:
		var old := current
		world.effects.burst(old.position+Vector3.UP,Color("ffbb55"),23)
		leave()
		_remove(old)
		world.notice("载具回厂检修。按 {garage} 可以再叫一辆。",2.5)
