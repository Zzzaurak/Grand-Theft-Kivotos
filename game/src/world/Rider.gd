extends Node3D
# Retarget the supplied riding cut-in once, then solve the elbows and knees
# against the moving pedals in the frame's coordinates.
const Models = preload("res://src/world/Models.gd")
const SADDLE := Vector3(0,.698,-.153)
const AXLE := Vector3(0,.2459,-.0929)
const CRANK := .1208
static var posture := {}
var model: Node3D
var actor := ""
var rig: Skeleton3D
var cycling := true
var radius := .2333
var phase := 0.0
var roll := 0.0
var feet := []
var hands := []
var rest := Transform3D.IDENTITY
var offset := Transform3D.IDENTITY
var crank: Node3D
var wheels := []
var pedals := []
var seat := SADDLE
var grips: Array[Vector3] = []

static func _relative(obj: Node3D, root: Node3D) -> Transform3D:
	var result := obj.transform
	var cursor := obj.get_parent()
	while cursor!=root:
		if cursor is Node3D:
			result = cursor.transform*result
		cursor = cursor.get_parent()
	return result

func _read_posture() -> void:
	if posture:
		return
	var reference := Models.character("Shiroko (Riding)")
	add_child(reference)
	var player := Models.idle(reference,["Exs_Cutin"])
	player.seek(.24,true)
	player.pause()
	var skeleton: Skeleton3D = reference.find_children("*","Skeleton3D",true,false)[0]
	for i in skeleton.get_bone_count():
		var bone := skeleton.get_bone_name(i)
		if bone.begins_with("Bip001 ") and "eye" not in bone and "Xtra" not in bone:
			posture[bone] = skeleton.get_bone_pose_rotation(i)
	reference.free()

func setup(bike: bool) -> void:
	cycling = bike
	if cycling:
		crank = get_parent().find_child("Crank",true,false)
		for wheel in ["FrontWheel","RearWheel"]:
			wheels.append(get_parent().find_child(wheel,true,false))
		for pedal in ["LeftPedal","RightPedal"]:
			pedals.append(get_parent().find_child(pedal,true,false))
	else:
		# These anchors are stored next to the steering column in Blender.
		seat = get_parent().find_child("DriverSeat",true,false).position
		for grip in ["LeftGrip","RightGrip"]:
			grips.append(get_parent().find_child(grip,true,false).position)
	_read_posture()

func dress(id: String) -> void:
	if actor==id:
		return
	actor = id
	if model:
		model.free()
	model = Models.character(id)
	add_child(model)
	var player := Models.idle(model, ["Cafe_Idle","Formation_Idle","Normal_Idle"])
	player.seek(.12,true)
	player.pause()
	for mesh in model.find_children("*","MeshInstance3D",true,false):
		if "Weapon" in mesh.name or "Outline" in mesh.name or "Outlline" in mesh.name or "GamePad" in mesh.name or "Cycle" in mesh.name or "brush" in mesh.name:
			mesh.hide()
	rig = model.find_children("*","Skeleton3D",true,false)[0]
	var before := _relative(rig,self)
	offset = before.affine_inverse()
	var a := .57 if cycling else .0
	var basis := Basis(Vector3(0,-sin(a),cos(a)),Vector3.RIGHT,Vector3(0,cos(a),sin(a)))
	rest = Transform3D(basis.scaled(Vector3.ONE*1.52),seat)
	# Most rigs begin at the pelvis. Others (including Kei) have a rotated,
	# translated animation root above it. Seat the hips in both hierarchies.
	var parent := rig.get_bone_parent(rig.find_bone("Bip001 Pelvis"))
	if parent>=0:
		rest = rest*rig.get_bone_global_pose(parent).affine_inverse()
	feet.clear()
	hands.clear()
	for side in [" L "," R "]:
		var leg := _chain(side,["Thigh","Calf","Foot"])
		leg.basis = (before.basis*rig.get_bone_global_pose(leg.c).basis).orthonormalized()
		feet.append(leg)
		hands.append(_chain(side,["UpperArm","Forearm","Hand"]))
	for bone: String in posture:
		var b := rig.find_bone(bone)
		if b>=0 and (cycling or "Arm" in bone or "Hand" in bone or "Finger" in bone):
			rig.set_bone_pose_rotation(b,posture[bone])
	animate(0.0,0.0)

