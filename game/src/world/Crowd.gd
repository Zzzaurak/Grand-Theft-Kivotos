extends RefCounted

const Footlight = preload("res://src/cinema/Footlight.gd")
const HEALTH := 36.
const Models = preload("res://src/world/Models.gd")
var world
var walkers := []
var walk_bank := {}
# Density and quality must not move the combat and traffic random streams.
var variety := RandomNumberGenerator.new()
var origin := Vector3.ZERO
var scale_factor := 1.0

func setup(parent: Node3D) -> void:
	world = parent
	if world.zone.id not in world.zone.ZONES or world.zone.id=="eridu":
		return
	var sample := Models.character("Yuzu")
	var original := Models.animation(sample).get_animation("Cafe_Walk")
	origin = world.zone.offset
	scale_factor = world.zone.scale_factor
	var per_block := 7 if world.high_detail else 4
	for x in [-18,18]:
		for z in [-18,18]:
			var corner := int(x>0)+2*int(z>0)
			for i in per_block:
				spawn(Vector3(x*scale_factor,.04,z*scale_factor),i,original,world.zone.id)
				space_on_path(walkers.back(),i,per_block,corner)
	if world.zone.bay:
		# Keep one pool for all six districts. The same pair of civilian rigs
		# can walk the observation deck, flower gardens or sand by the wheel.
		var total := 0
		for bank in world.zone.bay.waterfront.banks.values():
			total=maxi(total,bank.walks.size())
		for i in (total if world.high_detail else ceili(total*.6)):
			spawn(Vector3.ZERO,i,original,world.zone.id)
			var guest: Dictionary = walkers.back()
			guest["lane"]=i
			_assign_walk(guest)
	sample.free()

func _assign_walk(w: Dictionary) -> void:
	var shore = world.zone.bay.waterfront
	var steps: Array = shore.banks[world.zone.id].walks
	w.node.hide()
	w.node.process_mode=Node.PROCESS_MODE_DISABLED
	w["stroll"]=PackedVector3Array()
	if w.lane>=steps.size() or world.zone.id=="eridu": return
	w.stroll=steps[w.lane]
	w.length=(w.stroll.size()-1)*2.
	w.dist=fposmod(float(w.lane)*5.73+1.53,w.length)
	_place(w)

func spawn(center: Vector3, i: int, source: Animation, area: String) -> void:
	var id: String = Models.STUDENTS[(i+int(center.x>0))%2]
	var model := Models.character(id,variety.randf_range(1.23,1.43))
	world.add_child(model)
	var ap := Models.animation(model)
	var rig: Skeleton3D = model.find_children("*","Skeleton3D",true,false)[0]
	if not walk_bank.has(id):
		walk_bank[id] = _street_clips(rig,ap,source)
	ap.add_animation_library("Street",walk_bank[id])
	ap.play("Street/Stroll")
	ap.advance(0)
	_equip_walker(rig,ap)
	ap.seek(variety.randf(),true)
	# Both rigs are authored at the same scale. The supporting foot travels
	# 0.30 model units per step in Cafe_Walk and 0.61 during Move_Ing.
	var person := {"node":model,"ap":ap,"center":origin+center,"local_center":center,"dir":1 if i%2==0 else -1,
		"dist":0.0,"speed":variety.randf_range(.71,.99),"panic":0.0,"stun":0.0,"hp":HEALTH,
		"stride":model.scale.y*.60,"sprint":model.scale.y*1.22}
	if DisplayServer.get_name()!="headless":
		person.contact=Footlight.new(model)
	_block(person,area)
	walkers.append(person)

# Stagger the four blocks. Same-direction walkers share a pace on each
# pavement so they don't bunch up during a long visit or a camera take.
static func space_on_path(w: Dictionary, index: int, count: int, corner: int) -> void:
	var offset := fposmod(.38+corner*.27,1.)
	w.dist=(index+offset)*w.length/count
	w.speed=.78+.046*corner+(.068 if w.dir>0 else 0.)
	var pos := sidewalk(w,w.dist)
	var facing := sidewalk(w,w.dist+.1*w.dir)-pos
	w.node.position=pos
	w.node.rotation.y=atan2(facing.x,facing.z)

