extends RefCounted
## The lower shopping streets are reached from the outer lanes of the six
## original districts. A street is part of its parent district, including its
## unlock rule. No level load or change of save coordinates on a descent.
const Quay = preload("res://src/world/Quay.gd")
const NAMES := {
	"sunny":"晴空滨河街", "millennium":"圣域塔下", "abydos":"星海摩天轮",
	"gehenna":"西港仓街", "trinity":"蔷薇河畔", "eridu":"零号北街"
}
const EXTENTS := [-491.,491.,-538.,444.]

static var survey: Dictionary = {}
static var canopies: ConcavePolygonShape3D
var banks := {}
var ramps := []
var streets := {}
var stops := {}
var anchor := Vector3.ZERO

static func chart(anchor_point: Vector3 = Vector3.ZERO) -> Array:
	return [EXTENTS[0]-anchor_point.x,EXTENTS[1]-anchor_point.x,
		EXTENTS[2]-anchor_point.z,EXTENTS[3]-anchor_point.z]

static func _xy(p: Vector3) -> Vector2:
	return Vector2(p.x,p.z)

func setup(zone, bay, faces: PackedVector3Array) -> void:
	anchor=bay.anchor
	if not survey:
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/promenades.json"))
		for area in data.banks:
			survey[area]=Quay.new(data.banks[area],data.rate)
	for area in survey:
		var plate: Quay = survey[area]
		if not zone.scenic:
			plate.mount(zone,anchor)
		banks[area]=plate
		streets[area]=[]
		stops[area]=plate.stop-anchor
	if not zone.scenic and DisplayServer.get_name()!="headless":
		var trees: Array=bay.atlas.groves.duplicate()
		for row in bay.atlas.greenbelt:
			for b: Quay in banks.values():
				if absf(row[1]-b.datum)<.01 and b.rect.has_point(Vector2(row[0],row[2])):
					trees.append(row)
					break
		_keep_lens_clear(zone,trees)
	for data in bay.atlas.ramps:
		var axis := Vector3(data.axis[0],0,data.axis[1])
		var edge := Vector3.UP.cross(axis)*float(data.half)
		var pts := PackedVector3Array()
		var depths := PackedFloat32Array()
		var floor_y: float = banks[data.area].datum-anchor.y-.38
		for sample in data.samples:
			var here: Vector3 = bay._xyz(sample)-anchor
			# Merge the constant-grade middle into a single physical plane.
			# A heavy hull can catch on internal edges of coplanar triangles.
			if pts.size()>=2 and pts[-2].direction_to(pts[-1]).distance_to(pts[-1].direction_to(here))<.0001:
				pts.resize(pts.size()-1)
			pts.append(here)
		for i in pts.size():
			depths.append((pts[i]-pts[0]).dot(axis))
			if not i: continue
			var a: Vector3 = pts[i-1]+Vector3.UP*bay.FLOOR
			var b: Vector3 = pts[i]+Vector3.UP*bay.FLOOR
			bay._quad(faces,a-edge,a+edge,b+edge,b-edge)
			for signum in [-1.,1.]:
				var u: Vector3 = a+edge*signum
				var v: Vector3 = b+edge*signum
				bay._quad(faces,Vector3(u.x,floor_y,u.z),Vector3(v.x,floor_y,v.z),
					v+Vector3.UP*2.65,u+Vector3.UP*2.65)
		var area: String = data.area
		var extent: float = bay.tiles[area].layout.lanes[2]
		var junction: Vector3 = pts[0]-axis*(bay.radius(area)-extent)+Vector3.UP*.06
		var approach := pts[0]-axis*(13. if area=="sunny" else 16.)+Vector3.UP*.06
		var landing: Vector3=pts[-1]+axis*2.5
		landing.y=banks[area].level(_xy(landing+anchor))-anchor.y+.06
		var mouth := {"area":area,"axis":axis,"points":pts,"depths":depths,"half":float(data.half),
			"top":pts[0],"toe":pts[-1],"entry":junction,"porch":approach,"landing":landing,
			"rect":Rect2(_xy(pts[0]),_xy(pts[-1]-pts[0])).abs().grow(data.half+.02)}
		streets[area].append(mouth)
		ramps.append(mouth)

# Only the chase camera hits the crowns. The trunk itself is already in
# the ground survey, so passing underneath does not stop a character.
func _keep_lens_clear(zone, trees: Array) -> void:
	if not canopies:
		var faces := PackedVector3Array()
		for t in trees:
			var span: float=t[3]
			var root := Vector3(t[0],t[1],t[2])
			var base := root+Vector3.UP*maxf(2.31,span*1.92)
			var crown := base+Vector3.UP*span*3.21
			for k in 6:
				var a := Vector3.RIGHT.rotated(Vector3.UP,k*TAU/6.)*span*2.18
				var b := Vector3.RIGHT.rotated(Vector3.UP,(k+1)*TAU/6.)*span*2.18
				faces.append_array([base,base+a,base+b,base+a,crown+a,base+b,base+b,crown+a,crown+b])
		canopies=ConcavePolygonShape3D.new()
		canopies.backface_collision=true
		canopies.set_faces(faces)
	var body:=StaticBody3D.new()
	body.collision_layer=zone.CAMERA_LAYER
	body.collision_mask=0
	body.position=-anchor
	var hit:=CollisionShape3D.new()
	hit.shape=canopies
	body.add_child(hit)
	zone.add_child(body)

