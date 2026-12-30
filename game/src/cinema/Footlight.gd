extends RefCounted
## Pose-aware contact for walkers in the game and photo mode.
## Keep the supplied skin, expression tracks and gameplay materials intact.
const PORTRAIT := preload("res://src/cinema/portrait.gdshader")
const CONTACT := preload("res://src/cinema/contact.gdshader")
const MAP := preload("res://assets/world/lamplight.png")
var rig: Skeleton3D
var shadow: MeshInstance3D
var feet := Vector2i(-1,-1)

static func costume(actor: Node3D) -> void:
	for part in actor.find_children("*","MeshInstance3D",true,false):
		for slot in part.mesh.get_surface_count():
			var origin = part.get_active_material(slot)
			if not (origin is StandardMaterial3D and origin.albedo_texture):
				continue
			if origin.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				continue
			var piece: String = origin.resource_name.rsplit("_",true,1)[-1].to_lower()
			if not piece in ["body","hair","gamepad","bag","weapon"]:
				continue
			var paint := ShaderMaterial.new()
			paint.shader=PORTRAIT
			paint.set_shader_parameter("fabric",origin.albedo_texture)
			paint.set_shader_parameter("tint",origin.albedo_color)
			paint.set_shader_parameter("locks",piece=="hair")
			paint.set_shader_parameter("light_map",MAP)
			part.set_surface_override_material(slot,paint)

func _init(actor: Node3D) -> void:
	# Some visits carry a separate prop skeleton ahead of the student.
	for skeleton: Skeleton3D in actor.find_children("*","Skeleton3D",true,false):
		var left := skeleton.find_bone("Bip001 L Foot")
		var right := skeleton.find_bone("Bip001 R Foot")
		if left>=0 and right>=0:
			rig=skeleton
			feet=Vector2i(left,right)
			break
	if not rig: return
	shadow=MeshInstance3D.new()
	shadow.name="SoleContact"
	var ground := PlaneMesh.new()
	ground.size=Vector2(1.38,1.38)
	var wash := ShaderMaterial.new()
	wash.shader=CONTACT
	wash.render_priority=2
	shadow.mesh=ground
	shadow.material_override=wash
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.position.y=.004
	shadow.layers=2
	actor.add_child(shadow)

func stamp() -> void:
	if not rig: return
	var local := shadow.global_transform.affine_inverse()*rig.global_transform
	shadow.set_instance_shader_parameter("left_sole",local*rig.get_bone_global_pose(feet.x).origin)
	shadow.set_instance_shader_parameter("right_sole",local*rig.get_bone_global_pose(feet.y).origin)