static func _block(w: Dictionary, area: String) -> void:
	# Two footpaths between the shop fronts and the street furniture.
	var small := area=="sunny"
	w.radius = (18. if small else 23.)-(8.04 if small else 7.12)-(.56 if w.dir<0 else 0.)
	w.bend = 1.55 if small else 1.08
	w.length = 4.*(2.*(w.radius-w.bend)+w.bend*PI*.5)
	w.viaduct = area=="millennium"

func relocate() -> void:
	if walkers.is_empty():
		setup(world)
		return
	for w in walkers:
		w.node.hide()
		w.node.process_mode = Node.PROCESS_MODE_DISABLED
		w.stun = 0.
		w.hp = HEALTH
		w.panic = 0.
		w.ap.play("Street/Stroll",0.)
		if w.has("lane"):
			_assign_walk(w)
			continue
		var fraction: float=w.dist/w.length
		w.local_center *= Vector3(world.zone.scale_factor/scale_factor,1.,world.zone.scale_factor/scale_factor)
		w.center = world.zone.offset+w.local_center
		_block(w,world.zone.id)
		w.dist = w.length*fraction
		_place(w)
	origin = world.zone.offset
	scale_factor = world.zone.scale_factor

func _equip_walker(rig: Skeleton3D, ap: AnimationPlayer) -> void:
	# These props share the body mesh. Only change the pedestrian instance.
	for part in ["Bip001_Weapon","bone_Phone00"]:
		var bone := rig.find_bone(part)
		if bone>=0:
			rig.set_bone_pose_scale(bone,Vector3.ONE*.0001)
	var bag := rig.find_bone("bone_bag00")
	var hand := rig.find_bone("Bip001 R Hand")
	if bag<0 or hand<0:
		return
	# The top of the handles is the pivot. Hang the bag parallel to the
	# stride using the hand at the start of Stroll as the neutral grip.
	var upright := rig.get_bone_global_rest(bag).basis*Basis(Vector3.UP,PI*.5)
	var local := rig.get_bone_global_pose(hand).basis.inverse()*upright
	rig.set_bone_parent(bag,hand)
	rig.set_bone_pose(bag,Transform3D(local.scaled(Vector3.ONE*.9),Vector3(.047,-.009,.006)))
	# With the palm below knee height the tote has to swing out sideways.
	# Keep the hinge on the handle and reset its angle on the next stride.
	var path := NodePath(str(ap.get_node(ap.root_node).get_path_to(rig))+":bone_bag00")
	var library := ap.get_animation_library("Street")
	for key in library.get_animation_list():
		var clip := library.get_animation(key)
		if clip.find_track(path,Animation.TYPE_ROTATION_3D)>=0: continue
		var grip := local
		if key=="Flinch":
			grip *= Basis(Vector3.BACK,.66)*Basis(Vector3.RIGHT,-1.06)
		elif key=="Dazed":
			grip *= Basis(Vector3.BACK,-.41)*Basis(Vector3.RIGHT,1.57)
		var swivel := clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(swivel,path)
		clip.rotation_track_insert_key(swivel,0.,grip.orthonormalized().get_rotation_quaternion())

