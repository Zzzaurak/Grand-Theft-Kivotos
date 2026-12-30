extends "res://tests/Harness.gd"

var failures := 0

func verify(ok: bool, context: String) -> void:
	if not ok:
		print("FAIL ",context)
		failures += 1

func run():
	await mount("sunny")
	world.set_physics_process(false)
	for costume in [false,true]:
		world.crew.set_outfit(costume)
		for index in (4 if costume else 5):
			world.crew.select(index)
			await jump_and_run(world.crew.active, 4.65)
	await jump_and_run(world.crew.active,7.5)
	world.crew.set_outfit(false)
	await jump_and_run(world.crew.active,3.3,true)
	await jump_in_place()
	await pedestrian_props()
	pedestrian_hits()
	await mount("sunny")
	world.set_physics_process(false)
	firework_upload()
	world.free()
	await process_frame
	if not failures:
		print("PASS ground jumps and continuous strides in 9 outfits, pedestrian footsteps, bags, hits, recovery and firework uploads")
	quit(1 if failures else 0)

func jump_and_run(actor, speed: float, aiming := false):
	var body: CharacterBody3D = world.crew.body
	world.crew.reset_position(Vector3(0,.05,18))
	world.aiming = aiming
	var label: String = str(actor.model.name)+" "+str(speed)
	var min_y := INF
	var peak := 0.0
	var vault := false
	var tucked := false
	var foot: int = actor.skeleton.find_bone("Bip001 L Foot")
	var last := Vector3.ZERO
	var stride := 0.0
	# Leave the direction held for more than one full gait after the jump.
	for frame in 116:
		await physics_frame
		world.crew.update(1.0/60,Vector3.FORWARD,speed,frame==14)
		peak = maxf(peak,body.position.y)
		if not body.is_on_floor() and frame>=14:
			vault = vault or actor.state=="Move_Jump"
			if absf(body.velocity.y)<1:
				tucked = actor.jump.active and actor.jump.tuck>.95 and not actor.legs.is_playing()
		if frame>=67:
			min_y = minf(min_y,body.position.y)
			var point: Vector3 = actor.skeleton.get_bone_global_pose(foot).origin
			if frame>67:
				stride += point.distance_to(last)
			last = point
	verify(peak>.82 and min_y<.1 and body.is_on_floor(),label+" airborne then grounded")
	verify(not vault,label+" must not vault over an imaginary wall")
	verify(tucked and not actor.jump.active,label+" tucked at apex only")
	var player: AnimationPlayer = actor.legs if aiming else actor.ap
	verify(player.is_playing() and player.get_animation(player.current_animation).loop_mode==Animation.LOOP_LINEAR,label+" looping gait")
	verify(stride>.48,label+" moving feet, got "+str(stride))
	verify(body.position.z<18-speed*1.5,label+" forward motion")

func jump_in_place():
	var crew = world.crew
	world.aiming = false
	crew.select(0)
	for frame in 12:
		await physics_frame
		crew.update(1.0/60,Vector3.ZERO,0.0,false)
	var origin: Vector3 = crew.body.position
	for frame in 94:
		await physics_frame
		if frame==12:
			crew.select(1)
		if frame==54:
			crew.active.use_primary()
		crew.update(1.0/60,Vector3.ZERO,0.0,frame in [0,44])
		if frame in [18,62]:
			verify(crew.active.jump.active and crew.lift>.8,"swap or attack at apex")
			verify(absf(crew.shadow.global_position.y-origin.y)<.1,"shadow stays on the floor")
	verify(crew.body.position.distance_to(origin)<.01,"vertical jump stays in place")
	verify(not crew.active.jump.active and crew.active.state=="Normal_Idle","idle after landing")

