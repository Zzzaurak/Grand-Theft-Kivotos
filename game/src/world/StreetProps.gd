extends Node3D
# Road furniture is outside mission collision masks. After impact each piece
# gets its own physical impulse and collides only with the environment.
const Models = preload("res://src/world/Models.gd")
const Ride = preload("res://src/world/Ride.gd")
const ORANGE := Color("ff6d34")
const STEEL := Color("263c5c")
const WHITE := Color("fffbdf")
var world
var items := []
var smashed := 0
var broken := {}
var stock := {true:[],false:[]}
var rebound := PhysicsMaterial.new()

func setup(parent: Node3D) -> void:
	world = parent
	rebound.bounce = .39
	rebound.friction = .73
	var zone: String = world.zone.id
	if zone=="bridge":
		for p in [[0,-7],[3.2,-43],[-2,-84],[.4,-138],[3,-175],[-2,-226],[2,-292],[0,-351]]:
			_place(p,false)
			_place([p[0]-2.6,p[1]],false)
	elif zone=="arena" and world.mission.key=="m23":
		for p in [[-12,3],[-9.6,3],[-13.4,-5]]:
			_place(p,false)
	elif zone in world.zone.ZONES:
		for p in [[4.36,-9],[-4.4,8],[4.37,21],[-4.2,-27],[14,4.32],[-21,-4.3],[32,-17],[-32,27]]:
			_place(p,true)
		# Civil traffic owns the two lanes at +/-2 m. Free-roam worksites
		# sit against the curb. Only closed mission courses span both lanes.
		var works := [[4.7,10],[-4.63,-8],[4.8,-23],[4.8,-25],[-40.5,-5],[40.5,21],[16,-40.5],[-8,40.5]]
		if world.mission.key=="m00":
			works = [[.5,10],[-1,-4],[1.1,-17],[3.5,-17]]
		for p in works:
			_place(p,false)

func relocate() -> void:
	for item in items:
		stock[item.hydrant].append(item.node)
		item.node.hide()
	items.clear()
	setup(world)

func _place(pair: Array, hydrant: bool) -> void:
	var where: Vector3 = world.zone.street(pair)
	if broken.has(where) or not world.zone.is_clear(where,.56):
		return
	if world.points().any(func(pin):return pin.at.distance_to(where)<2.5):
		return
	var prop: Node3D
	if stock[hydrant]:
		prop = stock[hydrant].pop_back()
		prop.show()
	else:
		prop = _build(hydrant)
	prop.position = where
	var across := absf(where.x-world.zone.offset.x)<26 and absf(where.z-world.zone.offset.z)>31
	prop.rotation.y = PI*.5 if not hydrant and across and world.zone.id in world.zone.ZONES else 0.0
	items.append({"node":prop,"at":where,"hydrant":hydrant,"radius":.36 if hydrant else .95})

func _build(hydrant: bool) -> Node3D:
	var prop := Node3D.new()
	add_child(prop)
	if hydrant:
		_pipe(prop,.12,.25,.24,STEEL)
		_pipe(prop,.59,.16,.91,Color("df3652"))
		_pipe(prop,.92,.22,.1,WHITE)
		_pipe(prop,1.05,.19,.17,Color("fc4058"))
		var arm := _pipe(prop,.64,.102,.62,Color("df3652"))
		arm.rotation.z = PI*.5
		for side in [-1,1]:
			var cap := _pipe(prop,.64,.122,.08,Color("ffbb34"))
			cap.position.x = .31*side
			cap.rotation.z = PI*.5
	else:
		for side in [-1,1]:
			var leg := Models.box(prop,Vector3(.74*side,.52,0),Vector3(.095,1,.124),STEEL)
			Models.box(leg,Vector3(0,-.42,0),Vector3(.26,.18,.59),ORANGE)
			Models.box(leg,Vector3(0,.48,0),Vector3(.174,.136,.18),Color("ffc431"),true)
		var rail := Models.box(prop,Vector3.UP*.69,Vector3(2.02,.42,.122),ORANGE)
		for i in range(-2,3):
			var decal := Models.box(rail,Vector3(.385*i,0,0),Vector3(.16,.413,.129),WHITE)
			decal.rotation.z = -.37
	return prop

