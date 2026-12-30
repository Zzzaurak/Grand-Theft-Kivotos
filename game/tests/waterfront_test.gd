extends "res://tests/bay_test.gd"
## Start at the two ends of each approach. No position correction during a
## run: the actual vehicle and character controllers have to clear the arcade,
## the rail opening, both changes of gradient and the lower landing.
var drives := 0
var samples := 0
var sampled_routes := 0
var closed := false

func back():
	closed=true
var mesh_points := 0

func _remove_car() -> void:
	coast()
	if world.rides.mounted():
		var ride = world.rides.current
		world.rides.leave()
		world.rides._remove(ride)

func _approach(r: Dictionary, outgoing: bool, id: int):
	_remove_car()
	var zone = world.zone
	var axis: Vector3 = r.axis if outgoing else -r.axis
	var start: Vector3 = r.porch if outgoing else r.toe-axis*2.5
	var goal: Vector3 = r.toe+axis*2.6 if outgoing else r.porch
	var title := "%s %d %s"%[r.area,id,"down" if outgoing else "up"]
	world.crew.reset_position(zone.grounded(start))
	world._crossing()
	world.yaw=atan2(-axis.x,-axis.z)
	var style := "car" if outgoing else "heavy"
	var car = world.rides.park(style,zone.grounded(start),world.yaw)
	world.rides.enter(car)
	world.landmark=zone.grounded(goal)
	await physics_frame
	await physics_frame
	check(car.position.distance_to(start)<1.,title+" start "+str(car.position))
	check(world.gps.visible,title+" GPS from "+str(start)+" to "+str(goal))
	var last: Vector3 = car.position
	var largest := 0.
	var gap := 0.
	var passed := false
	key(KEY_W,true)
	for frame in 640:
		key(KEY_W,true)
		await physics_frame
		var pos: Vector3 = car.position
		largest=maxf(largest,last.distance_to(pos))
		gap=maxf(gap,absf(pos.y-zone.height(pos)))
		last=pos
		if (goal-pos).dot(axis)<.13:
			passed=true
			break
		if frame>75 and car.is_on_wall() and car.get_position_delta().length()<.001:
			break
	coast()
	check(passed and world.rides.current==car,title+" stopped "+str(car.position)+" expected "+str(goal))
	check(largest<.85 and gap<.69,title+" step / lift "+str(Vector2(largest,gap)))
	check(zone.id==r.area and world.toast!=World.LIMIT_TEXT,title+" no travel or false limit")
	if passed: drives+=1
	peak_gap=maxf(peak_gap,gap)
	worst_step=maxf(worst_step,largest)
	print("LANE ",title," ",car.position," lift=",snappedf(gap,.001)," passed=",passed)

func _walk(r: Dictionary) -> void:
	_remove_car()
	var zone = world.zone
	var dir: Vector3 = r.axis
	world.crew.reset_position(zone.grounded(r.porch))
	world._crossing()
	world.yaw=atan2(-dir.x,-dir.z)
	key(KEY_W,true)
	key(KEY_SHIFT,true)
	var jumped := false
	var lift := 0.
	var passed := false
	for frame in 825:
		key(KEY_W,true)
		key(KEY_SHIFT,true)
		await physics_frame
		var pos: Vector3 = world.crew.body.position
		if not jumped and pos.distance_to(r.top)<2.5:
			jumped=true
			world.press(KEY_SPACE,true)
		if jumped:
			lift=maxf(lift,pos.y-zone.height(pos))
		if (pos-r.toe).dot(dir)>2.:
			passed=true
			break
	coast()
	check(passed and lift>.54 and world.crew.body.is_on_floor(),"sprint and jump "+r.area+" "+str(world.crew.body.position))
	world.rides.call_ride("car")
	await physics_frame
	world.rides.leave()
	# The foot position must stay on the same quay as the parked car.
	var here: Vector3 = world.crew.body.position
	check(zone.bay.region(here)==r.area and absf(zone.height(here)-here.y)<.12,"dismount "+r.area)
	world.rides._remove(world.rides.parked[-1])

func _audit(bay) -> void:
	for r in bay.waterfront.ramps:
		var pts: PackedVector3Array = r.points
		for i in pts.size()-1:
			for step in 4:
				var p := pts[i].lerp(pts[i+1],(step+.11)*.25)
				var hit: Dictionary = world.zone.wall(p+Vector3.UP*.55,p-Vector3.UP*.42)
				check(hit and absf(hit.position.y-p.y)<.018,"deck "+str(p))
				check(bay.region(p)==r.area and bay.valid(p,1.55),"road width "+str(p))
				check(absf(bay.height(p)-p.y)<.014,"road height "+str(p))
				samples+=1
	for key in bay.waterfront.stops:
		var dest: Vector3 = bay.waterfront.stops[key]
		check(bay.valid(dest,2.2) and bay.region(dest)==key,key+" address "+str(dest))
		for area in bay.centers:
			var path: PackedVector3Array = bay.route(world.zone,bay.centers[area]+Vector3.UP*.06,dest,1.12)
			check(path.size()>3 and path[-1].is_equal_approx(dest),area+" to "+key)
			var back: PackedVector3Array = bay.route(world.zone,dest,bay.centers[area]+Vector3.UP*.06)
			check(back.size()>3 and back[0].is_equal_approx(dest),key+" to "+area)
		for other in bay.waterfront.stops:
			if other==key: continue
			var path: PackedVector3Array = bay.route(world.zone,dest,bay.waterfront.stops[other],1.12)
			check(path.size()>5 and path[0].is_equal_approx(dest) and path[-1].is_equal_approx(bay.waterfront.stops[other]),key+" across "+other)
		world.crew.reset_position(dest)
		world._crossing()
		world.landmark=bay.centers[key]+Vector3.UP*.06
		world.gps.update(1.)
		check(world.gps.visible,"ground GPS "+key)
		if world.gps.visible:
			var faces: PackedVector3Array=world.gps.surface.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for point in faces:
				var hit: Dictionary = world.zone.wall(point+Vector3.UP*.19,point-Vector3.UP*.22)
				check(hit and absf(point.y-hit.position.y-.079)<.035,key+" GPS placement "+str(point))
				mesh_points+=1

