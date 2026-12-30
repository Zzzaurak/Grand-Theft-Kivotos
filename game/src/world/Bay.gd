extends RefCounted
## Local origin is fixed for the entire drive. Fast travel (or a save reload)
## can pick a different anchor, but no transform is rebased at a district line.
const Models = preload("res://src/world/Models.gd")
const Lookout := preload("res://src/world/Lookout.gd")
const Waterfront = preload("res://src/world/Waterfront.gd")
var waterfront := Waterfront.new()
static var atlas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/bay.json"))
const GAP := 5.58
const FLOOR := .005
var anchor := Vector3.ZERO
var origin := ""
var centers := {}
var tiles := {}
var roads := []
var sites := {}
var corridors := []
var exits := {}
var gates := []
var access := []
var bounds := []
var network := AStar3D.new()
var nodes := {}
# Neighbouring districts reuse the same small set of vehicles and medics.
# Hold the imported scenes until the player leaves the bay, not just until
# the last taxi of a given style is outside the active block.
var fleet_scenes: Array[PackedScene] = []

func build(zone, start: String, unlocked: Array) -> void:
	origin = start
	anchor = _xyz(atlas.centers[start])
	for style in preload("res://src/world/Ride.gd").INFO:
		fleet_scenes.append(load("res://assets/world/"+style+".glb"))
	for medic in ["Sena","Serina"]:
		fleet_scenes.append(load("res://assets/actors/"+medic+".glb"))
	bounds = Waterfront.chart(anchor)
	zone.origin = anchor
	var landscape: Node3D = zone.scenery("bay")
	zone.landscape = landscape
	landscape.position = -anchor
	zone.add_child(landscape)
	var faces := PackedVector3Array()
	var borders := PackedVector3Array()
	var openings := {}
	for area in atlas.centers:
		var center := _xyz(atlas.centers[area])-anchor
		centers[area] = center
		openings[area] = []
		exits[area] = []
		var tile = zone.get_script().new()
		tile.name = area
		tile.scenic = zone.scenic
		tile.position = center
		zone.add_child(tile)
		tile.build(area,[],[],true)
		tiles[area] = tile
		_grid(area,tile.layout.lanes)
		var r := radius(area)
		var base := center+Vector3.UP*FLOOR
		_quad(faces,base+Vector3(-r,0,-r),base+Vector3(r,0,-r),base+Vector3(r,0,r),base+Vector3(-r,0,r))
	for link in atlas.links:
		_span(zone,link,openings,faces,borders)
	for code in atlas.sites:
		_span(zone,atlas.sites[code],openings,faces,borders,code)
	waterfront.setup(zone,self,faces)
	for area in centers:
		_shore(area,openings[area],borders)
	_collision(zone.static_body,faces,"BaySurface")
	var limit := StaticBody3D.new()
	limit.set_meta(zone.LIMIT,true)
	zone.add_child(limit)
	_collision(limit,borders,"Shoreline")
	set_access(unlocked)
	if not zone.scenic:
		update_detail(Vector3.ZERO)

func _collision(body: StaticBody3D, faces: PackedVector3Array, label: String) -> void:
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var surface := CollisionShape3D.new()
	surface.name = label
	surface.shape = shape
	body.add_child(surface)

static func _xyz(row: Array) -> Vector3:
	return Vector3(row[0],row[1],row[2])

static func radius(area: String) -> float:
	return atlas.centers[area][3]

func _grid(area: String, lanes: Array) -> void:
	var ids := []
	for x in 3:
		for z in 3:
			var id := network.get_available_point_id()
			network.add_point(id,centers[area]+Vector3(lanes[x],.06,lanes[z]))
			if z>0:
				network.connect_points(id,ids.back())
			if x>0:
				network.connect_points(id,ids[x*3+z-3])
			ids.append(id)
	nodes[area] = ids

