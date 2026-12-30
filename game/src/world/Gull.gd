extends RefCounted
## A gull facing +Z. UV.x selects the joint and UV.y runs aft over a feather.
## The flock reuses one indexed, smoothly lit mesh; vertex colours are linear.
const BODY := 0
const WING := 1
const HEAD := 2
const TAIL := 3
const FEET := 4
const MANTLE := Color("879cba")
const BELLY := Color("eff7ff")
const WHITE := Color("fffcf3")
const BLACK := Color("0e172b")
const BILL := Color("ffc345")
const AMBER := Color("dc782a")
const VERMILION := Color("d24927")

# Leading and trailing edge of the folded airfoil from shoulder to wingtip.
const SPAN := [
	Vector4(.044,.021,.131,-.084),Vector4(.136,.039,.128,-.111),
	Vector4(.23,.060,.115,-.131),Vector4(.31,.072,.110,-.122),
	Vector4(.40,.079,.147,-.085),Vector4(.47,.074,.154,-.063),
	Vector4(.55,.059,.135,-.049),Vector4(.63,.050,.098,-.063),
	Vector4(.69,.041,.046,-.077),Vector4(.755,.028,-.015,-.103),
	Vector4(.80,.015,-.070,-.118),Vector4(.83,.013,-.115,-.124)
]
static var _mesh: ArrayMesh
var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _shades := PackedColorArray()
var _uv := PackedVector2Array()
var _indices := PackedInt32Array()

static func mesh() -> ArrayMesh:
	if not _mesh:
		_mesh = new()._sculpt()
	return _mesh

func _vertex(p: Vector3, normal: Vector3, tint: Color, joint: int, chord := 0.0) -> void:
	_points.append(p)
	_normals.append(normal.normalized())
	_shades.append(tint.srgb_to_linear())
	_uv.append(Vector2(joint,chord))

func _face(a: int, b: int, c: int) -> void:
	var n := (_points[b]-_points[a]).cross(_points[c]-_points[a])
	if n.length_squared()<1.e-19:
		return
	_indices.append(a)
	# Godot front faces are clockwise; mirror left and right together.
	if n.dot(_normals[a]+_normals[b]+_normals[c])<0:
		_indices.append(b)
		_indices.append(c)
	else:
		_indices.append(c)
		_indices.append(b)

func _stitch(first: int, width: int) -> void:
	for i in width:
		var a := first+i
		var b := first+(i+1)%width
		_face(a,a+width,b)
		_face(b,a+width,b+width)

func _loft(rows: Array, sides: int, joint: int, tint := WHITE, across := 0.) -> void:
	# Each section gives z, centre height, half-beam and half-height.
	for i in rows.size():
		var row: Vector4 = rows[i]
		var diff: Vector4 = rows[mini(i+1,rows.size()-1)]-rows[maxi(i-1,0)]
		var first := _points.size()
		for k in sides:
			var a := TAU*k/sides
			var point := Vector3(across+row.z*cos(a),row.y+row.w*sin(a),row.x)
			var around := Vector3(-row.z*sin(a),row.w*cos(a),0.)
			var axis := Vector3(diff.z*cos(a),diff.y+diff.w*sin(a),diff.x)
			var normal := around.cross(axis)
			var colour := tint
			if joint==BODY:
				colour = BELLY.lerp(MANTLE,smoothstep(.03,.8,sin(a))*(1.-smoothstep(.04,.16,row.x)))
			elif tint==BILL:
				colour = AMBER.lerp(BILL,smoothstep(-.56,.2,sin(a)))
				if row.x>.306 and sin(a)<-.16:
					colour = VERMILION
			_vertex(point,normal,colour,joint)
		if i:
			_stitch(first-sides,sides)
		if i==0 or i+1==rows.size():
			for k in range(1,sides-1):
				_face(first,first+k,first+k+1)

func _bead(at: Vector3, size: Vector3, tint: Color) -> void:
	var rows := []
	for i in 7:
		var a := lerpf(-1.53,1.53,i/6.)
		rows.append(Vector4(at.z+size.z*sin(a),at.y,size.x*cos(a),size.y*cos(a)))
	_loft(rows,10,HEAD,tint,at.x)

