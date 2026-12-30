extends RefCounted
## Kivotos Air • No. 06. A rigid passenger dirigible, +Z towards the bow.
## The entire airframe, cabin and contra-rotating screws share one indexed
## mesh and one material. UV.x is the finish. UV.y drives a port or starboard
## propeller in object space, leaving everything else rigid.
const PEARL := Color("fff9e8")
const BLUE := Color("1676ba")
const ROYAL := Color("194581")
const CYAN := Color("50dfec")
const GOLD := Color("ffbd47")
const BRASS := Color("d2893c")
const FOG := Color("aecade")
const SLATE := Color("476482")
const INK := Color("192e55")
const LAMP := Color("ffe0a4")
const RED := Color("fc5362")
const MINT := Color("46ffda")
const CLOTH := 1.
const GLASS := 2.
const LIGHT := 3.
const FLASH := 4.
const BEARING := 5.
const RADIAL := 96
const LENGTH := 26.2
const ENGINE := Vector3(9.28,-5.47,-4.49)
const SCREW_Z := -6.84

static var _mesh: ArrayMesh
var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colours := PackedColorArray()
var _tags := PackedVector2Array()
var _indices := PackedInt32Array()
var _rotor := 0.

static func mesh() -> ArrayMesh:
	if not _mesh:
		_mesh = new()._build()
	return _mesh

func _point(p: Vector3, n: Vector3, c: Color, kind: float) -> void:
	_points.append(p)
	_normals.append(n.normalized())
	_colours.append(c.srgb_to_linear())
	_tags.append(Vector2(kind,_rotor))

func _face(a: int, b: int, c: int) -> void:
	var cross := (_points[b]-_points[a]).cross(_points[c]-_points[a])
	if cross.length_squared()<1.e-14:
		return
	_indices.append(a)
	# Godot renders clockwise fronts. Flip the mirrored port faces here.
	if cross.dot(_normals[a]+_normals[b]+_normals[c])<0.:
		_indices.append(b)
		_indices.append(c)
	else:
		_indices.append(c)
		_indices.append(b)

func _panel(a: Vector3,b: Vector3,c: Vector3,d: Vector3,outward: Vector3,paint: Color,kind:=0.) -> void:
	var base := _points.size()
	var n := (b-a).cross(c-a)
	if n.length_squared()<1.e-15:
		n = (c-a).cross(d-a)
	if n.length_squared()<1.e-15:
		return
	if n.dot(outward)<0.:
		n = -n
	for v: Vector3 in [a,b,c,d]:
		_point(v,n,paint,kind)
	_face(base,base+1,base+2)
	_face(base,base+2,base+3)

func _sew(first: int, n: int) -> void:
	for i in n:
		var a := first+i
		var b := first+(i+1)%n
		_face(a,b,a+n)
		_face(a+n,b,b+n)

func _tube(a: Vector3,b: Vector3,r: float,t: float,c: Color,kind:=0.,n:=12,capped:=true) -> void:
	var axis := (b-a).normalized()
	var u := axis.cross(Vector3.UP if absf(axis.y)<.92 else Vector3.RIGHT).normalized()
	var v := axis.cross(u)
	var tilt := (r-t)/a.distance_to(b)
	var base := _points.size()
	for k in 2:
		for i in n:
			var angle := TAU*i/n
			var normal := u*cos(angle)+v*sin(angle)
			_point((a+normal*r) if k==0 else (b+normal*t),normal+axis*tilt,c,kind)
	_sew(base,n)
	if capped:
		for k in 2:
			var start := _points.size()
			for i in n:
				_point(_points[base+k*n+i],axis if k else -axis,c,kind)
			for i in range(1,n-1):
				_face(start,start+i,start+i+1)

func _rail(a: Vector3,b: Vector3,r: float,c: Color) -> void:
	_tube(a,b,r,r,c,0.,6,false)

