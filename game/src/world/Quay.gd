extends RefCounted
## One lower bank, in absolute atlas coordinates. A new fast-travel origin
## moves the static bodies, never the survey or the pathfinding grids.
var rect: Rect2
var datum: float
var stop: Vector3
var ground := ConcavePolygonShape3D.new()
var edge := ConcavePolygonShape3D.new()
var walls := ConcavePolygonShape3D.new()
var rate: int
var width: int
var size: Vector2i
var samples: PackedByteArray
var heights: PackedFloat32Array
var labels: Array[PackedByteArray]
var walks: Array[PackedVector3Array] = []
var paths: Array[AStarGrid2D] = [null,null]

static func unpack(code: String) -> PackedByteArray:
	return Marshalls.base64_to_raw(code).decompress_dynamic(16*1024*1024,FileAccess.COMPRESSION_DEFLATE)

func _barriers(shape: ConcavePolygonShape3D, data: String) -> void:
	var lines := unpack(data).to_float32_array()
	var faces := PackedVector3Array()
	for i in range(0,lines.size(),5):
		var a := Vector3(lines[i],datum-.34,lines[i+1])
		var b := Vector3(lines[i+2],datum-.34,lines[i+3])
		var up := Vector3.UP*(lines[i+4]+.34)
		faces.append_array([a,b,b+up,a,b+up,a+up])
	shape.backface_collision = true
	shape.set_faces(faces)

func _init(data: Dictionary, resolution: int) -> void:
	rate = resolution
	width = data.size[0]
	size = Vector2i(data.size[0],data.size[1])/rate
	rect = Rect2(Vector2(data.corner[0],data.corner[1]),Vector2(size))
	datum = data.datum
	samples = unpack(data.clearance)
	heights = unpack(data.heights).to_float32_array()
	var xyz := unpack(data.ground).to_float32_array()
	var vertices := PackedVector3Array()
	vertices.resize(xyz.size()/3)
	for i in vertices.size():
		vertices[i]=Vector3(xyz[i*3],xyz[i*3+1],xyz[i*3+2])
	ground.backface_collision=true
	ground.set_faces(vertices)
	_barriers(edge,data.borders)
	_barriers(walls,data.walls)
	labels = [unpack(data.foot),unpack(data.car)]
	stop = location(Vector2(data.stop[0],data.stop[1]))
	for row in data.walks:
		var a := Vector2(row[0][0],row[0][1])
		var b := Vector2(row[1][0],row[1][1])
		var path_nodes := PackedVector3Array()
		var steps := roundi(a.distance_to(b))
		for step in steps+1:
			path_nodes.append(location(a.lerp(b,float(step)/steps))-Vector3.UP*.023)
		walks.append(path_nodes)

func mount(zone, anchor: Vector3) -> void:
	var body := StaticBody3D.new()
	body.set_meta(zone.LIMIT,true)
	zone.add_child(body)
	for shape in [ground,walls,edge]:
		var hit := CollisionShape3D.new()
		hit.name = "QuayFloor" if shape==ground else ("QuayLimit" if shape==edge else "QuayBlocks")
		hit.shape = shape
		hit.position = -anchor
		(body if shape==edge else zone.static_body).add_child(hit)

func clearance(point: Vector2) -> float:
	var p := Vector2i(((point-rect.position)*rate).round())
	if p.x<0 or p.y<0 or p.x>=width or p.y>=size.y*rate:
		return 0.
	return samples[p.y*width+p.x]/16.

func level(point: Vector2) -> float:
	var p := point-rect.position
	var cell := Vector2i(p.floor())
	if cell.x<0 or cell.y<0 or cell.x>=size.x-1 or cell.y>=size.y-1:
		return datum
	var i := cell.y*size.x+cell.x
	var u := p.x-cell.x
	var v := p.y-cell.y
	# Same diagonal as the two deck triangles in promenade_map.py.
	var shared := heights[i]*(1.-maxf(u,v))+heights[i+size.x+1]*minf(u,v)
	return shared+absf(u-v)*heights[i+(1 if u>v else size.x)]

func location(p: Vector2) -> Vector3:
	return Vector3(p.x,level(p)+.06,p.y)

func _grid(mode: int) -> AStarGrid2D:
	if paths[mode]:
		return paths[mode]
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(Vector2i.ZERO,size)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	var cells := labels[mode]
	for z in size.y:
		var run := -1
		for x in size.x+1:
			if x<size.x and not cells[z*size.x+x]:
				if run<0: run = x
			elif run>=0:
				grid.fill_solid_region(Rect2i(run,z,x-run,1))
				run = -1
	paths[mode]=grid
	return grid

func _at(cell: Vector2i, mode: int) -> int:
	if cell.x<0 or cell.y<0 or cell.x>=size.x or cell.y>=size.y:
		return 0
	return labels[mode][cell.y*size.x+cell.x]

func cell_for(p: Vector2, mode: int) -> Vector2i:
	var center := Vector2i((p-rect.position).round())
	if _at(center,mode): return center
	# Map clicks and characters alongside a kerb can be off the centreline.
	# Never snap through a wall to an alley on the far side of a shop.
	var best := Vector2i(-1,-1)
	var cost := INF
	for x in range(-4,5):
		for z in range(-4,5):
			var cell := center+Vector2i(x,z)
			if not _at(cell,mode): continue
			var q := Vector2(cell)+rect.position
			var gap := q.distance_squared_to(p)
			if gap<cost and straight(p,q,minf(clearance(p),1.28) if mode else .25):
				best=cell
				cost=gap
	return best

func island(cell: Vector2i, mode: int) -> int:
	return _at(cell,mode)

func straight(a: Vector2, b: Vector2, margin: float) -> bool:
	var length := a.distance_to(b)
	if length<.1: return true
	var axis := (b-a)/length
	var d := .0
	while d<length:
		var room := clearance(a+axis*d)-margin
		if room<0: return false
		# Clearance is a distance transform. In an open square we can skip
		# most sub-metre samples, even along an oblique line.
		d += clampf(room-.24,.22,4.)
	return true

func path(a: Vector2, b: Vector2, mode: int) -> PackedVector3Array:
	var from := cell_for(a,mode)
	var to := cell_for(b,mode)
	if not _at(from,mode) or _at(from,mode)!=_at(to,mode):
		return PackedVector3Array()
	var margin := 1.48 if mode else .48
	var result := PackedVector3Array([location(a)])
	if not straight(a,b,margin):
		var road := _grid(mode).get_point_path(from,to)
		var last := a
		var cursor := 0
		# Pull the stair-stepped grid path into a small series of visible
		# tangents. Keep the clearance of a full chassis through bends.
		while cursor<road.size():
			var look := mini(cursor+32,road.size()-1)
			while look>cursor and not straight(last,road[look]+rect.position,margin):
				look-=1
			last=road[look]+rect.position
			if last.distance_squared_to(b)>.09:
				result.append(location(last))
			cursor=look+1
	result.append(location(b))
	return result
