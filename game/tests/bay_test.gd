extends "res://tests/Harness.gd"
## Enter each approach from a repeatable starting pose. From there the actual
## key state, crew, traffic, car collider and world update own every crossing.
const CityMap = preload("res://src/ui/CityMap.gd")
var failures := 0
var tracks := []
var held := {}
var peak_gap := 0.0
var worst_step := 0.0
var passes := 0

func music(id):
	tracks.append(id)

func check(ok: bool, title: String) -> void:
	if not ok:
		printerr("FAIL ",title)
		failures += 1

func key(code: int, down: bool) -> void:
	if held.get(code,false)==down and Input.is_physical_key_pressed(code)==down:
		return
	held[code] = down
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func coast() -> void:
	for code in held:
		key(code,false)

func start_at(pts: PackedVector3Array, kind: String):
	coast()
	if world.rides.mounted():
		var old = world.rides.current
		world.rides.leave()
		world.rides._remove(old)
	var direction := pts[0].direction_to(pts[1])
	var start := pts[0]-direction*8.0
	world.crew.reset_position(world.zone.grounded(start))
	world._crossing()
	world.yaw = atan2(-direction.x,-direction.z)
	world.rides.call_ride(kind)
	await physics_frame
	await physics_frame

func drive(road: Dictionary, reverse: bool):
	var pts: PackedVector3Array = road.points.duplicate()
	if reverse:
		pts.reverse()
	var name: String = road.a if reverse else road.b
	var style := "heavy" if name=="eridu" else "car"
	await start_at(pts,style)
	var ride = world.rides.current
	var speed := 0.0
	var step := 0
	var start_track: String = tracks.back()
	var crossed := false
	var last: Vector3 = ride.position
	var saved := false
	var then := Time.get_ticks_usec()
	var incoming := pts[-2].direction_to(pts[-1])
	var end := pts[-1]+incoming*6
	var peak_ms := .0
	key(KEY_W,true)
	for frame in 1600:
		await physics_frame
		if world.rides.current!=ride:
			check(false,"lost chassis "+name)
			break
		key(KEY_W,true)
		var pos: Vector3 = ride.position
		var stamp := Time.get_ticks_usec()
		if not crossed and world.zone.id==name:
			crossed = true
			peak_ms = float(stamp-then)/1000.0
			check(world.app.last_district==name and world.zone.offset==world.zone.bay.centers[name],"crossing origin "+name)
			check(world.rides.traffic.fleet.size()==(0 if name=="eridu" else 4),"regional traffic "+name)
			check(tracks.back()!=start_track,"regional station "+name)
			for bus in world.rides.traffic.fleet:
				check(bus.node.position.distance_to(world.zone.offset)<69,"traffic position "+name)
		then = stamp
		peak_gap = maxf(peak_gap,absf(pos.y-world.zone.height(pos)))
		worst_step = maxf(worst_step,pos.distance_to(last))
		speed = maxf(speed,absf(ride.speed))
		last = pos
		while step<pts.size() and pos.distance_to(pts[step])<7:
			step += 1
		var target := pts[step]-pos if step<pts.size() else end-pos
		var diff: float = angle_difference(ride.heading,atan2(-target.x,-target.z))
		key(KEY_A,diff>.024)
		key(KEY_D,diff<-.024)
		if not headless and not reverse and not saved and step>=pts.size()*.34:
			saved = true
			await snap(road.a+"_"+road.b,1)
			last = ride.position
			then = Time.get_ticks_usec()
		if pos.distance_to(end)<2:
			check(crossed and speed>9,"continuous driving "+name)
			passes += 1
			break
		if frame==1599:
			check(false,"stuck toward "+name+" at "+str(pos)+" step "+str(step))
	coast()
	print("DRIVE ",road.a," / ",road.b," reverse=",reverse," switch frame ms=",snappedf(peak_ms,.01))