func ramp_at(p: Vector3) -> Dictionary:
	var pos := _xy(p)
	for r in ramps:
		if not r.rect.has_point(pos): continue
		var delta: Vector3 = p-r.top
		var run: float = delta.dot(r.axis)
		var depths: PackedFloat32Array = r.depths
		if run<0 or run>depths[-1]: continue
		var gap: float = r.half-absf(delta.dot(Vector3.UP.cross(r.axis)))
		if gap<0: continue
		var i := clampi(depths.bsearch(run)-1,0,depths.size()-2)
		var t := inverse_lerp(depths[i],depths[i+1],run)
		var points: PackedVector3Array = r.points
		var grade := (points[i+1].y-points[i].y)/(depths[i+1]-depths[i])
		return {"ramp":r,"area":r.area,"run":run,"index":i,"gap":gap,
			"gradient":r.axis*grade,"y":lerpf(points[i].y,points[i+1].y,t)}
	return {}

func street_at(p: Vector3, project := false) -> Dictionary:
	var slope := ramp_at(p)
	if slope: return slope
	var xz := _xy(p+anchor)
	for area in banks:
		var bank: Quay = banks[area]
		if not bank.rect.has_point(xz): continue
		# Overpasses are physical roads in their own right. Passing below a
		# bridge must never switch districts or send the GPS onto its roof.
		if not project and p.y+anchor.y>bank.datum+3.6: continue
		var room := bank.clearance(xz)
		if room>0:
			return {"area":area,"gap":room,"y":bank.level(xz)-anchor.y}
	return {}

func aperture(area: String, pos: Vector3, margin: float) -> bool:
	for door in streets.get(area,[]):
		var delta: Vector3 = pos-door.top
		if absf(delta.dot(door.axis))<=margin+.1 and absf(delta.dot(Vector3.UP.cross(door.axis)))+margin<door.half:
			return true
	return false

func _ground_path(bank: Quay, a: Vector3, b: Vector3, mode: int) -> PackedVector3Array:
	var path := bank.path(_xy(a+anchor),_xy(b+anchor),mode)
	for i in path.size():
		path[i]-=anchor
	if path:
		path[0]=a
		path[-1]=b
	return path

func _exit(bank: Quay, area: String, p: Vector3, towards: Vector3, mode: int) -> Dictionary:
	var key := bank.island(bank.cell_for(_xy(p+anchor),mode),mode)
	if not key: return {}
	var closest := {}
	var best := INF
	for e in streets[area]:
		if bank.island(bank.cell_for(_xy(e.toe+anchor),mode),mode)!=key:
			continue
		var cost := p.distance_to(e.toe)+p.distance_to(e.top)*.14+towards.distance_to(e.entry)*.32
		if cost<best:
			best=cost
			closest=e
	return closest

func _up(here: Dictionary, p: Vector3, other: Vector3, mode: int) -> PackedVector3Array:
	var way := PackedVector3Array([p])
	if not here: return way
	var bank: Quay = banks[here.area]
	var door: Dictionary = here.get("ramp",{})
	if not door:
		door = _exit(bank,here.area,p,other,mode)
		if not door and mode:
			return _up(here,p,other,0)
		if not door: return PackedVector3Array()
		way = _ground_path(bank,p,door.landing,mode)
		if not way: return way
		way.append(door.toe+Vector3.UP*.06)
	var points: PackedVector3Array = door.points
	var start: int = here.get("index",points.size()-2)
	for i in range(start,-1,-1):
		way.append(points[i]+Vector3.UP*.06)
	way.append(door.porch)
	way.append(door.entry)
	return way

func _down(here: Dictionary, p: Vector3) -> PackedVector3Array:
	var way := PackedVector3Array([p])
	if here.has("ramp"):
		var points: PackedVector3Array = here.ramp.points
		for i in range(here.index+1,points.size()):
			way.append(points[i]+Vector3.UP*.06)
		way.append(here.ramp.landing)
	return way

static func _stitch(lead: PackedVector3Array, middle: PackedVector3Array, tail: PackedVector3Array) -> PackedVector3Array:
	if not middle: return PackedVector3Array()
	var path := lead.duplicate()
	for i in range(1,middle.size()-1):
		path.append(middle[i])
	for i in range(tail.size()-1,-1,-1):
		path.append(tail[i])
	return path

func _trim_approach(zone, path: PackedVector3Array, p: Vector3, margin: float) -> void:
	var axis := path[-1].direction_to(path[-2])
	var offset := p-path[-1]
	if offset.dot(axis)<-.1 or absf(offset.dot(axis.cross(Vector3.UP)))>=2.9-margin:
		return
	if zone.clear_route(path[-2],p,margin):
		path.resize(path.size()-1)
		if (p-path[-1]).dot(axis)>-.1 and zone.clear_route(path[-2],p,margin):
			path.resize(path.size()-1)

func route(bay, zone, a: Vector3, b: Vector3, s: Dictionary, e: Dictionary, margin: float) -> PackedVector3Array:
	if s and s.area not in bay.access or e and e.area not in bay.access:
		return PackedVector3Array()
	var mode := int(margin>.8)
	if s and e and s.area==e.area:
		if s.has("ramp") and e.has("ramp") and s.ramp.top==e.ramp.top:
			return PackedVector3Array([a,b])
		var down := _down(s,a)
		var back := _down(e,b)
		var ground := _ground_path(banks[s.area],down[-1],back[-1],mode)
		if ground:
			return _stitch(down,ground,back)
	var lead := _up(s,a,b,mode)
	var tail := _up(e,b,a,mode)
	if not lead or not tail: return PackedVector3Array()
	# A car in the arcade must continue out instead of turning back to the
	# intersection. Keep the outer-lane junction on longer approaches.
	if s and not e and bay.tile_at(b)==s.area:
		_trim_approach(zone,lead,b,margin)
	if e and not s and bay.tile_at(a)==e.area:
		_trim_approach(zone,tail,a,margin)
	var main: PackedVector3Array = bay.trunk_route(zone,lead[-1],tail[-1],margin)
	return _stitch(lead,main,tail)
