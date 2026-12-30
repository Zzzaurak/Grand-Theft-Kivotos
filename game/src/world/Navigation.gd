extends MeshInstance3D
## A world-space strip, with distance in UV.y so the flow speed stays constant
## through corners and over ramps. Rebuild only when an endpoint has moved.
const FLOW := preload("res://src/world/route.gdshader")
const LENGTH := 84.0
var world
var route := PackedVector3Array()
var target := Vector3.INF
var previous := Vector3.INF
var elapsed := .0
var driving := false
var manual := false
var surface := ArrayMesh.new()
var paint := ShaderMaterial.new()

func setup(parent: Node3D) -> void:
	world = parent
	name = "StreetGPS"
	mesh = surface
	paint.shader = FLOW
	material_override = paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false
	parent.add_child(self)

func update(dt: float) -> void:
	var custom: bool = world.landmark.is_finite()
	var goal: Vector3 = world.landmark if custom else world.mission.ground_goal()
	var start: Vector3 = world.crew.body.position
	if not goal.is_finite() or start.distance_squared_to(goal)<1.3:
		visible = false
		target = Vector3.INF
		route.clear()
		return
	elapsed += dt
	var riding: bool = world.rides.mounted()
	if target.is_finite() and goal.distance_squared_to(target)<1.0 and riding==driving and manual==custom:
		if elapsed<(.065 if riding else .12):
			return
		if previous.distance_squared_to(start)<.16 and goal.distance_squared_to(target)<.16:
			return
	elapsed = 0.0
	previous = start
	target = goal
	driving = riding
	manual = custom
	var zone = world.zone
	start.y = zone.height(start)+.06
	goal.y = zone.height(goal)+.06
	var margin := 1.12 if driving else .48
	route = zone.bay.route(zone,start,goal,margin) if zone.bay else _district_path(start,goal,margin)
	if route.size()<2:
		visible = false
		return
	paint.set_shader_parameter("tint",Color("ffbc24") if not custom else Color("16ebfb"))
	paint.set_shader_parameter("spacing",4.65 if riding else 2.65)
	_ribbon(.69 if riding else .415)

func _district_path(start: Vector3, goal: Vector3, margin: float) -> PackedVector3Array:
	var zone = world.zone
	var path := PackedVector3Array([start])
	if not zone.layout.lanes.is_empty() and not zone.clear_route(start,goal,margin):
		# The local mission courses share the same junctions as enemy pathfinding.
		var a: Vector3 = zone.waypoint(start,goal,margin)
		var b: Vector3 = zone.waypoint(goal,start,margin)
		if a.distance_to(goal)>1.0 and b.distance_to(start)>1.0:
			path.append(a)
			if absf(a.x-b.x)>1 and absf(a.z-b.z)>1:
				var corner := Vector3(a.x,.06,b.z)
				if not zone.clear_route(a,corner,margin) or not zone.clear_route(corner,b,margin):
					corner = Vector3(b.x,.06,a.z)
				path.append(corner)
			path.append(b)
	path.append(goal)
	return path

func _corners() -> PackedVector3Array:
	var path := PackedVector3Array([route[0]])
	for i in range(1,route.size()-1):
		var center := route[i]
		var to := route[i+1]
		var from := path[-1]
		if from.distance_to(center)<.38 or center.distance_to(to)<.38:
			continue
		var cut := minf(2.24 if driving else 1.32,minf(from.distance_to(center),center.distance_to(to))*.25)
		if from.direction_to(center).dot(center.direction_to(to))>.97:
			path.append(center)
			continue
		var a := center.move_toward(from,cut)
		var b := center.move_toward(to,cut)
		for j in 5:
			var t := float(j)*.25
			path.append(a.lerp(center,t).lerp(center.lerp(b,t),t))
	path.append(route[-1])
	return path

func _ribbon(half: float) -> void:
	var path := _corners()
	var verts := PackedVector3Array()
	var coords := PackedVector2Array()
	var meters := 0.0
	for i in path.size()-1:
		var a := path[i]
		var b := path[i+1]
		var length := a.distance_to(b)
		if length<.015:
			continue
		var steps := ceili(length/1.25)
		var origin_m := meters
		for j in range(0 if verts.is_empty() else 1,steps+1):
			meters = origin_m+length*j/steps
			var point := a.lerp(b,float(j)/steps)
			var side := Vector3.UP.cross(b-a).normalized()
			if j==steps and i+2<path.size():
				side = (side+Vector3.UP.cross(path[i+2]-b).normalized()).normalized()
			for signum in [-1,1]:
				var p: Vector3 = point+side*half*signum
				p.y = world.zone.height(p)+.084
				verts.append(p)
				coords.append(Vector2(signum,meters))
			if meters>=LENGTH:
				break
		if meters>=LENGTH:
			break
	surface.clear_surfaces()
	visible = verts.size()>=4
	if not visible:
		return
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = verts
	data[Mesh.ARRAY_TEX_UV] = coords
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP,data)
	paint.set_shader_parameter("meters",meters)
