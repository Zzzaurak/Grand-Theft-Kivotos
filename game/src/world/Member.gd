extends Node3D
const Models = preload("res://src/world/Models.gd")
const JumpPose = preload("res://src/world/JumpPose.gd")

var index := 0
var data := {}
var present := true
var model: Node3D
var ap: AnimationPlayer
var legs: AnimationPlayer
var jump: JumpPose
var stride := ""
var ready_pose := ""
var state := ""
var outfit := false
var idle_time := 0.0
var pose_time := 0.0
var cooldown := 0.0
var delay := 0.0
var charge := 0
var magazine := 0
var reload_time := 0.0
var hp := 0.0
var maximum := 100.0
var stunned := 0.0
var safe := 0.0
var quiet := 0.0
var crouch := false
var pointing := false
var skeleton: Skeleton3D
var right_hand := -1
static var lob_animation: Animation

func build(id: int, config: Dictionary, test_level: int, available: bool) -> void:
	index = id
	data = config
	present = available
	maximum = float(config.hp) + test_level*18.0
	hp = maximum
	magazine = config.max
	name = config.id
	set_active(false)

func set_active(value: bool) -> void:
	visible = value
	process_mode = Node.PROCESS_MODE_INHERIT if value else Node.PROCESS_MODE_DISABLED
	pose_time = 0
	idle_time = 0
	pointing = false
	if value:
		if not model:
			_load_model()
		_air_pose(false,0)
		state = ""
		_move_pose(0)
		ap.advance(0)

func change_outfit(maid: bool) -> void:
	if not present or index==4 or outfit==maid:
		return
	outfit = maid
	if model:
		model.free()
		model = null
	if visible:
		set_active(true)

func _load_model() -> void:
	var asset: String = data.id + (" (Maid)" if outfit else "")
	model = Models.character(asset)
	add_child(model)
	ap = Models.animation(model)
	skeleton = model.find_children("*","Skeleton3D",true,false)[0]
	right_hand = skeleton.find_bone("Bip001 R Hand")
	stride = "Move_Ing" if ap.has_animation("Move_Ing") else "ST_Move_Ing"
	ready_pose = "Normal_Idle" if ap.has_animation("Normal_Idle") else "ST_Idle"
	jump = JumpPose.new()
	skeleton.add_child(jump)
	legs = _leg_layer()

func toss() -> void:
	if not ap.has_animation_library("Gift"):
		if not lob_animation:
			var reference := Models.character("Shiroko")
			lob_animation = Models.animation(reference).get_animation("Public01")
			reference.free()
		var layer := AnimationLibrary.new()
		layer.add_animation("Lob",Models.retarget(skeleton,ap,lob_animation,false))
		ap.add_animation_library("Gift",layer)
	pose(["Gift/Lob"],.8)

func hand_position() -> Vector3:
	if right_hand>=0:
		return skeleton.global_transform*skeleton.get_bone_global_pose(right_hand).origin
	return global_position+Vector3.UP

func _leg_layer() -> AnimationPlayer:
	var lower := AnimationPlayer.new()
	model.add_child(lower)
	lower.root_node = lower.get_path_to(ap.get_node(ap.root_node))
	lower.process_priority = ap.process_priority + 1
	var library := AnimationLibrary.new()
	if ap.has_animation(stride):
		var clip: Animation = ap.get_animation(stride).duplicate()
		for i in range(clip.get_track_count()-1,-1,-1):
			var path := clip.track_get_path(i)
			var bone := str(path.get_subname(0)) if path.get_subname_count()==1 else ""
			if clip.track_get_type(i) != Animation.TYPE_ROTATION_3D or not Models.leg_joint(bone):
				clip.remove_track(i)
		clip.loop_mode = Animation.LOOP_LINEAR
		library.add_animation("Stride",clip)
	lower.add_animation_library("",library)
	return lower

func control(body: CharacterBody3D, direction: Vector3, speed: float, dt: float, yaw: float, aim: bool, leap: bool) -> void:
	if not present:
		return
	var moving := direction.length_squared()>.01
	var run := Vector3(body.velocity.x,0,body.velocity.z).move_toward(direction*speed,dt*29.0)
	var floor_speed := -2.0 if body.is_on_floor() else (body.velocity.y-dt*20.8)
	if leap and body.is_on_floor() and stunned<=0:
		floor_speed = JumpPose.TAKEOFF
	body.velocity = run+Vector3.UP*floor_speed
	body.move_and_slide()
	_air_pose(not body.is_on_floor() and stunned<=0,body.velocity.y)
	pointing = aim or delay>.0 or pose_time>0
	if pointing:
		body.rotation.y=lerp_angle(body.rotation.y,yaw+PI,1-exp(-dt*30))
	elif moving:
		body.rotation.y=lerp_angle(body.rotation.y,atan2(direction.x,direction.z),1-exp(-dt*17))
	if moving or pointing or crouch or stunned>0 or not body.is_on_floor():
		idle_time = 0
	else:
		idle_time += dt
	_move_pose(Vector2(body.velocity.x,body.velocity.z).length())