func _survey(bay) -> void:
	var coast = bay.waterfront
	for area in coast.banks:
		var bank = coast.banks[area]
		for walk in bank.walks:
			for p in walk:
				check(bay.valid(p,.31) and bay.region(p)==area,"safe walk "+str(p))
		for x in range(0,bank.size.x,10):
			for z in range(0,bank.size.y,10):
				var at: Vector2 = bank.rect.position+Vector2(x,z)
				if bank.clearance(at)<1.79: continue
				var start: Vector3=bank.location(at)
				if coast.ramp_at(start): continue
				var path: PackedVector3Array=bay.route(world.zone,start,bay.centers[area]+Vector3.UP*.06,1.12)
				check(path.size()>3,"exit from "+str(start))
				for i in path.size()-1:
					var a := path[i]
					var b := path[i+1]
					var steps := ceili(a.distance_to(b)/.6)
					for j in steps:
						var p := a.lerp(b,float(j)/steps)
						if not bay.valid(p,1.12):
							check(false,"short cut across a wall "+str(p))
							break
				sampled_routes+=1
	print("INFO ",sampled_routes," return routes clear for a car")

func _map(bay) -> void:
	var page := CityMap.new()
	page.app=self
	root.add_child(page)
	page.configure("")
	var rect := page.LOCAL.grow(-27)
	for area in bay.waterfront.stops:
		closed=false
		var target: Vector3=bay.waterfront.stops[area]
		var mouse := page.MAP.point(target,page.view,rect)
		page.mark_at(mouse)
		check(closed and target.distance_to(world.landmark)<.01,"map diamond "+area)
		page._scale(2,mouse)
		page.accept("clear")
		closed=false
		page.mark_at(mouse)
		check(closed and target.distance_to(world.landmark)<.01,"zoomed diamond "+area)
		page._scale(-2,mouse)
		page.accept("clear")
	var water := page.MAP.point(Vector3(121,0,126),page.view,rect)
	page.mark_at(water)
	check(not world.landmark.is_finite(),"no water waypoint")
	page.free()

func _oblique(door: Dictionary) -> void:
	_remove_car()
	var axis: Vector3=door.axis
	var pos: Vector3=door.top-axis*9.-axis.cross(Vector3.UP)*.29
	world.crew.reset_position(world.zone.grounded(pos))
	world._crossing()
	world.yaw = atan2(-axis.x,-axis.z)-.031
	world.rides.enter(world.rides.park("car",world.zone.grounded(pos),world.yaw))
	for tick in 240:
		key(KEY_W,world.rides.current.speed<6.8)
		await physics_frame
		if (world.crew.body.position-door.top).dot(axis)>2.8: break
	check((world.crew.body.position-door.top).dot(axis)>2.8,"slow angled entry "+door.area)
	_remove_car()

func run():
	session.slot=1
	session.board.access.districts=["sunny"]
	await mount("sunny")
	var bay = world.zone.bay
	check(bay.waterfront.streets.size()==6 and bay.waterfront.ramps.size()==25,"waterfront entrances")
	for key in bay.waterfront.stops:
		var p: Vector3 = bay.waterfront.stops[key]
		var path: PackedVector3Array = bay.route(world.zone,world.crew.body.position,p)
		check((key=="sunny")==bool(path.size()) and bay.valid(p,.51)==(key=="sunny"),"unlock "+key)
	session.board.access.districts=District.ZONES.duplicate()
	await physics_frame
	await physics_frame
	_map(bay)
	_survey(bay)
	_audit(bay)
	await _oblique(bay.waterfront.streets.sunny[5])
	await _oblique(bay.waterfront.streets.millennium[1])
	for i in bay.waterfront.ramps.size():
		var r: Dictionary = bay.waterfront.ramps[i]
		await _approach(r,true,i)
		await _approach(r,false,i)
	_remove_car()
	for key in bay.waterfront.streets:
		await _walk(bay.waterfront.streets[key][0])
	for area in District.ZONES:
		await mount(area)
		var anchored = world.zone.bay
		if area!="eridu":
			world.crew.reset_position(anchored.waterfront.stops[area])
			await physics_frame
			var meeting: Vector3=world.roam._waterside()
			check(world.region_title()==anchored.waterfront.NAMES[area],area+" street name")
			check(meeting.is_finite() and anchored.valid(meeting,2.5) and anchored.region(meeting)==area,"street event in "+area)
		for key in anchored.waterfront.stops:
			var at: Vector3 = anchored.waterfront.stops[key]
			check(anchored.valid(at,1.7) and anchored.region(at)==key,"origin "+area+" / "+key)
			var hit: Dictionary=world.zone.wall(at+Vector3.UP*.3,at-Vector3.UP*.25)
			check(hit and absf(hit.position.y-at.y)<.1,"ground "+area+" / "+key)
	world.free()
	await process_frame
	if not failures:
		print("PASS %d waterfront drives, %d ramp checks, %d GPS vertices, %d return routes, 2 angled approaches, 6 runs and jumps, 6 origins, max step %.3f m lift %.3f m"%[drives,samples,mesh_points,sampled_routes,worst_step,peak_gap])
	quit(1 if failures else 0)
