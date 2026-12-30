extends "res://tests/bay_test.gd"
## Drive and walk the approaches via controller input. Initialise specific
## puzzle and interaction cases at their authored positions below.
var returned := false

func back() -> void:
	returned = true

func scenery(code: String, next: Dictionary) -> void:
	var pts: PackedVector3Array = next.points
	var bay = world.zone.bay
	var area: String = next.a
	for i in pts.size():
		var p := pts[i]
		# A ray exactly coplanar with the end fence is ambiguous on a
		# triangle edge. Probe the last centimetre of pavement instead.
		var sample: Vector3 = p-next.axis*.01 if i==pts.size()-1 else p
		var ground: Dictionary = world.zone.wall(sample+Vector3.UP,sample-Vector3.UP)
		check(ground and absf(ground.position.y-p.y)<.02,code+" continuous deck "+str(i))
		check(bay.region(p)==area and absf(bay.height(p)-p.y)<.02,code+" area "+str(i))
		if i>0 and i+1<pts.size():
			check(bay.valid(p,1.4),code+" clearance "+str(i))
	var length: float = pts[0].distance_to(pts[-1])
	check(length>80 and not bay.valid(pts[-1]+next.axis*2.0,.3),code+" stops at breakwater")
	var first: Array = world.mission.transcript.duplicate()
	var target: Vector3 = world.mission.goal()
	await start_at(pts,"car")
	world.landmark = next.at
	var car = world.rides.current
	var visited := false
	var seen_gps := false
	var point: Vector3 = car.position
	var jump := 0.0
	for frame in 385:
		key(KEY_W,true)
		await physics_frame
		var here: Vector3 = car.position
		jump = maxf(jump,point.distance_to(here))
		point = here
		if frame>4 and frame<21 and world.gps.visible:
			seen_gps = true
		if world.site==code and world.visited.has(code) and not visited:
			visited = true
			check(world.visited.has(code) and world.region_title()==next.title,code+" arrival")
			await snap("stop_"+code,4)
			point = car.position
		if car.is_on_wall() and car.position.distance_to(pts[-1])<3.5:
			break
		if world.toast==World.LIMIT_TEXT and world.toast_time>0:
			check(false,"unexpected boundary "+code+" "+str(car.position))
			break
	coast()
	await physics_frame
	check(seen_gps and visited and jump<.76,code+" drive in")
	check(world.rides.current==car and not world.landmark.is_finite(),code+" preserve vehicle, resume mission GPS")
	check(world.toast==World.LIMIT_TEXT and car.position.distance_to(pts[-1])<3.5,code+" end of road")
	check(world.mission.transcript==first and world.mission.goal().is_equal_approx(target),code+" optional detour")
	for i in 465:
		key(KEY_S,true)
		await physics_frame
		if bay.tile_at(car.position)==area:
			break
	coast()
	check(bay.tile_at(car.position)==area,code+" drive out")
	print("STOP ",code," → ",area,"  ",next.title,"  max step ",snappedf(jump,.001))

func walk_across():
	# M17 has no countdown or pursuit. Run from the ruins all the way to
	# Millennium before collecting anything, then walk back to the job.
	await mount("m17")
	var bay = world.zone.bay
	var scope: Vector3 = world.mission.point([4,0])
	var original: Array = world.mission.pins.map(func(p):return p.at)
	var road: Dictionary = bay.roads.filter(func(r):return r.a=="millennium" and r.b=="eridu")[0]
	var home: Vector3 = road.points[-1]+Vector3.RIGHT*5
	world.crew.reset_position(home)
	for to_left in [true,false]:
		world.yaw = PI*.5 if to_left else -PI*.5
		var destination: String = "millennium" if to_left else "eridu"
		var finish: Vector3 = road.points[0]-Vector3.RIGHT*5 if to_left else home
		world.landmark = finish
		var previous: Vector3 = world.crew.body.position
		var step := 0.0
		for i in 1210:
			key(KEY_W,true)
			key(KEY_SHIFT,true)
			await physics_frame
			var pos: Vector3 = world.crew.body.position
			step = maxf(step,previous.distance_to(pos))
			previous = pos
			if pos.distance_to(finish)<1.4:
				break
		coast()
		check(world.zone.id==destination and world.crew.body.position.distance_to(finish)<2, "on foot "+destination)
		check(step<.21 and not world.rides.mounted(),"no warp on foot")
		check(world.mission.step=="collect" and world.mission.count==0,"no unsolicited progress")
		check(world.mission.point([4,0])==scope and original==world.mission.pins.map(func(p):return p.at),"fixed addresses")
		check(world.roam.pins.is_empty() and not world.roam.available,"no extra jobs")