func _block(p: Vector3, size: Vector3, c: Color, kind:=0.) -> void:
	for axis in 3:
		var a := Vector3.ZERO
		var b := Vector3.ZERO
		var k := Vector3.ZERO
		a[(axis+1)%3] = .5*size[(axis+1)%3]
		b[(axis+2)%3] = .5*size[(axis+2)%3]
		for s in [-1.,1.]:
			k[axis] = .5*size[axis]*s
			_panel(p-a-b+k,p+a-b+k,p+a+b+k,p-a+b+k,k,c,kind)

static func radius(q: float) -> float:
	return 7.14*sqrt(maxf(0.,1.-q*q))*(1.+.224*q-.092*q*q)

func _envelope() -> void:
	# The forward shoulder is fuller than the run aft. Cosine spacing
	# rounds the nose and the stern without pinching a ring of long faces.
	for k in 43:
		var t := (k/42.-.5)*(PI-.010)
		var q := sin(t)
		var z := LENGTH*q
		var r := radius(q)
		var slope := (radius(q+.000006)-radius(q-.000006))/(LENGTH*.000012)
		for i in RADIAL:
			var a := TAU*i/RADIAL
			var relief := 1.-.0047*cos(24.*a)
			var stitch := .071*sin(24.*a)
			var xy := Vector2(cos(a),sin(a))
			var normal := xy-Vector2(-xy.y,xy.x)*stitch
			var n := Vector3(normal.x,normal.y/.961,.35/LENGTH*normal.y-slope*relief)
			_point(Vector3(xy.x*r*relief,xy.y*r*.961*relief-.35*q,z),n,PEARL,CLOTH)
		if k:
			_sew((k-1)*RADIAL,RADIAL)
	# Restrained structural bands and the brass mooring cones at both poles.
	for z: float in [-21.73,-18.44,-15.91,16.92,20.62,23.74]:
		_collar(z,.24,ROYAL)
		_collar(z+.035,.085,GOLD,.103)
	for s: float in [-1.,1.]:
		var y := -.35*s
		_tube(Vector3(0,y,25.92*s),Vector3(0,y,26.26*s),1.23,.58,ROYAL,0.,24)
		_tube(Vector3(0,y,26.23*s),Vector3(0,y,26.56*s),.55,.25,GOLD,BEARING,20)
		_tube(Vector3(0,y,26.54*s),Vector3(0,y,26.73*s),.196,.108,LAMP,LIGHT)
	# Pressure valves and the radio mast sit on the high spine.
	for z: float in [-11.,-5.3,1.3,7.7,13.2]:
		var top := Vector3(0,radius(z/LENGTH)*.961-.35*z/LENGTH,z)
		_tube(top-Vector3.UP*.29,top+Vector3.UP*.12,.43,.39,SLATE)
		_tube(top+Vector3.UP*.1,top+Vector3.UP*.22,.48,.51,PEARL)
		_tube(top+Vector3.UP*.22,top+Vector3.UP*.31,.42,.35,GOLD)
	_rail(Vector3(0,6.83,1.3),Vector3(0,9.61,1.3),.091,SLATE)
	_rail(Vector3(0,6.56,-5.3),Vector3(0,9.41,1.3),.021,INK)
	_rail(Vector3(0,6.85,7.7),Vector3(0,9.41,1.3),.021,INK)
	_tube(Vector3(0,9.49,1.3),Vector3(0,9.82,1.3),.17,.124,RED,FLASH)

func _collar(z: float, width: float, c: Color, pad:=.058) -> void:
	var base := _points.size()
	for section: Vector2 in [Vector2(-.5,-.15),Vector2(-.5,pad),Vector2(.5,pad),Vector2(.5,-.15)]:
		var here: float = z+section.x*width
		var q := here/LENGTH
		var r := radius(q)+section.y
		for i in 64:
			var a := i*TAU/64.
			var n := Vector3(cos(a),sin(a),q*.37)
			if section.y<0:
				n=Vector3.BACK*section.x
			_point(Vector3(r*cos(a),r*.961*sin(a)-.35*q,here),n,c,BEARING)
	for i in 3:
		_sew(base+i*64,64)

