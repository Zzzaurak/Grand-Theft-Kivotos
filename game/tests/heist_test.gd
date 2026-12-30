extends "res://tests/Harness.gd"
var failures := 0

func check(ok: bool, context: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ",context)

func run():
	if not headless:
		hud = preload("res://src/ui/Hud.gd").new()
		hud.app = self
		root.add_child(hud)
	await robbery()
	await intercept()
	await infiltration(false)
	await infiltration(true)
	if hud:
		hud.free()
	world.free()
	await process_frame
	if not failures:
		print("PASS F01 bag, vault, cases and bike, convoy drop and pickup, smoke, lure, exposure and diverted report")
	quit(1 if failures else 0)

func robbery():
	await mount("faust")
	var m = world.mission
	var heist = m.bank
	check(m.step=="mask" and not heist.paper_bag.visible,"Hifumi meets the crew")
	world.crew.reset_position(heist.team.position+Vector3(0,0,1.97))
	world.yaw = 0
	world.pitch = -.08
	world.press(KEY_F,true)
	await snap("faust",51)
	check(heist.paper_bag.is_visible_in_tree() and heist.masks.is_visible_in_tree(),"Faust and Shiroko masks")
	check(heist.posing and not world.crew.body.visible,"masked crew shot")
	await snap("faust_after",59)
	check(m.step=="vault" and not m.allows_rides(),"walk to the bank")
	world.crew.reset_position(m.goal()+Vector3.BACK*1.83)
	world.yaw = 0
	await snap("vault",15)
	world.press(KEY_F,true)
	await physics_frame
	await physics_frame
	check(mode=="puzzle","vault input")
	mode = ""
	world.freeze(false)
	m.response(false,0)
	check(m.step=="vault" and m.playing and m.transcript==["mask"],"retry at the same vault")
	m.response(true,94)
	await snap("vault_open",95)
	check(heist.opening and heist.drops.size()==3 and m.pins.is_empty(),"case reveal before markers")
	await snap("cases",54)
	check(world.camera.position.z > heist.DOOR.z+.39,"camera stays in front of the vault")
	check(m.step=="collect" and m.pins.size()==3 and heist.hinge.rotation.y < -1.6,"opening vault")
	for p in m.pins.duplicate():
		world.crew.reset_position(p.at)
		await physics_frame
		await physics_frame
	await snap("handyman",55)
	check(m.step=="wave","Handyman 68")
	for i in 220:
		if m.step=="escape":
			break
		for foe in world.patrol.foes.duplicate():
			if foe.tracked and foe.alive():
				world.patrol.hit(foe,500,m.where())
		await physics_frame
	await snap("rideaway",32)
	check(world.rides.mounted() and world.rides.current.kind=="bike" and m.course.rival!=null,"Shiroko riding escort")
	check(m.transcript==["mask","vault","collect","wave"],"bank action order")
	var aim: Vector3 = world.rides.current.position+Vector3.UP*1.41
	var eye: Vector3 = world.camera.position
	var space = world.get_world_3d().direct_space_state
	var layer := District.CAMERA_LAYER
	check(space.intersect_ray(PhysicsRayQueryParameters3D.create(aim,eye,layer)).is_empty(),"palm clear of bike camera")
	check(not space.intersect_ray(PhysicsRayQueryParameters3D.create(aim,aim+aim.direction_to(eye)*6,layer)).is_empty(),
		"camera pulled in before palm")

func intercept():
	await mount("m05","loud")
	var m = world.mission
	world.crew.reset_position(m.course.ordered.position)
	world.press(KEY_V,true)
	await snap("intercept",57)
	check(m.step=="convoy","armed interception")
	var old_cash: int = session.workshop.studio.cash
	for guard in world.patrol.foes.duplicate():
		if guard.tracked:
			world.patrol.hit(guard,240,m.where())
	check(m.cargo.size()==3,"two armored trucks drop three cases")
	await snap("budget",62)
	check(m.step=="collect" and m.pins.size()==3,"shared collection")
	for item in m.pins.duplicate():
		check(item.piece.position.distance_to(item.at+Vector3.UP*.76)<.15,"landed case")
		check(world.zone.is_clear(item.at,1.8),"pickup reachable")
		world.rides.current.position = item.at
		await physics_frame
		await physics_frame
	check(m.transcript==["ride","convoy","collect"] and m.pins.is_empty(),"three cases counted once")
	check(session.workshop.studio.cash==old_cash,"no local reward")

func infiltration(use_lure: bool):
	await mount("m10")
	world.press(KEY_L,true)
	await snap("boarding",54)
	var m = world.mission
	var f = world.fight
	var course = m.course
	check(m.quiet() and m.step=="stealth" and world.crew.dress,"quiet entry")
	if use_lure:
		world.press(KEY_B,true)
	check(f.chosen==(3 if use_lure else 1),"quiet gift")
	world.press(KEY_G,true)
	await physics_frame
	world.press(KEY_G,false)
	await snap("lure" if use_lure else "fog",105)
	check(f.amount==5 and m.quiet(),"silent throw")
	var sensor: Dictionary = course.sensors.front()
	if use_lure:
		check(sensor.distracted and course.lure_time>0,"distracted")
		check(sensor.actor.position.distance_to(course.lure.position)<7,"walk to bait")
	else:
		check(f.fog>0 and f.obscured(sensor.actor.position),"sensor in smoke")
	world.crew.reset_position(sensor.actor.position)
	course.exposure = .4
	for n in 17:
		await physics_frame
	check(course.exposure<.31 and sensor.ring.scale.x<.5,"protected crossing")
	if use_lure:
		world.press(KEY_K,true)
	else:
		f.clear_fog()
		course.exposure = .999
		world.crew.reset_position(sensor.actor.position)
		await physics_frame
		await physics_frame
	check(m.step=="wave" and m.transcript==["disguise","alarm"],"preserve A prefix, then B")
	check(not world.crew.dress and not f.charging and not f.fog and course.sensors.is_empty() and not course.lure,"clean diversion")
