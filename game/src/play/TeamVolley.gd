extends Node3D
# Four non-interactive guests flank the one controlled member. The controller,
# player collision shape, cooldowns and membership stay with Crew.
const Models = preload("res://src/world/Models.gd")
const STRIKE := .64
const FINISH := 1.94
var world
var target: Vector3
var elapsed := 0.0
var guests := []
var forward := Vector3.FORWARD
var side := Vector3.RIGHT
var camera_start: Transform3D
var fov_start: float

func gather(parent, at: Vector3) -> void:
	world = parent
	target = at
	position = world.crew.body.position
	forward = (target-position)*Vector3(1,0,1)
	forward = forward.normalized() if forward.length_squared()>.01 else Vector3.FORWARD
	side = forward.cross(Vector3.UP)
	camera_start = world.camera.global_transform
	fov_start = world.camera.fov
	world.release_inputs()
	world.crew.body.velocity = Vector3.ZERO
	world.crew.body.rotation.y = atan2(forward.x,forward.z)
	world.crew.body.show()
	world.patrol.clear_hazards()
	world.fight.cut_in = 0
	world.radio_time = 0
	world.toast_time = 0
	if is_instance_valid(world.fight.support):
		world.fight.support.hide()
	world.crew.active.pose(["Normal_Attack_Ing","ST_Attack_Ing","Formation_Idle"],1.55)
	for member in world.crew.members:
		if member==world.crew.active:
			continue
		var rank: float = [-2.0,-1.0,1.0,2.0][guests.size()]
		var point := side*rank*1.52+forward*(.44+.46*absf(rank))
		var actor := Models.character(member.data.id)
		add_child(actor)
		actor.position = point
		var facing := target-actor.global_position
		actor.rotation.y = atan2(facing.x,facing.z)
		var ap := Models.idle(actor,["Normal_Attack_Ing","ST_Attack_Ing","Formation_Idle"])
		if ap:
			ap.seek(.09*member.index,true)
		Models.blob(actor,.42)
		var color: Color = Models.PALETTE[member.index]
		world.effects.ring(actor,Vector3.UP*.06,.54,Color(color,.83),.044)
		world.effects.wave(actor.global_position+Vector3.UP*.16,1.15,color)
		guests.append({"actor":actor,"point":point,"id":member.index,"rank":rank})
		actor.scale = Vector3.ONE*.01

func _salvo(from: Vector3, i: int) -> void:
	var color: Color = Models.PALETTE[i]
	world.effects.flash(from,color,.62,.16)
	world.effects.trace(from,target,color,.235,1.02)
	world.effects.trace(from+Vector3.UP*.055,target,Color.WHITE,.066,.69)

func advance(dt: float) -> bool:
	var previous := elapsed
	elapsed += dt
	var pull := smoothstep(.0,.51,elapsed)*(1-smoothstep(1.52,FINISH,elapsed))
	var camera_pos := position-forward*6.28+side*(.8-.76*elapsed)+Vector3.UP*2.82
	var aim := position+forward*7.2+Vector3.UP*1.52
	var pose := Transform3D(Basis.looking_at(aim-camera_pos),camera_pos)
	world.camera.global_transform = camera_start.interpolate_with(pose,pull)
	world.camera.fov = lerpf(fov_start,51.0,pull)
	var firing := previous<STRIKE and elapsed>=STRIKE
	for guest in guests:
		var actor: Node3D = guest.actor
		var t := smoothstep(0.0,.36,elapsed-.06*absf(guest.rank))
		var out := smoothstep(1.49,1.89,elapsed)
		actor.position = guest.point-forward*(1.0-t)*1.14+Vector3.UP*(1-t)*.45
		actor.scale = Vector3.ONE*maxf(.001,t*(1.0-out)*1.52)
		if firing:
			_salvo(actor.global_position+Vector3.UP*1.04+actor.basis.z*.66,guest.id)
	if firing:
		_salvo(position+Vector3.UP*1.06+forward*.68,world.crew.selected)
		world.sfx("light")
		world.effects.wave(target,5.4,Color.WHITE,.74,true)
	if previous<.96 and elapsed>=.96:
		world.sfx("boom")
		world.effects.flash(target,Color("ffe2b3"),4.13,.25)
		for i in 5:
			world.effects.burst(target+side*(i-2)*.92,Models.PALETTE[i],12,2.38)
	return elapsed>=FINISH
