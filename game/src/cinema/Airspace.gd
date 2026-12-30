extends RefCounted
## Clearance for a 3D scout camera. Street collision stops at the sea wall,
## but a lens needs the roof heights, platforms and undersides of viaducts.
const Bay = preload("res://src/world/Bay.gd")
const RAIL = preload("res://src/world/Monorail.gd")
const Ride = preload("res://src/world/Ride.gd")
const CELL := 16.
const RADIUS := .26
const MIN := Vector3(-644,-7.06,-637)
const MAX := Vector3(644,410,613)
var boxes := {}
var tilted := {}
var rails := {}
var shores := []
var moving := []
var bay
var harbor
var breeze
var wheel := Vector3.ZERO
var wheel_radius := 0.

static func bucket(at: Vector3) -> Vector2i:
	return Vector2i(floori(at.x/CELL),floori(at.z/CELL))

func hull(at: Vector3, size: Vector3) -> void:
	if size.x<=0 or size.y<=0 or size.z<=0:
		return
	var volume := AABB(at-size*.5,size).grow(RADIUS)
	var a := bucket(volume.position)
	var b := bucket(volume.end)
	for ix in range(a.x,b.x+1):
		for iz in range(a.y,b.y+1):
			var key := Vector2i(ix,iz)
			if not boxes.has(key):
				boxes[key] = []
			boxes[key].append(volume)

func _box(row: Array, offset: Vector3) -> void:
	var center := Bay._xyz(row)+offset+Vector3.UP*float(row[4])*.5
	hull(center,Vector3(row[3],row[4],row[5]))

func oriented(row: Array) -> void:
	var center := Bay._xyz(row)+Vector3.UP*float(row[4])*.5
	var extent := Vector3(row[3],row[4],row[5])*.5+Vector3.ONE*RADIUS
	var matrix := Transform3D(Basis(Vector3.UP,row[6]),center).inverse()
	var radius := extent.length()
	var near := bucket(center-Vector3.ONE*radius)
	var far := bucket(center+Vector3.ONE*radius)
	var bounds := AABB(-extent,extent*2.)
	for x in range(near.x,far.x+1):
		for z in range(near.y,far.y+1):
			var key := Vector2i(x,z)
			if not tilted.has(key): tilted[key]=[]
			tilted[key].append([matrix,bounds])

func _rail(row: Array,offset: Vector3) -> void:
	# Capsules along the authored tube axes. An AABB around a whole ring
	# would also close the space inside its orbit.
	var start := offset+Bay._xyz(row)
	var end := offset+Vector3(row[3],row[4],row[5])
	var reach: float = row[6]+RADIUS
	var lo := bucket(start.min(end)-Vector3.ONE*reach)
	var hi := bucket(start.max(end)+Vector3.ONE*reach)
	var segment := [start,end,reach*reach]
	for x in range(lo.x,hi.x+1):
		for z in range(lo.y,hi.y+1):
			var key := Vector2i(x,z)
			if not rails.has(key): rails[key]=[]
			rails[key].append(segment)

func _elevated() -> void:
	# Piers and gantries are solids. A lens can pass beneath or between them.
	for road in Bay.atlas.links:
		var points: Array = road.samples
		for i in range(2,points.size()-1,5):
			var row: Array = points[i]
			var top := Bay._xyz(row)
			var h: float = top.y-Bay.atlas.sea
			var normal := Vector3(row[3],0,row[4])
			for side in [-1,1]:
				hull(top+normal*(side*3.76)-Vector3.UP*h*.5,Vector3(1.68,h,1.68))
			oriented([top.x,top.y-1.39,top.z,row[5]*2.,1.03,1.22,atan2(-normal.z,normal.x)])
		for i in [3,points.size()-4]:
			var row: Array = points[i]
			var center := Bay._xyz(row)
			var normal := Vector3(row[3],0,row[4])
			for signum in [-1,1]:
				hull(center+normal*(float(row[5])+.24)*signum+Vector3.UP*3.,Vector3(.32,6.23,.32))
			oriented([center.x,center.y+5.07,center.z,8.7,1.28,.32,atan2(-normal.z,normal.x)])
	# Keep the guideway closed to a moving camera, with open space below.
	for i in ceili(RAIL.PERIOD/3.):
		var a: Vector3 = RAIL.rail(i*3.)+bay.centers.millennium
		var b: Vector3 = RAIL.rail(i*3.+3.)+bay.centers.millennium
		var m := a.lerp(b,.5)
		oriented([m.x,m.y-1.1,m.z,3.3,1.18,3.28,atan2(a.z-b.z,b.x-a.x)])
	for s in [-1,1]:
		hull(Vector3(43.*s,30.9,-252.+s*37.22),Vector3(21.4,.35,5.78))
	wheel=Bay._xyz(Bay.atlas.wheel)
	wheel_radius=Bay.atlas.wheel[3]
	hull(wheel,Vector3(6.47,6.47,10.8))

