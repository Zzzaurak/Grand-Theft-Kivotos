extends "res://tests/Harness.gd"

var failures := 0

func check(ok: bool, context: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ",context)

func run():
	# Use the open approach road without civilian traffic changing the
	# distance to the player between the advance and the shooting drill.
	await mount("m00")
	world.set_physics_process(false)
	for student in ["Yuuka","Tsurugi","JTF Mob","Moe","Karin","Rio","Kanna","Kirino"]:
		await student_drill(student)
	await mount("sunny")
	world.set_physics_process(false)
	await cannon("light")
	await cannon("heavy")
	await matrix()
	world.free()
	await process_frame
	if not failures:
		print("PASS student stride, windup, shot, sidestep, shell flight, recoil and Kei's native field")
	quit(1 if failures else 0)

func student_drill(student: String):
	var player: Vector3 = world.crew.body.position
	var foe = world.patrol.spawn(student,player+Vector3.FORWARD*13)
	var origin: Vector3 = foe.position
	foe.shoot = 2
	for frame in 18:
		foe.tick(1./60)
		foe.ap.advance(1./60)
	check(origin.distance_to(foe.position)>.8 and foe.ap.current_animation in foe.RUN,student+" actual movement")
	foe.shoot = .12
	foe.tick(.016)
	check(foe.ap.current_animation in foe.AIM,student+" windup "+foe.ap.current_animation)
	var anchor: Vector3 = foe.position
	foe.tick(.12)
	check(foe.ap.current_animation in foe.FIRE and world.patrol.shots.size()==1,student+" fire animation")
	for frame in 15:
		foe.tick(1./60)
	check(foe.position.is_equal_approx(anchor),student+" feet planted")
	for frame in 21:
		foe.tick(1./60)
	check(absf(foe.position.x-anchor.x)>.17,student+" strafe")
	world.patrol.reset()
	await process_frame

func cannon(style: String):
	world.crew.reset_position(Vector3(0,.06,22))
	world.rides.call_ride(style)
	var tank = world.rides.current
	var enemy = world.patrol.spawn("patrol",Vector3(0,.06,2),260)
	var f = world.fight
	f.focus = {"foe":enemy,"at":enemy.center()}
	f.focus_point = enemy.center()
	var muzzle: Vector3 = tank.model.muzzle.global_position
	var start: Vector3 = tank.model.crown.position
	f._primary()
	check(f.shells.size()==1 and enemy.hp==260,"delayed impact "+style)
	if f.shells:
		check(f.shells[0].node.global_position.distance_to(muzzle)<.01,"muzzle "+style)
		check(tank.model.crown.position.distance_to(start)>.1,"recoil "+style)
		f._fly_shells(.031)
		check(f.shells[0].node.global_position.distance_to(muzzle)>2,"luminous shell in flight")
		for frame in 24:
			f._fly_shells(1./60)
			await physics_frame
		check(f.shells.is_empty() and f.hit_stop>0 and Engine.time_scale==1,"local impact "+style)
		check(enemy.hp==(150 if style=="heavy" else 218),"single direct hit "+style)
		check(tank.model.crown.position.is_equal_approx(start),"recovered turret")
		tank.delay = 0
		f._primary()
		world.patrol.reset()
		await process_frame
		f._fly_shells(1)
		check(f.shells.is_empty(),"expired target")
	world.rides.leave()
	world.patrol.reset()
	await process_frame

func matrix():
	world.crew.select(4)
	var f = world.fight
	f._special()
	var field = f.support
	check(field.native and field.find_child("CH0335_Prop_Outlline*",true,false)!=null,"native prop mesh")
	check(field.find_children("*","Skeleton3D",true,false).size()==1,"no duplicate actor")
	check(field.animation.assigned_animation==field.OPEN,"open")
	for frame in 150:
		f.update(1./60)
	check(field.animation.assigned_animation==field.LOOP and f.is_boosted(world.crew.body.position),"sustain")
	check(not f.is_boosted(field.position+Vector3.RIGHT*10),"field boundary")
	for frame in 461:
		f.update(1./60)
	check(field.animation.assigned_animation==field.CLOSE,"close")
	for frame in 122:
		f.update(1./60)
	await process_frame
	check(not is_instance_valid(field) and not f.is_boosted(world.crew.body.position),"expired field")