func _pipe(parent: Node3D, y: float, radius: float, height: float, color: Color) -> MeshInstance3D:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = height
	cylinder.radial_segments = 12
	return Models.shape(parent,cylinder,Vector3.UP*y,color,false)

func ram(ride: Ride) -> void:
	var pace := absf(ride.speed)
	if pace<3.8 or ride.kind=="bike":
		return
	var hull: Vector3 = Ride.HULLS[ride.kind]*.5
	for item in items.duplicate():
		var point := ride.to_local(item.at)
		if absf(point.y)<.88 and absf(point.x)<hull.x+item.radius and absf(point.z)<hull.z+.3:
			_break(item,ride.basis.z*signf(ride.speed),minf(12,pace*.67))

func aim(origin: Vector3, end: Vector3) -> Vector3:
	# Never extend the crosshair beyond a wall.
	var hit := end
	for item in items:
		var center: Vector3 = item.at+Vector3.UP*.7
		var near := Geometry3D.get_closest_point_to_segment(center,origin,hit)
		if near.distance_to(center)<item.radius+.27:
			hit = near
	return hit

func blast(at: Vector3, radius: float) -> int:
	var count := 0
	for item in items.duplicate():
		var center: Vector3 = item.at+Vector3.UP*.65
		if at.distance_to(center)>radius+item.radius or not world.zone.wall(at,center).is_empty():
			continue
		_break(item,at.direction_to(center),7.0)
		count += 1
	return count

func _break(item: Dictionary, direction: Vector3, force: float) -> void:
	broken[item.at] = true
	items.erase(item)
	smashed += 1
	var origin: Vector3 = item.at
	for piece: MeshInstance3D in item.node.get_children():
		var body := RigidBody3D.new()
		body.collision_layer = 0
		body.collision_mask = 1
		body.physics_material_override = rebound
		body.gravity_scale = 1.45
		body.position = piece.global_position
		var collider := CollisionShape3D.new()
		var volume := BoxShape3D.new()
		volume.size = piece.get_aabb().size
		collider.shape = volume
		body.add_child(collider)
		add_child(body)
		body.global_transform = piece.global_transform
		piece.reparent(body)
		var outward := origin.direction_to(body.global_position)
		body.linear_velocity = direction*force+outward*3.2+Vector3.UP*randf_range(2.7,5)
		body.angular_velocity = Vector3(randf_range(-7,7),randf_range(-6,6),randf_range(4,9))
		var cleanup := body.create_tween()
		cleanup.tween_interval(1.4)
		cleanup.tween_property(piece,"scale",Vector3.ONE*.01,.36)
		cleanup.tween_callback(body.queue_free)
	item.node.queue_free()
	world.effects.burst(origin+Vector3.UP*.61,Color("5ce7ff") if item.hydrant else ORANGE,9,1.24)
	if item.hydrant:
		_fountain(origin)
	world.sfx("break")
	world.fight.streak_gain()
	world.effects.popup(origin+Vector3.UP*1.41,"水花！" if item.hydrant else "破障！",Color("ffdf4a"))
	if not world.mission.active:
		world.patrol.incident(origin)
	if smashed==3:
		world.highlight("driver")
		world.notice("破障三次！记录街头车手精彩瞬间。")

func _fountain(origin: Vector3) -> void:
	var spray := CPUParticles3D.new()
	spray.amount = 88 if world.high_detail else 36
	spray.lifetime = 1.26
	spray.direction = Vector3.UP
	spray.spread = 23
	spray.initial_velocity_min = 6
	spray.initial_velocity_max = 10
	spray.gravity = Vector3.DOWN*15
	spray.color = Color("97edff")
	spray.scale_amount_min = .5
	spray.scale_amount_max = 1.15
	spray.particle_flag_align_y = true
	var bead := BoxMesh.new()
	bead.size = Vector3(.057,.23,.057)
	var material := Models.solid_color(Color("a5edff"),true)
	material.vertex_color_use_as_albedo = true
	bead.material = material
	spray.mesh = bead
	spray.position = origin
	add_child(spray)
	var timer := spray.create_tween()
	timer.tween_interval(2.5)
	timer.tween_property(spray,"emitting",false,0)
	timer.tween_interval(spray.lifetime)
	timer.tween_callback(spray.queue_free)