# Clockwise top faces and two-sided guardrails. The complete surface is one
# static body, without exposed vertical box edges at slope transitions.
static func _quad(out: PackedVector3Array,a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	out.append_array(PackedVector3Array([a,b,c,a,c,d]))

static func _rail(out: PackedVector3Array,a: Vector3,b: Vector3) -> void:
	_quad(out,a-Vector3.UP*.24,b-Vector3.UP*.24,b+Vector3.UP*2.65,a+Vector3.UP*2.65)

func _shore(area: String, openings: Array, out: PackedVector3Array) -> void:
	for dir in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
		var edge: Vector3 = centers[area]+dir*radius(area)
		var side := Vector3.UP.cross(dir)
		var cuts: Array[Vector2] = []
		if dir in openings:
			cuts.append(Vector2(-GAP,GAP))
		for slip in waterfront.streets[area]:
			if slip.axis==dir:
				var x := side.dot(slip.top-edge)
				cuts.append(Vector2(x-slip.half,x+slip.half))
		cuts.sort()
		var cursor := -radius(area)
		for slot in cuts:
			if slot.x>cursor:
				_rail(out,edge+side*cursor,edge+side*slot.x)
			cursor=slot.y
		_rail(out,edge+side*cursor,edge+side*radius(area))

func _span(zone, link: Dictionary, openings: Dictionary, faces: PackedVector3Array, borders: PackedVector3Array, code := "") -> void:
	var points := PackedVector3Array()
	var widths := PackedFloat32Array()
	var ids := PackedInt32Array()
	var cross_sections := PackedVector3Array()
	var rect := Rect2()
	for row in link.samples:
		var p := _xyz(row)-anchor
		var offset := Vector3(row[3],0,row[4])*float(row[5])
		var base := p+Vector3.UP*FLOOR
		if points.is_empty():
			rect = Rect2(Vector2(p.x,p.z),Vector2.ZERO)
		else:
			var last := points[-1]+Vector3.UP*FLOOR
			var prev := cross_sections[-1]
			_quad(faces,last-prev,last+prev,base+offset,base-offset)
			_rail(faces,last-prev,base-offset)
			_rail(faces,last+prev,base+offset)
			rect = rect.expand(Vector2(p.x,p.z))
		var id := network.get_available_point_id()
		network.add_point(id,p+Vector3.UP*.06)
		if ids.size():
			network.connect_points(id,ids[-1])
		ids.append(id)
		points.append(p)
		widths.append(row[5])
		cross_sections.append(offset)
	var road := {"a":link.area if code else link.a,"b":link.area if code else link.b,
		"points":points,"ids":ids,"widths":widths,"site":code,"open":false,
		"bounds":rect.grow(23 if code else 12)}
	corridors.append(road)
	if code:
		road.at = points[link.stop]+Vector3.UP*.06
		road.title = link.name
		road.axis = points[0].direction_to(points[-1]).slide(Vector3.UP).normalized()
		var scene := Lookout.new()
		scene.build(zone,code,road)
		road.lookout = scene
		sites[code] = road
		_rail(borders,points[-1]-cross_sections[-1],points[-1]+cross_sections[-1])
	else:
		roads.append(road)
	for i in ([0] if code else [0,-1]):
		var here: String = road.a if i==0 else road.b
		var there: String = road.b if i==0 else road.a
		var dir: Vector3 = (points[i]-centers[here]).normalized().round()
		openings[here].append(dir)
		var grid_index := 4+int(dir.x)*3+int(dir.z)
		network.connect_points(ids[i],nodes[here][grid_index])
		exits[here].append({"id":ids[i],"at":points[i],"axis":dir,"road":road})
		if not code:
			_gate(zone,road,points[i],dir,here,there)

func _gate(zone,road: Dictionary,p: Vector3,dir: Vector3,here: String,there: String) -> void:
	var gate := StaticBody3D.new()
	gate.name = here+"_to_"+there
	gate.set_meta(zone.LIMIT,true)
	zone.add_child(gate)
	gate.position = p
	gate.rotation.y = atan2(dir.x,dir.z)
	var hull := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(GAP*2+.3,3.14,.48)
	hull.shape = box
	hull.position.y = 1.5
	gate.add_child(hull)
	var red := Color("ff4864")
	var dark := Color("1d2f48")
	Models.box(gate,Vector3(0,.52,0),Vector3(11.22,1.04,.44),dark)
	Models.box(gate,Vector3(0,1.05,0),Vector3(11.22,.12,.48),red,true)
	for s in [-1,1]:
		Models.box(gate,Vector3(5.35*s,1.25,0),Vector3(.48,2.5,.48),dark)
		Models.box(gate,Vector3(5.35*s,2.5,0),Vector3(.34,.24,.34),red,true)
	for k in range(-6,7):
		var stripe := Models.box(gate,Vector3(.78*k,.56,0),Vector3(.36,.74,.45),Color.WHITE,true)
		stripe.rotation.z = -.42
	Models.box(gate,Vector3(0,1.87,0),Vector3(5,.96,.16),dark)
	var label := Label3D.new()
	label.font = preload("res://assets/fonts/KivotosUI-Black.otf")
	label.text = "×  "+zone.NAMES[there]+"  ·  未开放"
	label.font_size = 46
	label.pixel_size = .008
	label.modulate = Color("ffe9b3")
	label.position = Vector3(0,1.87,-.1)
	label.rotation.y = PI
	gate.add_child(label)
	gates.append({"node":gate,"road":road,"here":here,"there":there})

func set_access(unlocked: Array) -> void:
	access = unlocked.duplicate()
	for road in corridors:
		road.open = road.a in access and road.b in access
		for id in road.ids:
			network.set_point_disabled(id,not road.open)
	for gate in gates:
		gate.node.visible = not gate.road.open
		gate.node.collision_layer = 0 if gate.road.open else 1

func update_detail(at: Vector3) -> void:
	for stop in sites.values():
		stop.lookout.detail(at.distance_squared_to(stop.at)<106*106)
	# Architecture stays on the horizon through the complete crossing.
	# Furniture fades per object in District, never as a district-wide cut.

func tile_at(p: Vector3) -> String:
	for area in centers:
		var local: Vector3 = p-centers[area]
		if maxf(absf(local.x),absf(local.z))<=radius(area):
			return area
	return ""

# Horizontal projection onto a sampled road. Interpolating the same sections as
# the GLB keeps route decals, footfalls, pursuit and suspension in one frame.
func span_at(p: Vector3, extra := 0.0) -> Dictionary:
	var xz := Vector2(p.x,p.z)
	for road in corridors:
		if not road.bounds.has_point(xz):
			continue
		var pts: PackedVector3Array = road.points
		if road.site:
			# The viewing decks widen along a straight axis. A flat end cap
			# keeps map clicks, spawn clearance and physics in agreement.
			var run: float = (p-pts[0]).dot(road.axis)
			var length: float = (pts[-1]-pts[0]).dot(road.axis)
			if run<0 or run>length+extra:
				continue
			var cursor := clampf(run/length*(pts.size()-1),0,pts.size()-1)
			var index := mini(pts.size()-2,floori(cursor))
			var t := cursor-index
			var half := lerpf(road.widths[index],road.widths[index+1],t)
			var across: float = absf((p-pts[0]).dot(Vector3.UP.cross(road.axis)))
			if across>half+extra:
				continue
			return {"road":road,"index":index,"t":t,"gap":minf(half-across,length-run),
				"y":lerpf(pts[index].y,pts[index+1].y,t),"area":road.a}
		var best := -1
		var dist := INF
		var f := .0
		for i in pts.size()-1:
			var a := Vector2(pts[i].x,pts[i].z)
			var delta := Vector2(pts[i+1].x,pts[i+1].z)-a
			var step := clampf((xz-a).dot(delta)/delta.length_squared(),0,1)
			var d := xz.distance_squared_to(a+delta*step)
			if d<dist:
				best = i
				f = step
				dist = d
		var width := lerpf(road.widths[best],road.widths[best+1],f)
		if dist<=(width+extra)*(width+extra):
			return {"road":road,"index":best,"t":f,"gap":width-sqrt(dist),
				"y":lerpf(pts[best].y,pts[best+1].y,f),"area":road.a if best+f<(pts.size()-1)*.5 else road.b}
	return {}

func address(area: String, pair: Array, clearance := .72) -> Vector3:
	# Resolve against the authored area, regardless of the player's tile.
	var tile = tiles[area]
	return centers[area]+tile.safe_point(tile.street(pair),clearance)

# Map clicks have no elevation. Prefer the painted top road where two
# decks cross, then look for a public pavement below the district.
func map_position(p: Vector3) -> Vector3:
	var tile := tile_at(p)
	if tile:
		p.y=centers[tile].y+.06
		return p
	var high := span_at(p)
	if high:
		p.y=high.y+.06
		return p
	var low := waterfront.street_at(p,true)
	if low:
		p.y=low.y+.06
		return p
	return Vector3.INF

func site_at(p: Vector3) -> String:
	if tile_at(p) or waterfront.street_at(p):
		return ""
	var span := span_at(p)
	return span.road.site if span and span.index>=8 else ""

func region(p: Vector3) -> String:
	var area := tile_at(p)
	if area:
		return area
	var street := waterfront.street_at(p)
	if street: return street.area
	var span := span_at(p,.8)
	return span.area if span else ""

func height(p: Vector3) -> float:
	var area := tile_at(p)
	if area:
		return centers[area].y
	var street := waterfront.street_at(p)
	if street: return street.y
	var span := span_at(p,4)
	if span: return span.y
	var below := waterfront.street_at(p,true)
	return below.y if below else atlas.sea-anchor.y

func incline(p: Vector3, orientation: Basis) -> Vector2:
	if tile_at(p): return Vector2.ZERO
	var street := waterfront.street_at(p)
	if street:
		var grade: Vector3 = street.get("gradient",Vector3.ZERO)
		return Vector2(-atan(grade.dot(orientation.z)),atan(grade.dot(orientation.x)))
	var span := span_at(p,1.3)
	if not span:
		return Vector2.ZERO
	var pts: PackedVector3Array = span.road.points
	var i: int = span.index
	var delta := pts[i+1]-pts[i]
	var run := Vector3(delta.x,0,delta.z)
	var gradient := run*(delta.y/run.length_squared())
	# The local +Z axis is the nose of the imported vehicles.
	return Vector2(-atan(gradient.dot(orientation.z)),atan(gradient.dot(orientation.x)))

func valid(p: Vector3, margin: float) -> bool:
	var area := tile_at(p)
	if area:
		if area not in access:
			return false
		var local: Vector3 = p-centers[area]
		if maxf(absf(local.x),absf(local.z))+margin>=radius(area):
			var on_ramp := waterfront.aperture(area,p,margin)
			for entry in exits[area]:
				if not entry.road.open:
					continue
				var delta: Vector3 = p-entry.at
				if absf(delta.dot(entry.axis))<=margin+.1 and absf(delta.dot(Vector3.UP.cross(entry.axis)))+margin<GAP:
					on_ramp = true
					break
			if not on_ramp:
				return false
		return tiles[area].clear_blocks(local,margin)
	var street := waterfront.street_at(p)
	if street:
		return street.area in access and street.gap>margin
	var span := span_at(p)
	if not span or not span.road.open or span.gap<=margin:
		return false
	return not span.road.site or span.road.lookout.clear_path(p,margin)

func _connect(zone, p: Vector3, margin: float) -> int:
	var area := tile_at(p)
	if not area:
		var span := span_at(p,1)
		if not span or not span.road.open:
			return -1
		var id := network.get_available_point_id()
		network.add_point(id,p)
		network.connect_points(id,span.road.ids[span.index])
		network.connect_points(id,span.road.ids[span.index+1])
		return id
	if area not in access:
		return -1
	var id := network.get_available_point_id()
	network.add_point(id,p)
	var best := -1
	var dist := INF
	for other in nodes[area]:
		var pos := network.get_point_position(other)
		if zone.clear_route(p,pos,margin):
			network.connect_points(id,other)
		if p.distance_squared_to(pos)<dist:
			dist = p.distance_squared_to(pos)
			best = other
	for entry in exits[area]:
		if entry.road.open and zone.clear_route(p,entry.at,margin):
			network.connect_points(id,entry.id)
	if not network.get_point_connections(id):
		network.connect_points(id,best)
	return id

func _direct_span(start: Vector3, end: Vector3, margin: float) -> bool:
	var s := span_at(start)
	var e := span_at(end)
	if not s or not e or not s.road.open or s.road!=e.road:
		return false
	if not s.road.site:
		return abs(s.index-e.index)<=1
	# A sightline across a plaza can leave the road at its narrow end
	# or pass through a platform. Keep the guide on the actual surface.
	var steps := ceili(start.distance_to(end)/1.25)
	for i in range(1,steps):
		if not valid(start.lerp(end,float(i)/steps),minf(.75,margin)):
			return false
	return true

func route(zone, start: Vector3, end: Vector3, margin := .48) -> PackedVector3Array:
	var s := waterfront.street_at(start) if not tile_at(start) else {}
	var e := waterfront.street_at(end) if not tile_at(end) else {}
	if s or e:
		return waterfront.route(self,zone,start,end,s,e,margin)
	return trunk_route(zone,start,end,margin)

func trunk_route(zone, start: Vector3, end: Vector3, margin: float) -> PackedVector3Array:
	var first := tile_at(start)
	var last := tile_at(end)
	if first and first in access and first==last and zone.clear_route(start,end,margin):
		return PackedVector3Array([start,end])
	if not first and not last and _direct_span(start,end,margin):
		return PackedVector3Array([start,end])
	var a := _connect(zone,start,margin)
	var b := _connect(zone,end,minf(margin,.62))
	var result := PackedVector3Array()
	if a>=0 and b>=0:
		result = network.get_point_path(a,b)
	if a>=0:
		network.remove_point(a)
	if b>=0:
		network.remove_point(b)
	return result