func _street_clips(rig: Skeleton3D, ap: AnimationPlayer, walk: Animation) -> AnimationLibrary:
	var stroll := Models.retarget(rig,ap,walk)
	var run := ap.get_animation("Move_Ing")
	# The same pelvis is a Skeleton3D bone on Trinity but a parent Node3D
	# on JTF. A bone-only retarget leaves JTF walking at right angles.
	for t in run.get_track_count():
		var path := run.track_get_path(t)
		if not str(path).ends_with("Bip001"):
			# Reset joint lengths after a native sprint or kneeling pose.
			if path.get_subname_count() and str(path.get_subname(0)).begins_with("Bip001 ") and run.track_get_type(t)==Animation.TYPE_POSITION_3D:
				var joint := stroll.add_track(Animation.TYPE_POSITION_3D)
				stroll.track_set_path(joint,path)
				stroll.position_track_insert_key(joint,0.,rig.get_bone_rest(rig.find_bone(path.get_subname(0))).origin)
			continue
		if run.track_get_type(t)==Animation.TYPE_POSITION_3D:
			var height := stroll.add_track(Animation.TYPE_POSITION_3D)
			stroll.track_set_path(height,path)
			var rest: Vector3 = rig.get_bone_rest(rig.find_bone("Bip001")).origin if path.get_subname_count() else rig.get_parent().position
			# Shoe clearance measured on the two rigs at eight phases per
			# step. The vertical axis in the imported root is local Z.
			var drop := [.013,.020,.025,.025,.026,.015,.007,.010]
			for i in 16:
				stroll.position_track_insert_key(height,stroll.length*i/16.,rest-Vector3.BACK*drop[i%8])
			stroll.track_set_interpolation_type(height,Animation.INTERPOLATION_CUBIC)
		elif run.track_get_type(t)==Animation.TYPE_ROTATION_3D:
			var root := stroll.add_track(Animation.TYPE_ROTATION_3D)
			stroll.track_set_path(root,path)
			stroll.rotation_track_insert_key(root,0.,Quaternion(Vector3.BACK,-PI*.5))
	var library := AnimationLibrary.new()
	library.add_animation("Stroll",stroll)
	library.add_animation("Hurry",_civilian(run,.006))
	library.add_animation("Flinch",_civilian(ap.get_animation("Vital_Panic"),.028))
	library.add_animation("Dazed",_civilian(ap.get_animation("Vital_Dying_Ing"),.021))
	return library

func _civilian(original: Animation, lift: float) -> Animation:
	# Play the native body motion without animating weapons, phone or bag.
	var clip: Animation=original.duplicate()
	for t in range(clip.get_track_count()-1,-1,-1):
		var path := clip.track_get_path(t)
		var bone := str(path.get_subname(0)) if path.get_subname_count() else ""
		if str(path).ends_with("Bip001"):
			if clip.track_get_type(t)==Animation.TYPE_POSITION_3D:
				for k in clip.track_get_key_count(t):
					clip.track_set_key_value(t,k,clip.track_get_key_value(t,k)+Vector3.BACK*lift)
		elif not bone.begins_with("Bip001 "):
			clip.remove_track(t)
	clip.loop_mode=Animation.LOOP_LINEAR
	return clip

static func sidewalk(w: Dictionary, travel: float) -> Vector3:
	var r: float=w.radius
	var bend: float=w.bend
	var run := 2.*(r-bend)
	var stretch := run+bend*PI*.5
	var along := fposmod(travel,stretch)
	var pos := Vector3(along-run*.5,0,-r)
	if along>run:
		var theta := (along-run)/bend
		pos=Vector3(run*.5+sin(theta)*bend,0,-run*.5-cos(theta)*bend)
	pos=pos.rotated(Vector3.UP,-floorf(travel/stretch)*PI*.5)
	if w.viaduct:
		# Step around the columns on the outer edge of Millennium's blocks.
		var far_x := signf(w.local_center.x)
		var far_z := signf(w.local_center.z)
		if pos.x*far_x>14.:
			pos.x=lerpf(pos.x,far_x*15.02,1.-smoothstep(.8,2.7,absf(pos.z*far_z-13.)))
	return w.center+pos

func _sample(w: Dictionary, distance: float) -> Vector3:
	if not w.has("stroll"):
		return sidewalk(w,distance)
	var path: PackedVector3Array=w.stroll
	var t := pingpong(distance,w.length*.5)
	var i := mini(path.size()-2,floori(t))
	return path[i].lerp(path[i+1],t-i)-world.zone.origin

func _place(w: Dictionary) -> void:
	w.node.position = _sample(w,w.dist)
	var forward: Vector3 = _sample(w,w.dist+w.dir*.04)-w.node.position
	w.node.rotation.y=atan2(forward.x,forward.z)