func locked(road: Dictionary):
	var pts: PackedVector3Array = road.points
	await start_at(pts,"car")
	var ride = world.rides.current
	key(KEY_W,true)
	for frame in 104:
		key(KEY_W,true)
		await physics_frame
	print("LOCKED ",ride.position," gate ",pts[0]," wall ",ride.is_on_wall())
	coast()
	check(ride.position.z>pts[0].z and ride.position.distance_to(pts[0])<3.3,"solid closed road")
	check("开放" in world.hint() and not road.open,"locked sign")
	var network = world.zone.bay
	check(not network.route(world.zone,ride.position,network.centers.millennium),"no route through gate")
	session.board.access.districts = District.ZONES.duplicate()
	await physics_frame
	await physics_frame
	check(road.open and not network.gates[0].node.visible,"automatic unlocking")
	check(network.route(world.zone,ride.position,network.centers.millennium).size()>30,"route unlocked")
	key(KEY_W,true)
	for frame in 93:
		key(KEY_W,true)
		await physics_frame
	coast()
	check(ride.position.z<pts[0].z-3,"pass through unlocked gate")

func parkour(road: Dictionary):
	var p: Vector3 = road.points[13]
	world.rides.leave()
	world.crew.reset_position(world.zone.grounded(p))
	world.yaw = 0
	key(KEY_W,true)
	for frame in 24:
		key(KEY_W,true)
		await physics_frame
	world.press(KEY_SPACE,true)
	var air := .0
	for frame in 85:
		await physics_frame
		var at: Vector3 = world.crew.body.position
		air = maxf(air,at.y-world.zone.height(at))
	coast()
	check(air>.68 and world.crew.body.is_on_floor() and world.crew.body.position.z<p.z-6,"run, jump and land uphill")
	world.rides.call_ride("bike")
	await physics_frame
	world.rides.leave()
	check(absf(world.crew.body.position.y-world.zone.height(world.crew.body.position))<.13,"dismount on slope")

func run():
	session.slot = 1
	session.board.access.districts = ["sunny"]
	await mount("sunny")
	var zone = world.zone
	var bay = zone.bay
	check(bay.tiles.size()==6 and bay.roads.size()==9,"atlas")
	check(world.roam.tapes.size()==10,"all gold tapes")
	for item in catalog.contract.tapes:
		var p: Vector3 = world.roam.tapes[item.id]
		check(bay.tile_at(p)==item.district and absf(p.y-bay.height(p))<.1,"tape %d"%item.id)
	await locked(bay.roads[0])
	if not headless:
		hud = preload("res://src/ui/Hud.gd").new()
		hud.app = self
		root.add_child(hud)
		var page := CityMap.new()
		page.app = self
		root.add_child(page)
		page.configure("")
		page.select(1)
		await snap("bay_map",5)
		page.free()
	var ids: int = bay.network.get_point_count()
	for a in District.ZONES:
		for b in District.ZONES:
			var route: PackedVector3Array = bay.route(zone,bay.centers[a]+Vector3.UP*.06,bay.centers[b]+Vector3.UP*.06)
			check(route and bay.network.get_point_count()==ids,"path "+a+" "+b)
	for road in bay.roads:
		for p in road.points:
			var contact: Dictionary = zone.wall(p+Vector3.UP,p+Vector3.DOWN)
			check(contact and absf(contact.position.y-p.y)<.03,"ground "+str(p))
		await drive(road,false)
		await drive(road,true)
	check(passes==18 and worst_step<.8,"no warps in 18 drives, step "+str(worst_step))
	check(peak_gap<.64,"wheel contact "+str(peak_gap))
	await parkour(bay.roads[0])
	if hud:
		hud.free()
	world.free()
	await process_frame
	if not failures:
		print("PASS 9 roads both ways, 36 paths, ramp jump, barriers, traffic, radio, 10 tapes, max physics step %.3f m, chassis delta %.3f m"%[worst_step,peak_gap])
	quit(1 if failures else 0)