# Each station gives Z, half-beam, roof and floor. The cockpit is a
# seven-pane observation bubble. Its profile follows the cabin chine.
const CABIN := [
	Vector4(-9.52,.321,-5.92,-7.93),Vector4(-8.12,1.82,-5.83,-9.21),
	Vector4(-6.22,2.41,-5.79,-10.33),Vector4(9.44,2.41,-5.79,-10.33),
	Vector4(11.63,2.23,-5.91,-10.16),Vector4(13.39,1.77,-6.02,-9.66),
	Vector4(14.91,.83,-6.38,-8.97),Vector4(15.31,0.,-6.49,-8.73)]
const PROFILE := [
	Vector2(.71,0.),Vector2(.94,.09),Vector2(.99,.142),Vector2(1.,.18),
	Vector2(1.,.574),Vector2(.98,.61),Vector2(.97,.682),Vector2(.898,.751),
	Vector2(.77,.922),Vector2(.485,1.)]

static func _section(row: Vector4,i: int,s: float) -> Vector3:
	var a: Vector2=PROFILE[i]
	return Vector3(row.y*s*a.x,lerpf(row.z,row.w,a.y),row.x)

func _cab() -> void:
	var colours := [ROYAL,PEARL,GOLD,PEARL,GOLD,BLUE,ROYAL,BLUE,ROYAL]
	for j in CABIN.size()-1:
		var a: Vector4=CABIN[j]
		var b: Vector4=CABIN[j+1]
		for s: float in [-1.,1.]:
			for i in PROFILE.size()-1:
				var glass := i==3 and j!=2
				var n := Vector3(s,-.42 if i>=6 else .27,0)
				_panel(_section(a,i,s),_section(b,i,s),_section(b,i+1,s),_section(a,i+1,s),
						n,BLUE if glass else colours[i],GLASS if glass else 0.)
			if j!=2:
				_rail(_section(a,3,s),_section(a,4,s),.086,INK)
				_rail(_section(a,4,s),_section(b,4,s),.055,PEARL)
		for i: int in [0,9]:
			_panel(_section(a,i,1.),_section(b,i,1.),_section(b,i,-1.),_section(a,i,-1.),
					Vector3.DOWN if i else Vector3.UP,ROYAL)
	var stern: Vector4=CABIN[0]
	for i in PROFILE.size()-1:
		_panel(_section(stern,i,1.),_section(stern,i,-1.),_section(stern,i+1,-1.),
				_section(stern,i+1,1.),Vector3.FORWARD,ROYAL)
	for s: float in [-1.,1.]:
		_saloon(s)
		for z: float in [-6.16,-.47,5.65,10.41]:
			var a := Vector3(s*2.05,-6.21,z)
			var b := Vector3(s*4.43,-4.39,z-1.46)
			_rail(a,b,.146,SLATE)
			_rail(a,b+Vector3(0,.31,2.67),.075,GOLD)
			_tube(b-Vector3.UP*.36,b+Vector3.UP*.34,.22,.36,ROYAL)
		_rail(Vector3(s*1.11,-10.29,-5.82),Vector3(s*1.11,-10.29,9.21),.139,GOLD)
		_rail(Vector3(s*2.06,-9.49,-5.99),Vector3(s*2.06,-9.49,9.42),.085,PEARL)
	for z: float in [-4.86,-1.81,2.28,6.49]:
		_block(Vector3(0,-10.37,z),Vector3(1.76,.08,1.24),INK)
		for i in 4:
			_block(Vector3(0,-10.43,z-.42+.28*i),Vector3(1.59,.13,.112),SLATE)
	_tube(Vector3(0,-10.02,9.81),Vector3(0,-10.64,9.81),1.19,.96,GOLD,BEARING,20)
	_tube(Vector3(0,-10.63,9.81),Vector3(0,-11.16,9.81),.95,.42,BLUE,GLASS,20)
	_tube(Vector3(0,-11.16,9.81),Vector3(0,-11.23,9.81),.42,.37,LAMP,LIGHT,16)

