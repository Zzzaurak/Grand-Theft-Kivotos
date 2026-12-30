extends "res://tests/Harness.gd"
var failures := 0

func check(ok: bool, context: String) -> void:
	if not ok:
		print("FAIL ",context)
		failures += 1

func run():
	if not headless:
		hud = preload("res://src/ui/Hud.gd").new()
		hud.app = self
		root.add_child(hud)
	await obstacles()
	await encounters()
	if hud:
		hud.free()
	world.free()
	await process_frame
	if not failures:
		print("PASS street and bridge breakables, live debris, fountain and all ten encounter scenes")
	quit(1 if failures else 0)

func obstacles():
	await mount("m22")
	var objects = world.street_props
	var tank = world.rides.current
	var start: int = objects.items.size()
	check(start>=10,"bridge roadblocks")
	tank.position = objects.items.front().at+Vector3.BACK*2.08
	tank.speed = 8.0
	await snap("roadblock",5)
	check(objects.items.size()<start and world.fight.streak>0,"tank through barrier")
	var bits: Array = objects.find_children("*","RigidBody3D",false,false)
	check(bits.size()>=3 and bits.front().linear_velocity.length()>2.0,"impulse")
	for item in bits:
		check(item.collision_mask==1 and item.collision_layer==0,"debris hits road only")
	await mount("sunny")
	objects = world.street_props
	world.rides.call_ride("heavy")
	var hydrant: Dictionary = objects.items.filter(func(item):return item.hydrant).front()
	var pos: Vector3 = hydrant.at
	var target := pos+Vector3.UP*.66
	world.fight._surprise(target,0)
	check(objects.smashed==0 and world.patrol.cooldown==0,"fireworks do not trigger their own pursuit cooldown")
	world.focus_on(target)
	world.fight.focus.clear()
	world.fight.focus_point = target
	world.fight._primary()
	check(objects.smashed==0,"no pre-impact breakage")
	await snap("water",39)
	check(objects.smashed>0 and objects.find_children("*","CPUParticles3D",false,false).size()>0,"hydraulic spray")
	check(world.patrol.upload>0,"witness response")
	var previous: int = objects.smashed
	objects.blast(target,.17)
	check(objects.smashed==previous,"destroyed once")
	for n in 2:
		objects.blast(objects.items.front().at,1.42)
	check("driver" in world.highlights and "streak" in world.highlights,"combo feedback")
	for n in 264:
		await physics_frame
	check(objects.find_children("*","RigidBody3D",false,false).is_empty(),"debris expiry")
	check(objects.find_children("*","CPUParticles3D",false,false).is_empty(),"spray expiry")
	for id in ["m00","m23"]:
		await mount(id)
		check(world.street_props.items.size()>=3,id+" interactive road")

func encounters():
	for i in range(1,11):
		var id := "e%02d"%i
		await mount(catalog.districts[id])
		var roam = world.roam
		roam.available = [id]
		roam._roll()
		var event: Dictionary = roam.event
		var host: Node3D = event.node
		check(event.value==id and host.display!=null,"event set "+id)
		world.crew.reset_position(event.at+host.basis.z*4.1)
		world.focus_on(event.at+Vector3.UP*.91)
		roam.event_clock = .02
		await snap(id,20)
		check(roam.event.node==host and host.greeted,"hold nearby event "+id)
		check(world.radio.front()==catalog.story[id].guest and host.age>.15,"in-character greeting "+id)
		world.crew.reset_position(event.at+host.basis.z*22)
		await physics_frame
		await physics_frame
		check(not is_instance_valid(host),"release past scene "+id)