func pedestrian_props():
	var crowd = world.crowd
	var bags := 0
	for walker in crowd.walkers:
		var rig: Skeleton3D = walker.node.find_children("*","Skeleton3D",true,false)[0]
		var bag := rig.find_bone("bone_bag00")
		var hand := rig.find_bone("Bip001 R Hand")
		if bag>=0:
			bags += 1
		var ap: AnimationPlayer = walker.ap
		if not walker.has("lane"):
			for i in 120:
				var pos: Vector3 = crowd.sidewalk(walker,walker.length*i/120.)
				var edge := minf(absf(pos.x),absf(pos.z))
				verify(edge>8.0 and maxf(absf(pos.x),absf(pos.z))<28.0,"stay on the sidewalks")
		for clip in ["Street/Stroll","Street/Hurry","Street/Flinch","Street/Dazed","Street/Stroll"]:
			ap.play(clip,0)
			var stride := Vector2(INF,-INF)
			for frame in 12:
				ap.seek(ap.current_animation_length*frame/12.,true)
				if clip=="Street/Stroll":
					var left := rig.get_bone_global_pose(rig.find_bone("Bip001 L Foot"))
					var right := rig.get_bone_global_pose(rig.find_bone("Bip001 R Foot"))
					var ahead: float = (walker.node.global_basis.inverse()*rig.global_basis*(left.origin-right.origin)).z
					stride=Vector2(minf(stride.x,ahead),maxf(stride.y,ahead))
				for prop in ["Bip001_Weapon","bone_Phone00"]:
					var idx := rig.find_bone(prop)
					if idx>=0:
						verify(rig.get_bone_global_pose(idx).basis.x.length()<.001,"stowed "+prop)
				if bag>=0:
					var grip := rig.get_bone_global_pose(bag)
					var palm := rig.get_bone_global_pose(hand)
					verify(grip.basis.x.length()>.8 and grip.origin.distance_to(palm.origin)<.068,clip+" grip")
			if clip=="Street/Stroll":
				verify(stride.x<-.16 and stride.y>.16,"feet pass each other along local +Z on "+str(walker.node.name))
	verify(bags>0 and bags<crowd.walkers.size(),"both pedestrian rigs")
	var first = crowd.walkers.front()
	crowd.startled(first.node.position)
	verify(first.ap.current_animation=="Street/Hurry","flee")
	for step in 117:
		crowd.update(1./30)
		await physics_frame
	verify(first.ap.current_animation=="Street/Stroll","resume walk")
	# A separate instance of the same student must keep its combat rig.
	var guard := Models.character("Trinity Mob")
	root.add_child(guard)
	Models.idle(guard,["Normal_Idle"])
	var rig: Skeleton3D = guard.find_children("*","Skeleton3D",true,false)[0]
	verify(rig.get_bone_parent(rig.find_bone("bone_bag00"))==rig.find_bone("prop_root"),"independent rig")
	verify(rig.get_bone_pose_scale(rig.find_bone("Bip001_Weapon")).x>.5,"guard retains weapon")
	guard.free()

func pedestrian_hits() -> void:
	var w: Dictionary=world.crowd.walkers.front()
	var fight=world.fight
	world.crew.select(0)
	world.crew.reset_position(Vector3(0,.05,18))
	w.node.show()
	w.node.position=Vector3(0,.04,12)
	world.camera.look_at_from_position(Vector3(0,1.55,21),w.node.position+Vector3.UP*.77)
	fight._acquire()
	verify(fight.focus.get("walker",{}).get("node")==w.node,"crosshair on visible pedestrian")
	fight._primary()
	verify(w.ap.current_animation=="Street/Flinch" and w.hp<36. and world.patrol.upload>0,"primary flinch and incident")
	world.crowd.update(.4)
	verify(w.panic>0 and w.ap.current_animation=="Street/Hurry","flee after light hit")
	fight._splash(w.node.position+Vector3.UP,.95,99.)
	verify(w.ap.current_animation=="Street/Dazed" and w.hp==0 and world.patrol.knockouts==0,"blast stuns without mission credit")
	var at: Vector3=w.node.position
	for i in 140:
		world.crowd.update(1./30)
	verify(w.node.position==at,"stays put while stunned")
	for i in 12:
		world.crowd.update(1./30)
	verify(w.hp>0 and w.panic>0 and w.node.position!=at,"halo recovery")
	var ride=world.rides.park("light",Vector3(0,.06,4),0.)
	w.node.position=ride.position
	w.node.show()
	world.crowd.ram(ride)
	verify(w.stun==0,"parked car is harmless")
	ride.speed=9.
	world.crowd.ram(ride)
	verify(w.hp==0 and w.stun>0,"impact from moving tank")

func firework_upload() -> void:
	var walker: Dictionary = world.crowd.walkers.front()
	walker.node.show()
	walker.node.position = Vector3(0,.04,12)
	var point: Vector3 = walker.node.position + Vector3.UP*.72
	world.fight._surprise(point,0)
	verify(walker.stun>0,"fireworks still stun nearby pedestrians")
	verify(world.patrol.upload==0 and world.patrol.cooldown==0,"no spurious upload or cooldown")
	world.fight._primary()
	verify(world.patrol.upload>7,"the next shot starts a real upload")
	world.fight._surprise(point,0)
	verify(world.patrol.upload==0 and world.patrol.cooldown>0,"fireworks interrupt an existing upload")
