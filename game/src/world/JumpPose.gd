extends SkeletonModifier3D
# The capsule supplies all translation. Modify the animated legs after the
# weapon pose so a shot, a new outfit or a mid-air swap cannot restart the arc.
const TAKEOFF := 6.35
var left: PackedInt32Array
var right: PackedInt32Array
var tuck := 0.0
var rise := 0.0
var pitch := 0.0

func _ready() -> void:
	left = _leg("L")
	right = _leg("R")
	active = false

func _leg(side: String) -> PackedInt32Array:
	var ids := PackedInt32Array()
	for joint in ["Thigh","Calf","Foot"]:
		ids.append(get_skeleton().find_bone("Bip001 "+side+" "+joint))
	return ids

func follow(airborne: bool, vertical_speed: float) -> void:
	active = airborne
	pitch = 0.0
	if airborne:
		var phase := clampf(vertical_speed/TAKEOFF,-1,1)
		tuck = 1.0-phase*phase
		rise = maxf(phase,0)
		pitch = tuck*(.095-.19*phase)

func _process_modification() -> void:
	# Lead with the left knee, lift the trailing heel and extend both feet
	# again on the way down. All nine rigs flex about the local Z axis.
	_bend(left,30*tuck+7*rise,-52*tuck-11*rise,12*tuck)
	_bend(right,9*tuck-6*rise,-62*tuck-15*rise,24*tuck)

func _bend(joints: PackedInt32Array, thigh: float, calf: float, foot: float) -> void:
	var rig := get_skeleton()
	var angles := [thigh,calf,foot]
	for i in joints.size():
		var bone := joints[i]
		var rotation := rig.get_bone_pose_rotation(bone)
		rig.set_bone_pose_rotation(bone,rotation*Quaternion(Vector3.BACK,deg_to_rad(angles[i])))