func build(zone) -> void:
	bay = zone.bay
	harbor = zone.harbor
	breeze = zone.breeze
	for axis in Bay.atlas.get("camera_rails",[]):
		_rail(axis,Vector3.ZERO)
	for key in bay.tiles:
		var tile = bay.tiles[key]
		for axis in tile.layout.get("camera_rails",[]):
			_rail(axis,bay.centers[key])
		for bounds in tile.layout.get("airspace",[]):
			_box(bounds,bay.centers[key])
		for bounds in tile.layout.get("camera",[]):
			if bounds[4]>2.0:
				hull(Bay._xyz(bounds)+bay.centers[key],Vector3(bounds[3],bounds[4],bounds[5]))
		var r := Bay.radius(key)
		hull(bay.centers[key]+Vector3.DOWN*17.,Vector3(r*2,34,r*2))
		for obj in tile.details.get_children():
			hull(obj.global_position+Vector3.UP*.88,Vector3(1.38,1.76,1.38))
	# The photographic cast is stationary even though its gestures change.
	for student in preload("res://src/cinema/Neighbours.gd").CAST:
		hull(student[1]+Vector3.UP*.76,Vector3(.42,1.52,.42))
	hull(Vector3(-25.46,-5.54,239.834),Vector3(1.28,.82,.27))
	hull(Vector3(-24.702,-5.751,239.954),Vector3(.474,.414,.451))
	for row in Bay.atlas.parcels:
		_box(row,Vector3.ZERO)
	for tree in Bay.atlas.get("greenbelt",[]):
		var tall: float = tree[3]
		hull(Bay._xyz(tree)+Vector3.UP*1.53*tall,Vector3(.38,3.04,.38)*tall)
	for row in Bay.atlas.arcades:
		oriented(row)
	_elevated()
	for spindle in Bay.atlas.get("spindles",[]):
		oriented([spindle[0],spindle[1]-13.7,spindle[2],27.4,27.4,.46,spindle[3]])
	for shore in Bay.atlas.banks:
		var pts := PackedVector2Array()
		for p in shore[2]:
			pts.append(Vector2(p[0],p[1]))
		var rect := Rect2(pts[0],Vector2.ZERO)
		for p in pts: rect=rect.expand(p)
		shores.append([float(shore[1])+.36,rect.grow(.4),pts,shore[0]])
	for site in bay.sites.values():
		var p: Vector3 = site.points[-1]+site.axis*17.
		hull(Vector3(p.x,p.y-14.8,p.z),Vector3(35,30,35))
	for p in [[64,142,-360,13,64,13],[64,173,-360,4,34,4]]:
		_box(p,Vector3.ZERO)

func _mobile(pose: Transform3D,span: Vector3) -> void:
	var bottom := Vector3(-span.x*.5,-.05,-span.z*.5)
	moving.append([pose.affine_inverse(),AABB(bottom,span).grow(.175)])