func _saloon(s: float) -> void:
	var right := Vector3.RIGHT*s
	for k in 8:
		var p := Vector3(2.387*s,-7.62,-3.39+1.455*k)
		_tube(p,p+right*.105,.674,.652,ROYAL,0.,20)
		_tube(p+right*.105,p+right*.159,.577,.566,GOLD,BEARING,20)
		_tube(p+right*.159,p+right*.174,.481,.472,BLUE,GLASS,20)
		_rail(p+right*.187+Vector3(0,.114,-.467),p+right*.187+Vector3(0,.114,.467),.043,INK)
		for j in 4:
			var offset := Vector3(0,cos(j*PI/2.),sin(j*PI/2.))*.608
			_tube(p+offset+right*.09,p+offset+right*.14,.041,.038,PEARL,0.,6)
	for z: float in [-5.17,8.51]:
		var p := Vector3(s*2.38,-7.74,z)
		_block(p,Vector3(.17,2.92,1.29),INK)
		_block(p+right*.094,Vector3(.092,2.71,1.09),BLUE)
		_block(p+right*.153+Vector3.UP*.54,Vector3(.086,.88,.81),BLUE,GLASS)
		_block(p+right*.17+Vector3(0,-.22,.23),Vector3(.137,.083,.273),GOLD)
		_block(p+right*.17+Vector3.DOWN*1.24,Vector3(.32,.09,1.24),FOG)
	for i in 7:
		_block(Vector3(2.052*s,-9.601,-4.3+2.08*i),Vector3(.186,.094,.419),LAMP,LIGHT)

func _fin(v: Vector3, n: Vector3, profile: Vector4, side: float, edge: int) -> Vector3:
	var width := .928 if edge==1 else (.52 if edge==2 else .31)
	return Vector3(0,.28,0)+v*profile.x+n*side*profile.w*width+Vector3.BACK*lerpf(
			profile.y,profile.z,[0.,.28,.89,1.][edge])

func _tail(axis: Vector3, nav: Color) -> void:
	var n := axis.cross(Vector3.BACK)
	# A swept, tapered four-way empennage. The rudder hinge and the
	# leading edge are two distinct folds, visible from both faces.
	var stations := [
		Vector4(1.01,-23.2,-13.63,.42),Vector4(4.1,-24.46,-15.45,.39),
		Vector4(5.48,-24.91,-16.69,.35),Vector4(5.81,-25.02,-17.,.33),
		Vector4(8.86,-26.02,-20.38,.23),Vector4(9.42,-26.12,-21.04,.2),
		Vector4(10.08,-26.17,-22.09,.105)]
	var pattern := [PEARL,BLUE,GOLD,BLUE,PEARL,ROYAL]
	for i in stations.size()-1:
		var a: Vector4=stations[i]
		var b: Vector4=stations[i+1]
		for s: float in [-1.,1.]:
			for j in 3:
				var tint: Color = [ROYAL,pattern[i],GOLD][j]
				_panel(_fin(axis,n,a,s,j),_fin(axis,n,b,s,j),_fin(axis,n,b,s,j+1),
						_fin(axis,n,a,s,j+1),n*s,tint)
			_rail(_fin(axis,n,a,s,1),_fin(axis,n,b,s,1),.051,INK)
		for j: int in [0,3]:
			_panel(_fin(axis,n,a,-1.,j),_fin(axis,n,b,-1.,j),_fin(axis,n,b,1.,j),
					_fin(axis,n,a,1.,j),Vector3.BACK if j else Vector3.FORWARD,ROYAL)
	for j in 3:
		_panel(_fin(axis,n,stations[-1],-1.,j),_fin(axis,n,stations[-1],1.,j),
				_fin(axis,n,stations[-1],1.,j+1),_fin(axis,n,stations[-1],-1.,j+1),axis,ROYAL)
	var p := Vector3(0,.28,-22.38)+axis*10.06
	_tube(p,p+axis*.24,.22,.18,nav,FLASH)
	_rail(Vector3(0,.28,-22.3)+axis*7.61,Vector3(0,.28,-15.54)+axis*4.13,.044,FOG)