func _chain(side: String, names: Array) -> Dictionary:
	var ids: Array = names.map(func(n):return rig.find_bone("Bip001"+side+n))
	var a: int = ids[0]
	var b: int = ids[1]
	var c: int = ids[2]
	var left := _point(a).distance_to(_point(b))
	var right := _point(b).distance_to(_point(c))
	return {"a":a,"b":b,"c":c,"left":left,"right":right,
		"base":rig.get_bone_pose_rotation(a),"hinge":rig.get_bone_pose_rotation(b)}

func _point(id: int) -> Vector3:
	return rig.get_bone_global_pose(id).origin

func _orient(id: int, rotation: Quaternion) -> void:
	var basis := rig.get_bone_global_pose(rig.get_bone_parent(id)).basis.orthonormalized()
	rig.set_bone_pose_rotation(id,(basis.get_rotation_quaternion().inverse()*rotation).normalized())

func _aim(a: int, b: int, dest: Vector3) -> void:
	var dir := _point(b)-_point(a)
	var goal := dest-_point(a)
	if dir.length_squared()<.00001 or goal.length_squared()<.00001:
		return
	var change := Quaternion(dir.normalized(),goal.normalized())
	var rotation := rig.get_bone_global_pose(a).basis.orthonormalized().get_rotation_quaternion()
	_orient(a,change*rotation)

func _reach(chain: Dictionary, target: Vector3, pole: Vector3, frame: Transform3D) -> void:
	var goal := frame.affine_inverse()*target
	var guide := frame.basis.inverse()*pole
	rig.set_bone_pose_rotation(chain.a,chain.base)
	rig.set_bone_pose_rotation(chain.b,chain.hinge)
	var origin := _point(chain.a)
	var axis := origin.direction_to(goal)
	var distance := clampf(origin.distance_to(goal),.002,chain.left+chain.right-.0001)
	var along: float = (chain.left*chain.left-chain.right*chain.right+distance*distance)/(2*distance)
	var bend := sqrt(maxf(0,chain.left*chain.left-along*along))
	var elbow := origin+axis*along+guide.slide(axis).normalized()*bend
	_aim(chain.a,chain.b,elbow)
	_aim(chain.b,chain.c,goal)
	if chain.has("basis"):
		_orient(chain.c,(frame.basis.inverse()*chain.basis).orthonormalized().get_rotation_quaternion())

func animate(dt: float, speed: float) -> void:
	if not model:
		return
	if not cycling and dt>0:
		return
	var frame := rest
	if cycling:
		roll = fmod(roll+speed*dt/radius,TAU)
		phase = fmod(phase+clampf(speed*.92,-7.2,12.5)*dt,TAU)
		crank.rotation.x = phase
		for wheel in wheels:
			wheel.rotation.x = roll
		frame.origin += Vector3(.009*sin(phase),.006*cos(phase*2),0)
	model.transform = frame*offset*Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*1.52),Vector3.ZERO)
	for i in 2:
		var side := 1.0 if i==0 else -1.0
		var pedal := AXLE+Vector3(.105,CRANK*cos(phase),CRANK*sin(phase))*side
		if cycling:
			pedals[i].position = pedal
		var ankle := pedal+Vector3(.021*side,.091,-.042)
		var bar := Vector3(.173*side,.65,.365)
		if not cycling:
			ankle = rest.origin+Vector3(.14*side,-.26,.4)
			bar = grips[i]
		_reach(feet[i],ankle,Vector3(.31*side,0,1),frame)
		_reach(hands[i],bar,Vector3(.83*side,-.8,-1),frame)