# Pedestrians never join the enemy list or attract aim assist. Test the
# actual sight line against a short vertical capsule on each visible rig.
func trace(start: Vector3, end: Vector3) -> Dictionary:
	var nearest := {}
	var distance := INF
	for w in walkers:
		if not w.node.visible or w.stun>0: continue
		var p: Vector3 = w.node.position
		var axis: Vector3 = Vector3.UP*w.node.scale.y
		var pair := Geometry3D.get_closest_points_between_segments(start,end,p+axis*.19,p+axis*.74)
		var d := start.distance_squared_to(pair[0])
		if d<distance and pair[0].distance_to(pair[1])<w.node.scale.y*.202:
			nearest={"walker":w,"at":pair[1]}
			distance=d
	return nearest

func hit(w: Dictionary, amount: float, player := true) -> bool:
	if not w.node.visible or w.stun>0 or amount<=0: return false
	w.hp = maxf(0.,w.hp-amount)
	w.stun = 5. if w.hp<=0 else .32
	w.ap.speed_scale = 1.
	w.ap.play("Street/Dazed" if w.hp<=0 else "Street/Flinch",.06)
	var at: Vector3 = w.node.position+Vector3.UP*.77
	world.effects.burst(at,Color("ffd27a"),7,.45)
	world.effects.wave(at,.64,Color("96ecff"),.28)
	startled(at)
	if player:
		world.patrol.incident(at,2)
	return true

func splash(at: Vector3, radius: float, power: float, player := true) -> void:
	for w in walkers:
		if not w.node.visible or w.stun>0: continue
		var center: Vector3=w.node.position+Vector3.UP*.72
		if at.distance_to(center)<=radius and world.zone.wall(at,center).is_empty():
			hit(w,power,player)

func ram(ride) -> void:
	if absf(ride.speed)<5.: return
	var half: Vector3=ride.HULLS[ride.kind]*.5
	for w in walkers:
		if not w.node.visible or w.stun>0: continue
		var p: Vector3=ride.to_local(w.node.position)
		if absf(p.y)<.74 and absf(p.x)<half.x+.18 and absf(p.z)<half.z+.18:
			hit(w,absf(ride.speed)*5.)

func _flee(w: Dictionary) -> void:
	w.panic=3.8
	w.ap.play("Street/Hurry",.12)

func startled(at: Vector3) -> void:
	for w in walkers:
		if w.node.position.distance_to(at)<9 and w.panic<=0 and w.stun<=0:
			_flee(w)

func update(dt: float) -> void:
	if world.zone.id=="eridu":
		return
	for w in walkers:
		if w.has("stroll") and w.stroll.is_empty(): continue
		var scene: Node3D = w.node
		var radius := 52. if scene.visible else 48.
		var near := scene.position.distance_squared_to(world.crew.body.position)<radius*radius
		if scene.visible!=near:
			scene.visible = near
			scene.process_mode = Node.PROCESS_MODE_INHERIT if near else Node.PROCESS_MODE_DISABLED
		if near and w.has("contact"): w.contact.stamp()
		if w.stun>0:
			w.stun = maxf(0.,w.stun-dt)
			if w.stun>0: continue
			if w.hp<=0: w.hp=HEALTH
			_flee(w)
		elif w.panic>0:
			w.panic = maxf(0.,w.panic-dt)
			if w.panic<=0:
				w.ap.play("Street/Stroll",.13)
		var pace: float=w.speed*(3.25 if w.panic>0 else 1.)
		w.ap.speed_scale=pace*w.ap.current_animation_length/(w.sprint if w.panic>0 else w.stride)
		w.dist=fposmod(w.dist+w.dir*pace*dt,w.length)
		var dest := _sample(w,w.dist)
		var diff := dest-scene.position
		scene.rotation.y = rotate_toward(scene.rotation.y,atan2(diff.x,diff.z),dt*10.)
		scene.position = dest
