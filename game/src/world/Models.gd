extends RefCounted

const CREW := ["Momoi", "Midori", "Yuzu", "Arisu", "Kei"]
const NAMES := ["小桃", "小绿", "柚子", "爱丽丝", "凯伊"]
const PALETTE := [Color("ff7096"), Color("71e4a5"), Color("ffa054"), Color("67d9ff"), Color("bba0ff")]
const STUDENTS := ["Trinity Mob", "JTF Mob"]

static func character(id: String, height_scale := 1.52) -> Node3D:
	var scene: Node3D = load("res://assets/actors/" + id + ".glb").instantiate()
	scene.scale = Vector3.ONE * height_scale
	for mesh in scene.find_children("*","MeshInstance3D",true,false):
		for index in mesh.mesh.get_surface_count():
			var material = mesh.get_active_material(index)
			if not material is StandardMaterial3D or material.has_meta("arcade"):
				continue
			material.set_meta("arcade", true)
			var tag: String = material.resource_name.to_lower()
			material.metallic = 0.0
			material.roughness = 1.0
			if "halo" in tag or "eye" in tag or "glow" in tag or "effect" in tag:
				material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				material.alpha_scissor_threshold = 0.34
				if "halo" in tag or "glow" in tag:
					material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
					material.emission_enabled = true
					material.emission_texture = material.albedo_texture
					material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
					material.emission = material.albedo_color
					material.emission_energy_multiplier = 1.36
				else:
					material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif "face" in tag:
				material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return scene

static func animation(scene: Node3D) -> AnimationPlayer:
	var players := scene.find_children("*","AnimationPlayer",true,false)
	return players[0] if not players.is_empty() else null

static func play(ap: AnimationPlayer, choices: Array, loop := true, speed := 1.0, blend := 0.1) -> String:
	if ap == null:
		return ""
	for clip in choices:
		if ap.has_animation(clip):
			var anim := ap.get_animation(clip)
			anim.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
			ap.play(clip, blend, speed)
			return clip
	return ""

static func idle(model: Node3D, choices := ["Cafe_Idle", "Formation_Idle", "Normal_Idle", "Normal_Idle_01", "Idle"]) -> AnimationPlayer:
	var ap := animation(model)
	if play(ap, choices, true, 1, 0) != "":
		ap.advance(0.01)
	return ap

static func leg_joint(bone: String) -> bool:
	return bone.ends_with(" Thigh") or bone.ends_with(" Calf") or bone.ends_with(" Foot") or bone.ends_with(" Toe0")

static func retarget(rig: Skeleton3D, ap: AnimationPlayer, source: Animation, looping := true) -> Animation:
	var clip: Animation = source.duplicate()
	var path := ap.get_node(ap.root_node).get_path_to(rig)
	for t in range(clip.get_track_count()-1,-1,-1):
		var old := clip.track_get_path(t)
		var bone := str(old.get_subname(0)) if old.get_subname_count()==1 else ""
		var kind := clip.track_get_type(t)
		var valid := kind==Animation.TYPE_ROTATION_3D or (bone=="Bip001" and kind==Animation.TYPE_POSITION_3D)
		if not valid or not bone.begins_with("Bip001") or rig.find_bone(bone)<0 or "eye" in bone.to_lower():
			clip.remove_track(t)
		else:
			clip.track_set_path(t,NodePath(str(path)+":"+bone))
	clip.loop_mode = Animation.LOOP_LINEAR if looping else Animation.LOOP_NONE
	return clip

static var posed_bounds := {}

static func decorate_materials(model: Node3D, asset: String) -> void:
	var shade := 0
	for mesh in model.find_children("*","MeshInstance3D",true,false):
		for index in mesh.mesh.get_surface_count():
			var mat = mesh.get_active_material(index)
			if mat is StandardMaterial3D:
				mat.metallic_specular = 0.0
				mat.roughness = 1.0
				if asset=="my_event088_gamingspace" and not mat.albedo_texture:
					var colors := ["4566ac","f5a444","6eeedd","fc8ab8","70bafa","ffca36"]
					var fresh: StandardMaterial3D = mat.duplicate()
					fresh.albedo_color = Color(colors[shade%colors.size()])
					mesh.set_surface_override_material(index,fresh)
					shade += 1

static func pose_furniture(ap: AnimationPlayer, asset: String) -> void:
	if not ap:
		return
	if asset=="my_event082_breakingwatermelon":
		# This prop is invisible in its default clip. Display the picnic pose.
		play(ap,[asset+"_02"],false,1,0)
		ap.advance(1.0)
		ap.pause()
	else:
		play(ap, [asset+"_Idle", "Idle", asset+"_Loop"], true, 1, 0)

static func prop(asset: String, span: float, animate := true) -> Node3D:
	var base := Node3D.new()
	var model: Node3D = load("res://assets/props/" + asset + ".glb").instantiate()
	base.add_child(model)
	decorate_materials(model,asset)
	if posed_bounds.is_empty() and FileAccess.file_exists("res://data/prop_bounds.json"):
		posed_bounds = JSON.parse_string(FileAccess.get_file_as_string("res://data/prop_bounds.json"))
	var bounds := AABB()
	if posed_bounds.has(asset):
		var data: Array = posed_bounds[asset]
		bounds = AABB(Vector3(data[0],data[1],data[2]),Vector3(data[3],data[4],data[5]))
	else:
		for mesh in model.find_children("*", "MeshInstance3D", true, false):
			var transform: Transform3D = mesh.transform
			var parent = mesh.get_parent()
			while parent != base:
				transform = parent.transform * transform
				parent = parent.get_parent()
			var box: AABB = transform * mesh.get_aabb()
			bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
	var ratio := span / maxf(0.03, bounds.size[bounds.size.max_axis_index()])
	model.scale *= ratio
	model.position = -Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)*ratio
	if animate:
		pose_furniture(animation(model),asset)
	return base

static func solid_color(color: Color, flat := false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1
	mat.metallic_specular = 0
	if color.a < 1:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if flat:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat

static func shape(parent: Node3D, mesh: Mesh, point: Vector3, color: Color, flat := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = solid_color(color, flat)
	if flat or color.a < 1:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.position = point
	return mi

static func box(parent: Node3D, center: Vector3, dimensions: Vector3, tint: Color, flat := false) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	return shape(parent, mesh, center, tint, flat)

static func blob(parent: Node3D, radius: float, strength := 0.22) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	var marker := shape(parent, plane, Vector3(0,0.058,0), Color(0.03,0.08,0.2,strength))
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float strength = 0.24;
void fragment() {
	float r = length((UV - vec2(.5))*2.);
	ALBEDO = vec3(.02,.04,.16);
	ALPHA = (1.0-smoothstep(.22,1.,r))*strength;
}"""
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("strength",strength)
	marker.material_override = material
	return marker
