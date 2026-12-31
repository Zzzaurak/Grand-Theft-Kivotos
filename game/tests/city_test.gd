extends "res://tests/Harness.gd"

var problems := 0

func verify(condition: bool, label: String) -> void:
	if not condition:
		print("FAIL ",label)
		problems += 1

func verify_solo(message: String) -> void:
	var crew = world.crew
	var active := 0
	for actor in crew.members:
		if actor.is_visible_in_tree():
			active += 1
			verify(actor==crew.active and actor.model.is_visible_in_tree(),message+" selected model")
		if actor!=crew.active:
			verify(not actor.can_process(),message+" inactive rigs suspended")
	verify(active==(0 if world.rides.mounted() else 1),message+" only one model")
	verify(crew.body.collision_layer==(0 if world.rides.mounted() else 2),message+" collision")
	if world.rides.mounted() and world.rides.current.kind in ["car","bike","van"]:
		var rider = world.rides.current.rider
		verify(rider.is_visible_in_tree() and rider.actor.begins_with(crew.active.data.id),message+" one driver")

func run():
	hud = preload("res://src/ui/Hud.gd").new()
	hud.app = self
	root.add_child(hud)
	for zone in District.ZONES:
		await mount(zone)
		var traffic = world.rides.traffic
		if zone=="eridu":
			verify(traffic.fleet.is_empty(),"ruins have no shuttles")
			continue
		var locals: Array=world.crowd.walkers.filter(func(w):return not w.has("lane"))
		verify(locals.size()==28,zone+" seven pedestrians per block")
		for w in locals:
			var point: Vector3=w.node.position
			verify(minf(absf(point.x),absf(point.z))>7.,zone+" no intersection walkers")
		verify(traffic.fleet.size()==4,zone+" four circuits")
		var kinds := {}
		for bus in traffic.fleet:
			kinds[bus.node.kind] = true
			verify(bus.node.model.wheels.size()>=4,"spinning wheels")
			for i in 200:
				var pos: Vector3 = traffic.sample(bus,i*.02*traffic.quarter)
				if not world.zone.is_clear(pos,1.44):
					verify(false,zone+" obstructed traffic route at "+str(pos))
					break
		verify(kinds.size()==4,zone+" diverse traffic")
		if zone=="sunny":
			verify(kinds.has_all(["car","patrol","taxi"]),"Sunny fleet")
		elif zone in ["gehenna","millennium","abydos"]:
			verify(kinds.has("convoy") and (kinds.has("light") or kinds.has("heavy")),zone+" armored traffic")
		var shuttle = traffic.fleet[2]
		var taxi = shuttle.node
		world.focus_on(taxi.position+Vector3.UP)
		world.press(KEY_H,true)
		await snap(zone+"_taxi",24)
		verify(shuttle.wait>0 and shuttle.speed<.1,"stop on call")
		world.crew.reset_position(taxi.position+Vector3.RIGHT*2.7)
		await physics_frame
		world.press(KEY_V,true)
		verify(world.rides.current==taxi and not taxi.automatic,"ride taxi")
		await snap(zone+"_board",5)
		world.press(KEY_V,true)
		await physics_frame
		verify(traffic.fleet.size()==3 and traffic.vacancies.size()==1,zone+" claimed vehicle removed from circuit")
		world.crew.reset_position(Vector3(0,.06,0))
		for bus in traffic.fleet.duplicate():
			var ride = bus.node
			world.crew.reset_position(ride.position+ride.basis.x*2.6)
			world.rides.honk = 0
			world.press(KEY_H,true)
			for frame in 41:
				await physics_frame
			verify(bus.wait>0 and bus.speed<.1,zone+" stop "+ride.kind)
			world.crew.reset_position(ride.position+ride.basis.x*2.18)
			world.press(KEY_V,true)
			verify(world.rides.current==ride and not ride.automatic,zone+" commandeer "+ride.kind)
			if world.rides.mounted():
				world.press(KEY_V,true)
			await physics_frame
		verify(traffic.fleet.is_empty() and traffic.vacancies.size()==4,zone+" all routes claimed")
		world.crew.reset_position(Vector3(0,.06,0))
		world.camera.position = Vector3(0,2,0)
		world.camera.rotation = Vector3.ZERO
		traffic._replace(13.0,Vector3.ZERO)
		verify(traffic.fleet.size()==4 and not taxi.automatic,zone+" distant replacements only")
		for bus in traffic.fleet:
			verify(bus.node.position.length()>=24,zone+" replacement clear of player")
	options.quality=false
	await mount("sunny")
	var occupied: Dictionary={}
	for w in world.crowd.walkers:
		if w.has("lane"): continue
		var side := floori(4.*w.dist/w.length)
		occupied[Vector3(w.center.x,side,w.center.z)]=true
	verify(occupied.size()==16,"medium quality covers all four sides of each block")
	options.quality=true
	await mount("m23")
	var stage = world.mission.arena
	for id in ["air","front","link"]:
		stage._launch_lane(id)
		for n in 64:
			await physics_frame
		await snap("split_"+id)
		if id=="air":
			verify(world.crew.body.position.y>3.32,"raised deck")
		for i in 5:
			world.press(KEY_1+i,true)
			verify(world.crew.selected==i,"free switching on "+id)
			verify_solo(id+str(i))
		stage.link_done()
		verify_solo("return from "+id)
	for id in ["m12","m20","sunny"]:
		await mount(id)
		var crew = world.crew
		verify_solo(id+" start")
		world.press(KEY_ALT,true)
		world.press(KEY_2,true)
		world.press(KEY_ALT,false)
		verify(crew.selected==1,id+" wheel")
		world.press(KEY_C,true)
		crew.active.magazine = 2
		crew.active.cooldown = 4
		crew.body.velocity = Vector3(-3,5,1)
		var pose: Transform3D = crew.body.transform
		var speed: Vector3 = crew.body.velocity
		world.press(KEY_E,true)
		verify(crew.selected==2 and crew.active.crouch,id+" keep stance")
		verify(crew.body.transform==pose and crew.body.velocity==speed,id+" no teleport")
		world.press(KEY_T,true)
		verify(crew.selected==1 and crew.active.magazine==2 and crew.active.cooldown==4,id+" return & stats")
		verify_solo(id+" swapping")
		crew.hit(9999)
		verify(crew.selected==2 and not crew.available(1),id+" auto replacement")
		world.press(KEY_2,true)
		verify(crew.selected==2,id+" cannot select stunned")
		verify_solo(id+" hit")
	for kind in ["bike","car","van"]:
		world.rides.call_ride(kind)
		for i in [0,3,4]:
			world.press(KEY_1+i,true)
			verify_solo(kind+" change driver")
		world.rides.leave()
		verify_solo(kind+" leave")
	if not problems:
		print("PASS city circuits, mixed traffic, solo player, free swaps, driver, stun and all three lanes")
	world.free()
	await process_frame
	quit(0 if not problems else 1)