func _engine(s: float) -> void:
	var p := Vector3(s*ENGINE.x,ENGINE.y,ENGINE.z)
	var start := Vector3(1.73*s,-6.71,-2.93)
	_rail(start,p+Vector3(0,0,1.14),.216,ROYAL)
	_rail(start,p+Vector3(0,0,-1.18),.161,GOLD)
	_rail(start+Vector3(0,1.02,-2.51),p,.296,PEARL)
	_rail(Vector3(s*5.21,-4.18,-2.62),p,.106,SLATE)
	var profile := [
		Vector2(-2.31,.38),Vector2(-1.91,.56),Vector2(-1.48,.89),
		Vector2(-1.26,.93),Vector2(.59,1.11),Vector2(.93,1.16),
		Vector2(1.63,1.12),Vector2(2.06,.9),Vector2(2.21,.71)]
	var shades := [INK,GOLD,ROYAL,PEARL,BLUE,ROYAL,PEARL,GOLD]
	for k in profile.size()-1:
		var a: Vector2=profile[k]
		var b: Vector2=profile[k+1]
		_tube(p+Vector3.BACK*a.x,p+Vector3.BACK*b.x,a.y,b.y,shades[k],0.,24,k==7)
	for k in 12:
		var spoke := Vector3(cos(TAU*k/12.),sin(TAU*k/12.),0.)
		_rail(p+spoke*.951-Vector3.BACK*1.12,p+spoke*1.13+Vector3.BACK*.58,.038,SLATE)
		_rail(p+spoke*.21+Vector3.BACK*2.31,p+spoke*.58+Vector3.BACK*2.29,.06,SLATE)
	_tube(p+Vector3.BACK*2.19,p+Vector3.BACK*2.26,.621,.605,INK,0.,24)
	_tube(p+Vector3.BACK*2.18,p+Vector3.BACK*2.53,.26,.13,CYAN,LIGHT)
	_tube(p-Vector3.BACK*2.61,p-Vector3.BACK*2.17,.13,.391,BRASS,BEARING,20)
	_rotor = s
	for k in 4:
		_blade(Vector3(p.x,p.y,SCREW_Z),TAU*k/4.,s)
	_rotor = 0.

func _blade(centre: Vector3,angle: float,s: float) -> void:
	var u := Vector3(cos(angle),sin(angle),0.)
	var v := Vector3(-u.y,u.x,0.)*s
	var profile := [
		Vector3(.21,.085,.0),Vector3(.47,.16,.016),Vector3(1.4,.192,.091),
		Vector3(1.94,.174,.24),Vector3(2.12,.135,.304),Vector3(2.22,.057,.358)]
	for i in profile.size()-1:
		var a: Vector3=profile[i]
		var b: Vector3=profile[i+1]
		var pa := centre+u*a.x+v*a.z
		var pb := centre+u*b.x+v*b.z
		var edge := v+Vector3.BACK*.49
		var p := [pa-edge*a.y,pb-edge*b.y,pb+edge*b.y,pa+edge*a.y]
		var shade := GOLD if i==3 else INK
		_panel(p[0],p[1],p[2],p[3],Vector3.BACK,shade)
		_panel(p[3],p[2],p[1],p[0],Vector3.FORWARD,shade)

func _build() -> ArrayMesh:
	_envelope()
	_cab()
	_tail(Vector3.UP,LAMP)
	_tail(Vector3.DOWN,LAMP)
	_tail(Vector3.LEFT,RED)
	_tail(Vector3.RIGHT,MINT)
	_engine(-1.)
	_engine(1.)
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = _points
	data[Mesh.ARRAY_NORMAL] = _normals
	data[Mesh.ARRAY_COLOR] = _colours
	data[Mesh.ARRAY_TEX_UV] = _tags
	data[Mesh.ARRAY_INDEX] = _indices
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	result.custom_aabb = AABB(Vector3(-11.8,-11.5,-27),Vector3(23.6,22.4,54))
	return result
