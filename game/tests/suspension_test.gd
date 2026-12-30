extends "res://tests/Harness.gd"
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		printerr("FAIL ",message)
		failures += 1

func advance(ride, axes: Vector2, count: int, drift := false) -> void:
	for i in count:
		await physics_frame
		ride.drive(1./60,axes,false,drift,ride.heading)
		world._follow(1./60)

func place(kind: String, point: Vector3, heading := .0):
	if world.rides.mounted():
		var old = world.rides.current
		world.rides.leave()
		world.rides._remove(old)
	world.crew.reset_position(world.zone.grounded(point))
	world.yaw = heading
	world.rides.call_ride(kind)
	await advance(world.rides.current,Vector2.ZERO,5)
	return world.rides.current

func run():
	await mount("sunny")
	world.set_physics_process(false)
	var car = await place("car",Vector3(0,0,-49))
	var stopped: float = world.distance
	await advance(car,Vector2.UP,30)
	check(car.model.suspension.x<-.025 and car.model.rotation.x<0,"acceleration pitch")
	check(world.camera.fov>56 and world.distance>stopped+.1,"chase arm and FOV")
	var speed: float = car.speed
	await advance(car,Vector2.DOWN,12)
	check(car.model.suspension.x>.025,"brake dive")
	await advance(car,Vector2.UP,32)
	await advance(car,Vector2(.72,-1),7,true)
	check(car.drift and absf(car.model.suspension.y)>.046,"drift roll")
	await advance(car,Vector2.ZERO,96)
	check(car.model.suspension.length()<.005,"spring returns to rest")
	var ramp = world.zone.bay.roads[0]
	var tank = await place("heavy",ramp.points[10])
	await advance(tank,Vector2.UP,30)
	check(tank.speed<speed,"heavy acceleration")
	var deck: float = world.zone.height(tank.position)
	check(tank.model.grade.x<-.1 and absf(tank.model.global_position.y-deck)<.085,"level hull on incline")
	check(absf(tank.shadow.global_position.y-deck)<.1 and tank.shadow.rotation.x<-.1,"slope shadow")
	await advance(tank,Vector2.ZERO,105)
	tank.recoil(true)
	await advance(tank,Vector2.ZERO,4)
	check(tank.model.suspension.x<-.028 and tank.model.crown.position!=tank.model.turret_home,"gun and chassis recoil")
	await advance(tank,Vector2.ZERO,50)
	check(tank.model.suspension.length()<.002,"recoil settles")
	car = await place("car",ramp.points[23],PI)
	await advance(car,Vector2.UP,20)
	check(car.model.grade.x>.1,"descent")
	await advance(car,Vector2.RIGHT,29)
	check(absf(car.model.grade.y)>.09,"turn across ramp")
	world.zone.bay.set_access(["sunny"])
	car = await place("car",Vector3(0,0,-41))
	var peak := 0.0
	var dive := 0.0
	for i in 110:
		await advance(car,Vector2.UP,1)
		peak = maxf(peak,car.impact)
		dive = maxf(dive,car.model.suspension.x)
	check(peak>.42 and dive>.04 and car.position.z> -56,"wall impulse and deceleration")
	world.zone.bay.set_access(District.ZONES.duplicate())
	var traffic = world.rides.traffic
	traffic._commuter(world.zone.bay.gates[0])
	var bus = traffic.crossing.node
	var start: Vector3 = bus.position
	for i in 335:
		await physics_frame
		traffic.update(1./60)
	check(bus.position.distance_to(start)>48 and bus.model.grade.x>.12,"traffic descends ramp")
	check(absf(bus.model.global_position.y-world.zone.height(bus.position))<.04,"traffic ground contact")
	world.rides.leave()
	world.crew.reset_position(bus.position+bus.basis.z*5)
	world.press(KEY_H,true)
	for i in 42:
		await physics_frame
		traffic.update(1./60)
	check(traffic.crossing.speed<.1 and world.rides.nearest()==bus,"stop and hail on incline")
	world.press(KEY_V,true)
	traffic.update(1./60)
	check(world.rides.current==bus and not traffic.crossing,"commandeer commuter")
	await mount("m19")
	var host := Vector3(5,.06,-18)
	var turn: Vector3 = world.zone.waypoint(Vector3(-.31,.1,-.55),host,1.94)
	check(turn.distance_to(host)<2.25 and world.zone.is_clear(turn,1.94),"staging beside curb host")
	await mount("m24")
	world.set_physics_process(false)
	var boss = world.mission.arena.boss
	world.patrol.hit(boss,boss.hp,Vector3.ZERO)
	check(world.fight.hit_stop>.08 and world.fight.kick>.24,"shield impact")
	world.fight.accent(.021,.09)
	check(world.fight.hit_stop>.08,"weaker hit cannot erase shield impact")
	world.free()
	await process_frame
	if not failures:
		print("PASS mass, acceleration, braking, drift, impact, grade, shadow, camera, bridge traffic, recoil and M24 hit stop")
	quit(1 if failures else 0)
