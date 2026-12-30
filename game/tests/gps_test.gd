extends "res://tests/Harness.gd"
var failures := 0
var samples := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		printerr("FAIL ",message)
		failures += 1

func verify(label: String) -> void:
	var gps = world.gps
	check(gps.visible and gps.route.size()>=2 and gps.surface.get_surface_count()==1,label+" mesh")
	if not gps.visible or not gps.surface.get_surface_count():
		return
	var data: Array = gps.surface.surface_get_arrays(0)
	var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
	var last := -1.0
	for i in vertices.size():
		var p := vertices[i]
		var floor_hit: Dictionary = world.zone.wall(p+Vector3.UP*.15,p-Vector3.UP*.28)
		check(floor_hit and p.y-floor_hit.position.y<.14 and p.y-floor_hit.position.y>.018,label+" decal at "+str(p))
		check(uv[i].y>=last,label+" distance order")
		last = uv[i].y
		samples += 1
	check(last>1 and gps.paint.shader==gps.FLOW,label+" flow")

func run():
	await mount("sunny")
	if not headless:
		hud = preload("res://src/ui/Hud.gd").new()
		hud.app = self
		root.add_child(hud)
	var bay = world.zone.bay
	world.landmark = bay.centers.millennium
	await snap("gps_on_foot",5)
	verify("to campus")
	check(world.gps.route.size()>24,"junction path to remote zone")
	world.rides.call_ride("car")
	for road in bay.roads:
		world.rides.current.position = road.points[5]+Vector3.UP*.24
		var dir: Vector3 = road.points[5].direction_to(road.points[8])
		world.rides.current.heading = atan2(-dir.x,-dir.z)
		world.yaw = world.rides.current.heading
		world.landmark = road.points[-3]
		await snap("gps_"+road.a+"_"+road.b,12)
		verify(road.b)
	world.landmark = Vector3.INF
	await physics_frame
	await physics_frame
	check(not world.gps.visible and not world.gps.route,"remove destination")
	await mount("m22")
	await snap("gps_bridge",8)
	verify("bridge course")
	var pin: Dictionary = world.mission.pins[0]
	check(not pin.node.find_children("*","MeshInstance3D",true,false).any(
		func(m):return m.mesh is TorusMesh or m.mesh is CylinderMesh),"no floating checkpoints")
	check(pin.node.get_child(0).mesh is PlaneMesh,"ground brackets")
	# Exercise both dual routes and all three finale offers without forging
	# a network completion. dispatch_test covers the actual server flow.
	for id in ["m05","m25"]:
		var entry := catalog.find_entry(session.board,id)
		if not entry:
			entry = {"key":id,"district":"sunny","choice":{"Available":{}}}
			session.board.entries.append(entry)
		var plans := [choice("m05","quiet"),choice("m05","loud")] if id=="m05" else catalog.ENDINGS.map(func(e):return choice(e))
		entry.choice.Available.options = plans.map(func(plan):return {"plan":plan})
		session.board.history.cleared = catalog.games.keys().filter(func(k):return k!=id)
		await mount("sunny")
		var story: Dictionary = world.roam.story
		check(story and story.value==id,"recommended "+id)
		if not story:
			continue
		world.crew.reset_position(story.at+Vector3.RIGHT)
		await physics_frame
		await physics_frame
		for plan in plans:
			check(story.offer.plan==plan,"cycle "+id)
			world.press(KEY_K,true)
	if hud:
		hud.free()
	world.free()
	await process_frame
	if not failures:
		print("PASS ",samples," vertex-to-road checks, route flow, dismissal, M22 and street choice cycling")
	quit(1 if failures else 0)