func _air_pose(airborne: bool, vertical_speed: float) -> void:
	jump.follow(airborne,vertical_speed)
	# Pitch around the hips, carrying the hands and their weapon together.
	rotation.x = jump.pitch
	position.z = -.5*sin(jump.pitch)

func _move_pose(speed: float) -> void:
	var pace := clampf(speed/4.15,.62,1.4)
	if not jump.active and speed>.18 and (pointing or pose_time>0) and stunned<=0 and legs.has_animation("Stride"):
		if not legs.is_playing():
			legs.play("Stride",.07)
		legs.speed_scale = pace
	elif legs.is_playing():
		legs.stop(true)
	if pose_time>0:
		return
	var clip := ready_pose
	var rate := 1.0
	if stunned>0:
		clip = "Vital_Dying_ing" if ap.has_animation("Vital_Dying_ing") else "Vital_Dying_Ing"
	elif jump.active:
		clip = ready_pose
	elif speed>.18 and not pointing:
		clip = stride
		rate = pace
	elif crouch and ap.has_animation("Kneel_Idle"):
		clip = "Kneel_Idle"
	elif idle_time>=8.5 or outfit and not pointing and speed<.18:
		clip = "Cafe_Idle"
	if state!=clip or not ap.is_playing():
		state = Models.play(ap,[clip,ready_pose,"Formation_Idle","Cafe_Idle"],true,1.0,.085)
	ap.speed_scale = rate

func pose(clips: Array, duration: float) -> void:
	if not present:
		return
	idle_time = 0.0
	pose_time = duration
	state = Models.play(ap, clips, false, 1, .05)
	if state!="":
		ap.speed_scale = clampf(ap.get_animation(state).length/maxf(duration,.1),.6,4.0)

func tick(dt: float, field: bool, dev: Dictionary) -> void:
	if not present:
		return
	delay = maxf(0,delay-dt)
	pose_time = maxf(0,pose_time-dt)
	safe = maxf(0,safe-dt)
	quiet += dt
	cooldown = maxf(0,cooldown-dt*(1+.08*maxi(0,dev.code-1)))
	if reload_time > 0:
		reload_time = maxf(0,reload_time-dt*(1.55 if field else 1.0))
		if reload_time==0:
			magazine = data.max
			pose_time = 0
			if index==3:
				charge = mini(2,charge+1)
	if stunned>0:
		stunned = maxf(0,stunned-dt)
		if stunned<=0:
			recover()
	elif quiet>5.0:
		hp = minf(maximum,hp+dt*(6.5+dev.test*1.35))

func recover() -> void:
	hp = maximum
	safe = 2.0
	stunned = 0
	pose_time = 0
	magazine = data.max
	reload_time = 0
	quiet = 0

func begin_reload() -> void:
	if reload_time>0 or magazine>=data.max or stunned>0 or cooldown>data.cd-.55:
		return
	reload_time = data.reload
	pose(["Kneel_Reload" if crouch else "Normal_Reload","Normal_Reload"],reload_time)

func take_hit(points: float) -> bool:
	if safe>0 or stunned>0:
		return false
	hp = maxf(0,hp-points*(.53 if crouch else 1.0))
	idle_time = 0
	quiet = 0
	safe = .50
	if hp<=0:
		stunned = 15
		reload_time = 0
		pose(["Vital_Death","Vital_Dying_ing","Vital_Dying_Ing"],1.18)
		return true
	return false

func use_primary() -> bool:
	if stunned>0 or delay>0 or reload_time>0 or cooldown>data.cd-.56:
		return false
	if magazine<=0:
		begin_reload()
		return false
	delay = data.delay
	magazine -= 1
	if index==3:
		charge = mini(2,charge+1)
	pose(["Kneel_Attack_Ing" if crouch else "Normal_Attack_Ing","Normal_Attack_Ing"],maxf(delay,.31))
	return true