func nearby(eye: Vector3,life,seconds: float) -> void:
	moving.clear()
	if eye.y<23.:
		for bus in life.vehicles:
			var vehicle: Node3D=bus.model
			if eye.distance_squared_to(vehicle.global_position)<324.:
				_mobile(vehicle.global_transform,Ride.HULLS[bus.model.style])
		for person in life.pedestrians:
			var model: Node3D=person.node
			if model.visible and eye.distance_squared_to(model.global_position)<121.:
				_mobile(Transform3D(Basis.IDENTITY,model.global_position),Vector3(.38,1.4,.38))
	if eye.y>19. and eye.y<35. and absf(eye.z+252.)<59.:
		for car in 4:
			var pose := RAIL.pose(seconds,car)
			pose.origin+=bay.centers.millennium
			if eye.distance_squared_to(pose.origin)<400.:
				_mobile(pose,Vector3(2.64,2.65,6.23))

func blocked(pos: Vector3) -> bool:
	var cell := bucket(pos)
	if boxes.has(cell):
		for volume: AABB in boxes[cell]:
			if volume.has_point(pos):
				return true
	if tilted.has(cell):
		for entry in tilted[cell]:
			if entry[1].has_point(entry[0]*pos):
				return true
	if rails.has(cell):
		for rail in rails[cell]:
			var hit := Geometry3D.get_closest_point_to_segment(pos,rail[0],rail[1])
			if pos.distance_squared_to(hit)<rail[2]: return true
	if absf(pos.z-wheel.z)<2.45 and absf(Vector2(pos.x-wheel.x,pos.y-wheel.y).length()-wheel_radius+1.)<2.11:
		return true
	if pos.y<8.:
		var xz := Vector2(pos.x,pos.z)
		for shore in shores:
			if pos.y<shore[0] and shore[1].has_point(xz) and Geometry2D.is_point_in_polygon(xz,shore[2]):
				return true
	if pos.y<22.0:
		var slip: Dictionary = bay.waterfront.ramp_at(pos)
		if slip and pos.y<slip.y+(.37 if slip.gap>.38 else 1.27): return true
		var span: Dictionary = bay.span_at(pos,.21)
		if span and pos.y>span.y-1.24 and pos.y<span.y+.35:
			return true
	for object in moving:
		if object[1].has_point(object[0]*pos): return true
	if pos.y>90. and breeze and breeze.airship_contains(pos,RADIUS):
		return true
	if harbor and harbor.camera_blocked(pos):
		return true
	return false

func place_name(pos: Vector3, names: Dictionary) -> String:
	var p := Vector2(pos.x,pos.z)
	if p.distance_to(Vector2(64,-360))<36: return "圣域之塔"
	if p.distance_to(Vector2(wheel.x,wheel.z))<30: return "星海摩天轮"
	for site in bay.sites.values():
		if p.distance_to(Vector2(site.at.x,site.at.z))<42: return site.title
	var road: String=bay.region(pos)
	if road: return names.get(road,"基沃托斯海湾")
	for bank in shores:
		if bank[1].has_point(p) and Geometry2D.is_point_in_polygon(p,bank[2]):
			if bank[3] in names: return names[bank[3]]
			return {"observation":"北岸观测区","foundry":"第三船坞","sandbar":"落日沙洲",
				"east":"东岸山麓","north":"北部山麓","islet":"风车岛"}.get(bank[3],"基沃托斯海湾")
	return "基沃托斯海湾"

func recover(position: Vector3) -> Vector3:
	# A ferry or an airship can drift into a stationary lens. Find the
	# nearest open point instead of trapping the lens inside its collider.
	if not blocked(position): return position
	var axes := [Vector3.UP,Vector3.FORWARD,Vector3.RIGHT,Vector3.LEFT,Vector3.BACK,Vector3.DOWN]
	for k in range(1,165):
		for axis: Vector3 in axes:
			var p := (position+axis*(.161*k)).clamp(MIN,MAX)
			if not blocked(p): return p
	return position

func travel(start: Vector3, displacement: Vector3) -> Vector3:
	var parts := clampi(ceili(displacement.length()/.22),1,96)
	var step := displacement/float(parts)
	var p := start
	for i in parts:
		var next := (p+step).clamp(MIN,MAX)
		if not blocked(next):
			p=next
		else:
			# Slide along the eaves instead of bouncing the lens.
			for axis in [Vector3.UP,Vector3.RIGHT,Vector3.BACK]:
				var q: Vector3 = (p+axis*step.dot(axis)).clamp(MIN,MAX)
				if not blocked(q):
					p=q
	return p
