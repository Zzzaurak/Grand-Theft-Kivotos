extends Node3D

# The GLB contains a second, independent skin for Kei's deployable. Retain
# that skeleton and only its animation tracks, never a second playable Kei.
const Models = preload("res://src/world/Models.gd")
const PROP := "CH0335_Prop_Outlline"
const OPEN := "Exs_Prop_Start"
const LOOP := "Exs_Prop_Ing"
const CLOSE := "Exs_Prop_End"
var animation := AnimationPlayer.new()
var circle := Node3D.new()
var pillar := Node3D.new()
var pulse: MeshInstance3D
var age := 0.0
var native := false

func deploy(world, tint: Color) -> void:
	position = world.crew.body.position+Vector3.UP*.08
	add_child(circle)
	add_child(pillar)
	var offset: Vector3 = world.camera.basis.x*1.58
	if not world.zone.is_clear(position+offset,.45):
		offset = -offset
	if world.zone.is_clear(position+offset,.45):
		pillar.position = offset
	native = _extract()
	world.effects.ring(circle,Vector3.ZERO,9,Color(tint,.86),.013)
	world.effects.ring(circle,Vector3.UP*.1,8.64,Color("47e7db"),.009)
	for i in 12:
		var dir := Vector3.FORWARD.rotated(Vector3.UP,i*TAU/12)
		var segment := Models.box(circle,dir*8.22,Vector3(.42,.06,.14),tint,true)
		segment.rotation.y = i*TAU/12
	world.effects.ring(pillar,Vector3.ZERO,.89,tint,.095)
	pulse = world.effects.ring(pillar,Vector3.UP,.74,Color("65fdf5"),.048)
	if not native:
		world.effects.ring(pillar,Vector3.UP*.75,.57,tint,.12).rotation.x = PI*.5
		world.effects.ring(pillar,Vector3.UP*.75,.57,tint,.12).rotation.z = PI*.5

func _extract() -> bool:
	var source := Models.character("Kei",1)
	var ap := Models.animation(source)
	var prop := source.find_child("bone_prop_root",true,false) as Node3D
	if not ap or not prop or not prop.find_child(PROP+"*",true,false) or not [OPEN,LOOP,CLOSE].all(ap.has_animation):
		source.free()
		return false
	var library := AnimationLibrary.new()
	var base := ap.get_node(ap.root_node)
	var prefix := str(base.get_path_to(prop.get_parent()))+"/"
	for name_of_clip in [OPEN,LOOP,CLOSE]:
		var clip: Animation = ap.get_animation(name_of_clip).duplicate()
		for track in range(clip.get_track_count()-1,-1,-1):
			var path := str(clip.track_get_path(track))
			if path.begins_with(prefix+"bone_prop_root"):
				clip.track_set_path(track,NodePath(path.trim_prefix(prefix)))
			else:
				clip.remove_track(track)
		clip.loop_mode = Animation.LOOP_LINEAR if name_of_clip==LOOP else Animation.LOOP_NONE
		library.add_animation(name_of_clip,clip)
	var rig := Node3D.new()
	pillar.add_child(rig)
	# Preserve the bind axes, dropping the cut-in's off-stage translation.
	rig.basis = prop.get_parent().transform.basis.scaled(Vector3.ONE*5.3)
	prop.owner = null
	for child in prop.find_children("*","",true,false):
		child.owner = null
	prop.get_parent().remove_child(prop)
	rig.add_child(prop)
	source.free()
	rig.add_child(animation)
	animation.add_animation_library("",library)
	animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	animation.play(OPEN)
	animation.advance(0.0)
	return true

func advance(dt: float, remaining: float) -> void:
	age += dt
	circle.rotation.y += dt*.4
	pulse.position.y = .18+fposmod(age*1.28,1.0)*1.36
	pulse.scale = Vector3.ONE*(.83+.13*sin(age*6.5))
	if remaining<.54:
		scale = Vector3.ONE*maxf(.001,remaining/.54)
	if native:
		var stage := CLOSE if remaining<=animation.get_animation(CLOSE).length else (OPEN if age<animation.get_animation(OPEN).length else LOOP)
		if animation.assigned_animation!=stage:
			animation.play(stage,.055)
		animation.advance(dt)