func _wing(side: float) -> void:
	var sides := 10
	var cuts := (SPAN.size()-1)*4
	for i in cuts+1:
		var t := i/4.
		var j := mini(floori(t),SPAN.size()-2)
		var row: Vector4 = SPAN[j].lerp(SPAN[j+1],t-j)
		var chord := row.z-row.w
		var dy: Vector4 = SPAN[j+1]-SPAN[j]
		var slope := dy.y/(dy.x*side)
		var pigment := MANTLE.lerp(Color("ccd9e9"),smoothstep(.28,.59,row.x))
		var first := _points.size()
		for k in sides:
			var a := TAU*k/sides
			var u := (1.-cos(a))*.5
			var split := pow(sin(PI*i/4.),2.)*pow(u,4.)
			var tip := smoothstep(.51,.81,row.x)
			var point := Vector3(side*row.x,row.y+(.044*sin(a)+.033*cos(a))*chord,
					row.z-chord*u-split*(.007+.013*tip))
			var normal := Vector3(-slope*sin(a),sin(a),.1*cos(a)-sin(a)*.075)
			var tint: Color = BELLY.lerp(pigment,smoothstep(-.48,.25,sin(a)))
			tint = tint.lerp(WHITE,smoothstep(.67,.94,u))
			_vertex(point,normal,tint,WING,u)
		if i:
			_stitch(first-sides,sides)
		if i==0 or i==cuts:
			for k in range(1,sides-1):
				_face(first,first+k,first+k+1)

func _tail() -> void:
	for i in 25:
		var span := (i-12.)/12.
		var first := _points.size()
		var tip := -.382+.032*span*span+.014*pow(sin(PI*i/3.),2.)
		for k in 8:
			var a := TAU*k/8
			var u := (1.-cos(a))*.5
			var p := Vector3(span*lerpf(.045,.119,u),.006+.012*u+.006*span*span+.009*sin(a),lerpf(-.17,tip,u))
			_vertex(p,Vector3(-.07*span,sin(a),.1*cos(a)),WHITE,TAIL,u)
		if i:
			_stitch(first-8,8)
		if i==0 or i==24:
			for k in range(1,7):
				_face(first,first+k,first+k+1)

func _sculpt() -> ArrayMesh:
	_loft([Vector4(-.27,.009,.011,.007),Vector4(-.20,.005,.045,.032),
			Vector4(-.15,.001,.062,.048),Vector4(-.092,0,.078,.061),
			Vector4(-.029,-.004,.087,.074),Vector4(.027,-.004,.091,.082),
			Vector4(.081,.002,.085,.080),Vector4(.129,.012,.072,.070),
			Vector4(.165,.031,.059,.057),Vector4(.20,.046,.047,.047)],16,BODY)
	_bead(Vector3(0,.06,.189),Vector3(.059,.062,.079),WHITE)
	_loft([Vector4(.236,.052,.024,.017),Vector4(.262,.051,.023,.015),
			Vector4(.29,.049,.014,.013),Vector4(.309,.049,.013,.014),
			Vector4(.32,.047,.009,.011),Vector4(.327,.04,.003,.006),
			Vector4(.329,.036,.001,.001)],10,HEAD,BILL)
	for side in [-1.,1.]:
		_bead(Vector3(.052*side,.074,.213),Vector3(.005,.012,.011),AMBER)
		_bead(Vector3(.054*side,.074,.213),Vector3(.0045,.0085,.0084),BLACK)
		_bead(Vector3(.0575*side,.077,.216),Vector3(.0017,.0028,.0028),WHITE)
		_bead(Vector3(.020*side,.055,.271),Vector3(.0012,.0015,.0041),AMBER)
		_loft([Vector4(-.223,-.022,.015,.003),Vector4(-.19,-.033,.010,.007),
				Vector4(-.145,-.032,.006,.009),Vector4(-.132,-.025,.004,.006)],6,FEET,AMBER,side*.026)
		_wing(side)
	_tail()
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = _points
	data[Mesh.ARRAY_NORMAL] = _normals
	data[Mesh.ARRAY_COLOR] = _shades
	data[Mesh.ARRAY_TEX_UV] = _uv
	data[Mesh.ARRAY_INDEX] = _indices
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	result.custom_aabb = AABB(Vector3(-.86,-.85,-.44),Vector3(1.72,1.76,.81))
	return result
