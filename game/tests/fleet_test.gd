extends "res://tests/Harness.gd"
const Ride = preload("res://src/world/Ride.gd")
const WHEELS := {"light":14,"heavy":20,"sweeper":12,"enforcer":14,"van":4,"patrol":4,
	"convoy":4,"car":4,"taxi":4,"heli":0,"bike":0}
var failures := 0

func verify(ok: bool, context: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ",context)

func run():
	await mount("abydos")
	world.set_physics_process(false)
	for asset in WHEELS:
		check_model(asset)
	await immediate_replacement()
	await drive_and_switch()
	await patrol()
	await air_spacing("m22")
	await air_spacing("m23")
	world.free()
	await process_frame
	if not failures:
		print("PASS imported fleet, wheel travel, tracks, paint, driver grips, turrets and air patrol")
	quit(1 if failures else 0)

func check_model(asset: String) -> void:
	var model := Ride.vehicle(asset)
	var parked := Ride.vehicle(asset)
	world.add_child(model)
	world.add_child(parked)
	verify(model.find_children("*","Skeleton3D",true,false).is_empty(),asset+" no actor rig")
	var body: MeshInstance3D = model.find_child("Frame" if asset=="bike" else "Chassis",true,false)
	verify(body!=null and body.get_active_material(0).albedo_texture!=null,asset+" original textured mesh")
	verify(model.wheels.size()==WHEELS[asset],asset+" independent axles")
	verify(model.beacons.size()==(2 if asset in ["patrol","heli"] else 0),asset+" light bar")
	if model.beacons:
		model.flash_lights(.1,true)
		var first := model.beacons[0].emission_energy_multiplier
		model.flash_lights(.2,true)
		verify(model.beacons[0].emission_energy_multiplier<first and model.beacons[1].emission_energy_multiplier==first,asset+" alternate")
	if asset in Ride.INFO:
		verify(not model.panels.is_empty(),asset+" paintable")
		for style in ["sakura","lagoon","voltage","midnight","stock"]:
			model.apply_finish(style)
			for i in model.panels.size():
				var surface: Dictionary = model.surfaces[i]
				var fitted: Material = surface.mesh.get_active_material(surface.index)
				verify(fitted==model.panels[i] if style=="stock" else fitted is ShaderMaterial,asset+" fitted wrap "+style)
				var other: Dictionary = parked.surfaces[i]
				verify(other.mesh.get_active_material(other.index)==parked.panels[i],asset+" isolated paint")
	model.roll(.21,.045)
	for i in model.wheels.size():
		var wheel := model.wheels[i]
		var distance := .21-.045*wheel.position.x
		verify(is_equal_approx(wheel.rotation.x*model.radii[i],distance),asset+" rolling "+str(wheel.name))
		var center := wheel.get_aabb().get_center()
		verify(Vector2(center.y,center.z).length()<.031,asset+" concentric axle "+str(wheel.name))
	if asset in ["light","heavy","sweeper","enforcer"]:
		verify(model.treads.size()==2,asset+" both tracks")
		verify(model.muzzle!=null,asset+" muzzle")
		var left := model.treads[0].uv1_offset.y
		var right := model.treads[1].uv1_offset.y
		verify(not is_equal_approx(left,right) and left>0 and right>0,asset+" turn differential")
		for mat in parked.treads:
			verify(mat.uv1_offset.is_zero_approx(),asset+" parked tracks still")
	if asset=="sweeper":
		verify(model.brushes.size()==2 and model.brushes[0].rotation.y*model.brushes[1].rotation.y<0,"opposing sweep brushes")
	if asset in ["light","heavy","enforcer"]:
		verify(model.crown and model.muzzle.get_parent()==model.crown,asset+" gun follows turret")
		var before := model.muzzle.global_position
		model.crown.rotation.y = PI*.5
		verify(model.muzzle.global_position.x>1 and before.z>1,asset+" gun turns toward target")
		if asset=="light":
			verify(model.crown.find_child("Mascot",true,false)!=null,"mascot attached to hatch")
	model.roll(-.21,-.045)
	for wheel in model.wheels:
		verify(absf(wheel.rotation.x)<.0001,asset+" reverse")
	parked.free()
	model.free()

func immediate_replacement():
	world.rides.call_ride("light")
	for n in 10:
		await physics_frame
		world.rides.current.drive(1./60,Vector2.ZERO,false,false,0.)
	var at: Vector3 = world.rides.current.position
	world.rides.leave()
	world.rides.call_ride("heavy")
	# Physics can run again before the old ride's queue_free is processed.
	for n in 4:
		world.rides.current.drive(1./60,Vector2.ZERO,false,false,0.)
		var next: Vector3 = world.rides.current.position
		verify(at.distance_to(next)<.1,"replace parked ride at street level "+str(next))
		await physics_frame
	world.rides.leave()
	world.crew.reset_position(Vector3(0,.04,24))

func check_driver(ride: Ride) -> void:
	var driver := ride.rider
	var rig := driver.rig
	var pelvis := ride.to_local(rig.global_transform*rig.get_bone_global_pose(rig.find_bone("Bip001 Pelvis")).origin)
	verify(pelvis.distance_to(driver.seat)<.02,driver.actor+" hips anchored")
	for i in driver.hands.size():
		var hand = driver.hands[i]
		var grip := ride.to_local(rig.global_transform*rig.get_bone_global_pose(hand.c).origin)
		if driver.cycling:
			verify(Vector2(grip.y-.65,grip.z-.365).length()<.05,driver.actor+" on handlebars")
		else:
			verify(grip.distance_to(driver.grips[i])<.036,ride.kind+" "+driver.actor+" on steering wheel "+str(grip))
	ride.repaint("lagoon")
	for obj in driver.model.find_children("*","MeshInstance3D",true,false):
		for index in obj.mesh.get_surface_count():
			verify(obj.get_surface_override_material(index)==null,driver.actor+" unchanged during repaint")

func drive_and_switch():
	for kind in ["bike","car","van"]:
		world.rides.call_ride(kind)
		for costume in [false,true]:
			world.crew.set_outfit(costume)
			for i in (4 if costume else 5):
				world.crew.select(i)
				await physics_frame
				check_driver(world.rides.current)
				verify(world.rides.current.rider.actor.ends_with(" (Maid)")==costume,"match driver outfit")
		world.crew.set_outfit(false)
		verify(not world.rides.current.rider.actor.ends_with(" (Maid)"),"change outfit while seated")
	world.rides.call_ride("heavy")
	var tank: Ride = world.rides.current
	var start := tank.position
	for frame in 22:
		await physics_frame
		tank.drive(1.0/60,Vector2.UP,false,false,PI/3)
	verify(start.distance_to(tank.position)>.3,"driving")
	verify(absf(tank.model.crown.rotation.y-PI/3)<.08,"turret tracks aim independently")
	verify(tank.model.treads[0].uv1_offset.y>0,"driving scrolls treads")
	world.rides.leave()

func patrol():
	for kind in ["light","heavy","convoy","patrol","heli"]:
		var enemy = world.patrol.spawn(kind,Vector3(0,.06,0),90,false)
		var expected: String = {"light":"sweeper","heavy":"enforcer"}.get(kind,kind)
		verify(enemy.vehicle.style==expected,kind+" pursuit model")
		await physics_frame
		enemy.tick(.025)
		if kind=="heli":
			verify(absf(enemy.rotor.rotation.y)>.1 and absf(enemy.tail.rotation.x)>.1,"both rotors")
			var source: Vector3 = enemy.lamp.to_global(Vector3.UP*.5)
			verify(source.distance_to(enemy.searchlight.global_position)<.001,"searchlight follows nose")
			verify(absf(enemy.lamp.to_global(Vector3.DOWN*.5).y)<.005,"searchlight reaches street")
			world.crew.reset_position(Vector3(-3,.04,15))
			enemy.tick(.05)
			var spot: Vector3 = enemy.lamp.to_global(Vector3.DOWN*.5)
			verify(spot.distance_to(Vector3(-3,0,15))<.006,"light tracks moving target")
			verify(enemy.light_pool.global_position.distance_to(spot+Vector3.UP*.069)<.006,"pool follows beam")
			enemy.retreat()
			enemy.tick(.1)
			verify(not enemy.lamp.visible and not enemy.light_pool.visible and world.has_node("Exhaust"),"black smoke on departure")
		else:
			verify(absf(enemy.vehicle.wheels[0].rotation.x)>.01,kind+" pursuit drive")

func air_spacing(stage: String):
	await mount(stage)
	world.set_physics_process(false)
	world.patrol.reset()
	var group := []
	var player: Vector3 = world.crew.body.position
	var nearest := INF
	var widest := 0.0
	var pitch := 0.0
	var dt := 1.0/60
	for i in 5:
		group.append(world.patrol.spawn("heli",player,100,i>=3))
	for frame in 480:
		# Replace the first, then the second aircraft out of spawn order.
		if frame==120 or frame==240:
			var index := 0 if frame==120 else 1
			group[index].hp = 0
			group[index] = world.patrol.spawn("heli",player,100,false)
		world.elapsed += dt
		player.z -= dt*(19.375 if stage=="m22" else 5.0)
		player.x = 4*sin(frame*dt)
		for craft in group:
			craft.age += dt
			craft._hover(dt,player)
		for i in group.size():
			var center: Vector3 = group[i].rotor.global_position
			pitch = maxf(pitch,absf(group[i].model.rotation.x))
			widest = maxf(widest,absf(center.x))
			for j in i:
				var delta: Vector3 = center-group[j].rotor.global_position
				nearest = minf(nearest,Vector2(delta.x,delta.z).length())
	verify(nearest>7.0,stage+" rotor clearance "+str(nearest))
	verify(pitch>.06 and pitch<.27,stage+" flight pitch "+str(pitch))
	if stage=="m22":
		verify(widest<7.3,"clear of bridge cables "+str(widest))