func map_test():
	if hud:
		hud.hide()
	var page := CityMap.new()
	page.app = self
	root.add_child(page)
	page.configure("")
	var m = world.mission
	check(page.outing and not page.mobile,"mission map mode")
	var destination: Vector3 = m.goal()
	world.freeze(true)
	await snap("expedition_map",4)
	page.accept("enter")
	check(not returned,"no quick travel in a live run")
	page.accept("site_orbit")
	check(returned and world.destination()==world.zone.bay.sites.orbit.at,"visit chosen site")
	page.accept("clear")
	check(world.destination()==destination and m.goal()==destination,"restore assignment")
	world.freeze(false)
	page.free()
	if hud:
		hud.show()

func finish_terminal(kind: String) -> void:
	world.crew.reset_position(world.mission.goal())
	world.press(KEY_F,true)
	await physics_frame
	await physics_frame
	await process_frame
	check(mode==kind,"requested "+kind)
	mode = ""
	world.freeze(false)
	# Simulate the puzzle result here. Both full campaigns play it by input.
	world.mission.response(true,93)
	await snap("stage_"+kind,52)

func routes() -> void:
	var m = world.mission
	await finish_terminal("signal")
	check(m.step=="relay" and m.pins.size()==3,"three broadcast stops")
	var targets: Array = m.pins.map(func(pin):return pin.at)
	var bay = world.zone.bay
	check(targets[0]==bay.sites.relay.at and targets[1]==bay.sites.orbit.at and bay.region(targets[2])=="sunny","signal itinerary")
	world.crew.reset_position(targets[1])
	world.press(KEY_F,true)
	await physics_frame
	await physics_frame
	check(m.count==0 and m.goal()==targets[0] and "先接通" in m.hint,"detours do not reorder the relay")
	if hud:
		hud.hide()
		var page := CityMap.new()
		page.app = self
		root.add_child(page)
		page.configure("")
		await snap("relay_map",6)
		page.free()
		hud.show()
	world.crew.reset_position(targets[0]-Vector3.RIGHT*7)
	world.yaw = -PI*.5
	await snap("tide_station",25)
	for p in targets:
		world.crew.reset_position(p)
		world.press(KEY_F,true)
		await physics_frame
		await physics_frame
	check(m.transcript==["signal","relay"] and m.count==3,"only the declared steps are reported")

func artwork() -> void:
	var m = world.mission
	await finish_terminal("photo")
	check(m.step=="tag" and m.pins.size()==3,"three freely ordered tags")
	var places: Array = m.pins.map(func(p):return world.zone.bay.region(p.at))
	check(places==["trinity","sunny","abydos"],"B02 districts")
	var stops: Array = m.pins.map(func(p):return p.at)
	for i in [2,0,1]:
		var here: Vector3 = stops[i]
		world.crew.reset_position(here)
		if i==2:
			world.yaw = PI
			world.pitch = -.12
		world.press(KEY_F,true)
		await physics_frame
		await physics_frame
		if i==2:
			await snap("dune_paint",29)
	check(m.transcript==["photo","tag"] and m.count==3,"B02 completes in a different order")

func run():
	session.slot = 1
	if not headless:
		hud = preload("res://src/ui/Hud.gd").new()
		hud.app = self
		root.add_child(hud)
	await walk_across()
	await mount("m18")
	var bay = world.zone.bay
	check(bay.tiles.size()==6 and bay.sites.size()==6,"six extensions")
	for area in bay.exits:
		check(bay.exits[area].size()==4,area+" no missing street")
	await map_test()
	var counts: int = bay.network.get_point_count()
	for code in bay.sites:
		var site: Dictionary = bay.sites[code]
		for other in bay.sites:
			if code==other:
				continue
			var path: PackedVector3Array = bay.route(world.zone,site.at,bay.sites[other].at)
			check(path.size()>20 and path[0]==site.at and path[-1]==bay.sites[other].at,"route "+code+" / "+other)
			check(bay.network.get_point_count()==counts,"temporary nodes released")
		await scenery(code,site)
	check(world.visited.size()==6,"complete bay tour")
	# A conversation is purely local and must not consume the job objective.
	world.rides.leave()
	var host: Dictionary = bay.sites.relay.lookout.point
	world.crew.reset_position(host.at+Vector3.FORWARD*1.84)
	await physics_frame
	await physics_frame
	check("小玉" in world.hint(),"local guest")
	world.press(KEY_F,true)
	await snap("pier_chat",8)
	check(world.radio[0]=="Kotama" and world.mission.step=="signal" and not mode,"job independent of chat")
	await mount("m18")
	await routes()
	session.board.access.districts = ["sunny","abydos","gehenna","trinity"]
	await mount("b02")
	await physics_frame
	await physics_frame
	bay = world.zone.bay
	check(not bay.route(world.zone,world.crew.body.position,bay.sites.orbit.at),"locked pier excluded")
	check(bay.route(world.zone,world.crew.body.position,bay.sites.dunes.at).size()>25,"open southern road")
	await artwork()
	if hud:
		hud.free()
	world.free()
	await process_frame
	if not failures:
		print("PASS M17 on foot both ways, M18 driving six plazas in and out, 30 routes, capped roads, live map, M18 order, B02 locks and free-order murals")
	quit(1 if failures else 0)
