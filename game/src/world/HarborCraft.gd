extends RefCounted
## The four boats share municipal trim and a yard's library of fittings. Each
## hull, cabin and rig is lofted in local metres (+Z forward, sea at Y=0).
## The one-time build emits indexed, vertex-painted meshes, not thousands of
## nodes. A route only needs a body, glazing and two painted nameplates.
const PAINT := preload("res://src/world/marine_paint.gdshader")
const GLASS := preload("res://src/world/marine_glass.gdshader")
const FONT := preload("res://assets/fonts/KivotosUI-Black.otf")
const WHITE := Color("fffbed")
const PEARL := Color("d2e8ef")
const FOG := Color("97b8ca")
const INK := Color("1f3555")
const BLUE := Color("244d7b")
const WINDOW := Color("235674")
const RUBBER := Color("19283b")
const TEAK := Color("c88e64")
const GOLD := Color("ffbc48")
const LEMON := Color("ffdf79")
const LIFE := Color("ff673c")
const CORAL := Color("ee4a5a")
const AQUA := Color("3dffdc")
const LIGHT := Color("ffe8a1")
const TRIM := [Color("17bcbd"),Color("f86471"),Color("ff9d33"),Color("508ad2")]
const BODY := [Color("125596"),Color("a3395a"),Color("28435c"),Color("224889")]
const YACHT := 3
const DISPATCH := 2
const CAFE := 1
const FLAT := 0.
const LAMP := 1.
const FLASH := 2.
const CLOTH := 3.
const WOOD := 4.
const CHROME := 5.
const SPRAY := 6.
const SAIL := 7.
const DECK := 1.36
# The hull stations narrow at the transom. More stations in the bow maintain
# a continuous sheer as seen in profile, from above and near the waterline.
const OUTLINE := [
	Vector2(-8.24,1.83),Vector2(-8.13,2.09),Vector2(-7.88,2.28),
	Vector2(-7.46,2.42),Vector2(-6.64,2.54),Vector2(-5.43,2.61),
	Vector2(-3.2,2.64),Vector2(-.2,2.64),Vector2(2.14,2.62),
	Vector2(3.43,2.57),Vector2(4.58,2.49),Vector2(5.53,2.34),
	Vector2(6.3,2.14),Vector2(6.99,1.86),Vector2(7.51,1.55),
	Vector2(8.02,1.15),Vector2(8.44,.67),Vector2(8.65,.36),Vector2(8.84,.03)]
static var cache := {}
static var helmsman: ArrayMesh

class PaintBatch:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()

	func facet(a: Vector3,b: Vector3,c: Vector3,d: Vector3,normal: Vector3,tint: Color,mode: float=0.,u := 0.,v := 0.) -> void:
		var start := points.size()
		var cross := (b-a).cross(c-a)
		var winding := cross.dot(normal)>=0.
		var unit := cross.normalized()*(1. if winding else -1.)
		for p in [a,b,c,d]:
			points.append(p)
			colours.append(tint)
			normals.append(unit)
		uv.append(Vector2(mode,u))
		uv.append(Vector2(mode,v))
		uv.append(Vector2(mode,v))
		uv.append(Vector2(mode,u))
		# Clockwise winding in Godot, including the opposite side of the hull.
		indices.append(start)
		indices.append(start+2 if winding else start+1)
		indices.append(start+1 if winding else start+2)
		if c!=d:
			indices.append(start)
			indices.append(start+3 if winding else start+2)
			indices.append(start+2 if winding else start+3)

	func mesh() -> ArrayMesh:
		var parts := []
		parts.resize(Mesh.ARRAY_MAX)
		parts[Mesh.ARRAY_VERTEX] = points
		parts[Mesh.ARRAY_NORMAL] = normals
		parts[Mesh.ARRAY_COLOR] = colours
		parts[Mesh.ARRAY_TEX_UV] = uv
		parts[Mesh.ARRAY_INDEX] = indices
		var result := ArrayMesh.new()
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,parts)
		return result

var solid := PaintBatch.new()
var panes := PaintBatch.new()
var kind := 0
var accent: Color = TRIM[0]
var hull: Color = BODY[0]

static func costume(design: int) -> Dictionary:
	if not cache.has(design):
		var ship = new()
		cache[design] = ship._build(design)
	return cache[design]

static func attach(parent: Node3D, design: int, prefix: String,
		paint: ShaderMaterial,glass: ShaderMaterial, remote := false) -> void:
	var data := costume(design)
	for id in ["Body","Glass"]:
		var part := MeshInstance3D.new()
		part.name = id
		part.mesh = data[id]
		part.material_override = paint if id=="Body" else glass
		if id=="Glass":
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(part)
	if design==0 and remote:
		if not helmsman:
			var build = new()
			build._robot(3.76,3.343,1.98)
			helmsman = build.solid.mesh()
		var pilot := MeshInstance3D.new()
		pilot.name = "Helmsman"
		pilot.mesh = helmsman
		pilot.material_override = paint
		parent.add_child(pilot)
	for side in [-1,1]:
		var tag := Label3D.new()
		tag.name = "Port" if side==1 else "Starboard"
		tag.position = Vector3(side*2.659,.83,.12)
		tag.rotation.y = side*PI*.5
		tag.text = prefix
		tag.font_size = 64
		tag.font = FONT
		tag.pixel_size = .0053
		tag.modulate = WHITE
		tag.outline_size = 0
		tag.double_sided = false
		tag.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		tag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tag.visibility_range_end = 95.0
		tag.visibility_range_end_margin = 25.
		tag.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		parent.add_child(tag)

func _build(design: int) -> Dictionary:
	kind = design
	accent = TRIM[design]
	hull = BODY[design]
	_hull()
	_fittings()
	_spray()
	match design:
		CAFE: _cafe()
		DISPATCH: _tug()
		YACHT: _sailboat()
		_: _express()
	return {"Body":solid.mesh(),"Glass":panes.mesh()}

func _plate(p: Vector3,x: Vector3,y: Vector3,out: Vector3,col: Color,mode := FLAT) -> void:
	solid.facet(p-x-y,p+x-y,p+x+y,p-x+y,out,col,mode)

func _box(x: float,y: float,z: float,sx: float,sy: float,sz: float,
		col: Color,mode := FLAT,turn := 0.) -> void:
	var p := Vector3(x,y,z)
	var u := Vector3.RIGHT.rotated(Vector3.UP,turn)*(sx*.5)
	var v := Vector3.UP*(sy*.5)
	var w := Vector3.BACK.rotated(Vector3.UP,turn)*(sz*.5)
	_plate(p+w,u,v,w,col,mode)
	_plate(p-w,u,v,-w,col,mode)
	_plate(p+u,w,v,u,col,mode)
	_plate(p-u,w,v,-u,col,mode)
	_plate(p+v,u,w,v,col,mode)
	_plate(p-v,u,w,-v,col,mode)

func _bar(a: Vector3,b: Vector3,r: float,col: Color,n := 6,mode := FLAT,r2 := -1.,caps := true) -> void:
	var direction := a.direction_to(b)
	var u := direction.cross(Vector3.RIGHT if absf(direction.x)<.74 else Vector3.UP).normalized()
	var v := direction.cross(u)
	if r2<0.:
		r2 = r
	var p := u
	for j in n:
		var angle := TAU*float(j+1)/n
		var q := u*cos(angle)+v*sin(angle)
		solid.facet(a+p*r,a+q*r,b+q*r2,b+p*r2,p+q,col,mode)
		if caps:
			solid.facet(a,a+p*r,a+q*r,a+q*r,-direction,col,mode)
			solid.facet(b,b+p*r2,b+q*r2,b+q*r2,direction,col,mode)
		p = q

func _post(x: float,y: float,z: float,r: float,h: float,col: Color,n := 10,mode := FLAT,r2 := -1.) -> void:
	_bar(Vector3(x,y,z),Vector3(x,y+h,z),r,col,n,mode,r2)

func _loop(center: Vector3,axis: Vector3,r: float,width: float,col: Color,n := 24,buoy := false,mode := FLAT) -> void:
	var v := Vector3.FORWARD if axis==Vector3.UP else Vector3.UP
	var u := v.cross(axis)
	var p := center+v*r
	for i in n:
		var angle := float(i+1)/n*TAU
		var q := center+(v*cos(angle)+u*sin(angle))*r
		var shade := WHITE if buoy and ((i+1)%(n/4))<2 else col
		_bar(p,q,width,shade,7,mode,-1.,false)
		p = q

func _band(row: Vector2, side: float, width: float, y: float) -> Vector3:
	var prow := smoothstep(3.1,8.9,row.x)
	var flare := maxf(0,1.-y/DECK)
	var end := row.x-.54*pow(prow,1.4)*flare+.24*smoothstep(6.9,8.25,-row.x)*flare
	return Vector3(row.y*width*side,y+prow*maxf(0,y-.6)*.29,end)

func _hull() -> void:
	# Narrow boot stripe, broad colour field, rubbing strake and an overhanging
	# cap rail are actual changes to the hull section, not thin overlapping quads.
	var chines := [
		[-.93,.32,INK],[-.51,.76,INK],[-.17,.92,INK],[.155,.951,RUBBER],
		[.225,.96,WHITE],[.36,.97,accent],[.47,.977,LEMON],[.513,.981,hull],
		[.969,1.,hull],[1.06,1.003,WHITE],[1.085,1.024,RUBBER],
		[1.164,1.025,INK],[1.187,1.,FOG],[1.287,1.,WHITE],[1.349,1.,PEARL]]
	var from: Vector2 = OUTLINE[0]
	for row in OUTLINE:
		for j in range(1,chines.size()):
			var lo: Array = chines[j-1]
			var hi: Array = chines[j]
			var n := Vector3(0.,.43 if hi[1]<lo[1] else -.13,0.)
			for s in [-1.,1.]:
				if row!=from:
					solid.facet(_band(from,s,lo[1],lo[0]),_band(row,s,lo[1],lo[0]),
						_band(row,s,hi[1],hi[0]),_band(from,s,hi[1],hi[0]),n+Vector3.RIGHT*s,hi[2])
			if row==OUTLINE[0] or row==OUTLINE.back():
				solid.facet(_band(row,-1,lo[1],lo[0]),_band(row,1,lo[1],lo[0]),
					_band(row,1,hi[1],hi[0]),_band(row,-1,hi[1],hi[0]),
					Vector3.BACK*signf(row.x),hi[2])
		if row!=from:
			solid.facet(_band(from,-1.,1.,1.349),_band(from,1.,1.,1.349),
				_band(row,1.,1.,1.349),_band(row,-1.,1.,1.349),Vector3.UP,TEAK,WOOD)
			solid.facet(_band(from,-1.,.32,-.93),_band(from,1.,.32,-.93),
				_band(row,1.,.32,-.93),_band(row,-1.,.32,-.93),Vector3.DOWN,INK)
		from = row
	# An inset enamel name panel on the straight side plating.
	for s in [-1.,1.]:
		_box(s*2.625,.785,.12,.057,.469,3.83,hull)
		for k in [-1.,1.]:
			_box(s*2.65,.785,k*1.884+.12,.012,.395,.042,LEMON)

func _fittings() -> void:
	for s in [-1.,1.]:
		var previous := Vector3.ZERO
		for i in OUTLINE.size():
			var foot := _band(OUTLINE[i],s,.967,DECK)
			if i in [0,2,4,5,6,7,8,9,10,11,12,14,16,18]:
				_bar(foot-Vector3.UP*.065,foot+Vector3.UP*.85,.032,WHITE)
			if previous!=Vector3.ZERO:
				for y in [.39,.823]:
					var rise: Vector3 = Vector3.UP*y
					_bar(previous+rise,foot+rise,.037 if y>.6 else .018,TEAK if y>.6 else WHITE,7,FLAT,-1.,false)
			previous=foot
		# A string of shielded warm lights along the sheer.
		for j in range(-5,6):
			_box(s*2.613,1.277,j*.91,.042,.041,.298,LIGHT,LAMP)
		for z in [-5.38,-3.33,3.32,5.06]:
			# Inflatable fenders hang from the lower rung.
			var x: float = s*(2.68 if z<4. else 2.59)
			_bar(Vector3(x-s*.22,DECK+.36,z),Vector3(x,.93,z),.014,PEARL)
			_post(x,.49,z,.135,.59,WHITE,10)
			_post(x,.405,z,.074,.096,BLUE,10,FLAT,.135)
			_post(x,1.08,z,.136,.106,accent,10,FLAT,.05)
		for z in [-6.83,6.47]:
			_post(s*1.60,1.34,z,.112,.18,INK)
			_box(s*1.60,1.54,z,.156,.092,.44,INK)
		for z in ([-7.06] if kind==DISPATCH else [-7.06,-6.42,4.12]):
			var offset := 2.472 if z<-7. else 2.544 if z<-5. else 2.52
			_bar(Vector3(s*(offset-.1),.76,z),Vector3(s*(offset+.066),.76,z),.166,PEARL,14)
			_bar(Vector3(s*(offset+.066),.76,z),Vector3(s*(offset+.079),.76,z),.129,WINDOW,14)
		if kind!=CAFE:
			for k in 3:
				# Coils lie on the rising sweep of the foredeck.
				_loop(Vector3(s*1.016,1.52+k*.006,6.61),Vector3.UP,.146+.061*k,.031,LEMON,20)
		for y in [1.75,2.18]:
			_bar(Vector3(s*1.8,y,-8.16),Vector3(s*.8,y,-8.16),.031,WHITE)
		_post(s*.8,1.31,-8.16,.029,.91,WHITE)
	_box(0,1.18,-8.61,2.23,.14,.81,TEAK,WOOD)
	for s in [-1.,1.]:
		_bar(Vector3(s*.41,1.34,-8.27),Vector3(s*.41,-.1,-8.78),.024,PEARL)
	for j in 5:
		_bar(Vector3(-.42,1.28-j*.27,-8.30-j*.092),Vector3(.42,1.28-j*.27,-8.30-j*.092),.033,TEAK)
	_post(0,1.36,7.82,.043,1.43,INK)
	_post(0,2.76,7.82,.08,.122,LIGHT,10,LAMP)

func _spray() -> void:
	# A few swept droplets break the waterline physically at the two shoulders.
	# Their ballistic ascent and fall are evaluated in the hull vertex shader.
	for s in [-1.,1.]:
		for i in 51:
			var z := 6.75-4.21*fmod(i*.61803+.3,1.)
			var x: float = s*(2.79-1.26*pow(maxf(0,(z-3.47)/4.06),2))
			var center := Vector3(x,0,z)
			var r := .014+.054*pow(absf(sin(48.53*i)),2.)
			var cap := Vector3.UP*r*.81
			var start := Vector3.RIGHT*r
			for j in 4:
				var end := start.rotated(Vector3.UP,PI/2)
				end.z *= 1.42 if j%2==0 else .704
				var phase: float = (i*2.328+3.1)*s
				solid.facet(center+start,center+end,center+cap,center+cap,Vector3.UP,WHITE,SPRAY,phase,phase)
				solid.facet(center+end,center+start,center-cap,center-cap,Vector3.DOWN,WHITE,SPRAY,phase,phase)
				start = end

func _rail(a: Vector3,b: Vector3,count: int, height := .85, bar := WHITE) -> void:
	for i in count+1:
		var p := a.lerp(b,float(i)/count)
		_bar(p-Vector3.UP*.067,p+Vector3.UP*height,.03,bar)
	for y in [height*.45,height]:
		_bar(a+Vector3.UP*y,b+Vector3.UP*y,.039 if y==height else .018,TEAK if y==height else bar)

func _bench(x: float,y: float,z: float,direction: int,col: Color, width := 1.27) -> void:
	_box(x,y+.16,z,width*.88,.30,.42,INK)
	_box(x,y+.345,z,width,.125,.54,col)
	_box(x,y+.56,z-direction*.24,width,.52,.127,col)
	_box(x,y+.824,z-direction*.24,width,.056,.14,WHITE)
	for side in [-1.,1.]:
		_box(x+side*(width*.5-.05),y+.48,z,.076,.216,.365,PEARL)

func _wheel(p: Vector3, s: float, z: float, low: float, high: float) -> void:
	_loop(p,Vector3.BACK,s,.022,INK,24)
	for i in 6:
		_bar(p,p+Vector3(s*cos(i*TAU/6),s*sin(i*TAU/6),0),.012,PEARL)
	_bar(p-Vector3.BACK*.035,p+Vector3.BACK*.035,.061,hull,10)
	_bar(p,Vector3(p.x,low,z),.043,INK)
	_box(p.x,high,z,.65,.21,.19,INK)
	_box(p.x,high,z-.1,.57,.13,.013,AQUA,LAMP)

func _house(y: float,start: float,finish: float,beam: float,h: float,wind: int,pilot: bool) -> void:
	var z := .5*(start+finish)
	var length := finish-start
	var base := y+h*.32
	var sill := base-y
	var top := y+h
	var rise := .22 if pilot else .06
	# Three sides of the lounge and an open aft gangway.
	_box(0,base-.5*sill,finish,beam*2,sill,.064,WHITE)
	for k in [-1.,1.]:
		_box(k*beam,base-.5*sill,z,.069,sill,length,WHITE)
		_box(k*beam,base-.125,z,.079,.124,length,accent)
		_box(k*beam,base,z,.096,.065,length,INK)
		_box(k*(beam+.46)*.5,y+h*.5,start,beam-.46,h,.114,WHITE)
		_box(k*.49,y+h*.47,start,.083,h,.142,accent)
		_box(k*(beam+.46)*.5,base+.45,start-.062,(beam-.46)*.64,.73,.066,INK)
		_box(k*(beam+.46)*.5,base+.45,start-.103,(beam-.46)*.59,.64,.03,Color("5888a4"))
		for j in wind:
			var a := start+length*j/wind
			var b := start+length*(j+1)/wind
			var da := Vector3(beam*k,base,a)
			var db := Vector3(beam*k,base,b)
			var up := Vector3(0.,top-base,0.)
			var lean := Vector3.BACK*rise if j==wind-1 else Vector3.ZERO
			panes.facet(da,db,db+up+lean,da+up,Vector3.RIGHT*k,WINDOW)
			if j==0:
				_bar(da,da+up,.055,INK,6)
			_bar(db,db+up+lean,.055,INK,6)
			_bar(da+up*.83,db+up*.83+lean*.83,.023,PEARL,5)
			# Short ventilator windows and a waiting-room brass strip.
			_bar(da+up*.04,db+up*.04+lean*.04,.02,LEMON,5)
	var divs := 5 if pilot else 6
	for j in divs:
		var a := Vector3(lerpf(-beam,beam,float(j)/divs),base,finish)
		var b := Vector3(lerpf(-beam,beam,float(j+1)/divs),base,finish)
		var up := Vector3(0,top-base,rise)
		panes.facet(a,b,b+up,a+up,Vector3.BACK,WINDOW)
		if j>0:
			_bar(a,a+up,.05,INK)
		_bar(a,b,.037,accent)
		if pilot and j!=2:
			_bar(a+up*.04+Vector3(.14,0,.046),b+up*.67+Vector3(-.14,0,.042),.014,INK)
	_box(0,top-.075,start,beam*2,.195,.132,hull)
	_box(0,top+.047,z+.08,beam*2+.72,.176,length+.79,WHITE)
	_box(0,top+.135,z+.08,beam*2+.75,.08,length+.82,accent)
	_box(0,top+.205,z+.08,beam*2+.50,.069,length+.59,TEAK,WOOD)
	for k in [-1.,1.]:
		_box(k*beam,top-.075,z,.117,.155,length+.3,INK)
		_box(k*(beam+.205),top-.057,z,.086,.071,length+.24,LIGHT,LAMP)
		_box(k*beam*.67,top-.095,z,.09,.127,length-.48,LIGHT,LAMP)
		_post(k*(beam+.26),top+.166,finish+.25,.095,.13,CORAL if k>0 else AQUA,10,LAMP)
	if pilot:
		_box(0,y+.39,finish-.359,beam*1.78,.78,.54,hull)
		_box(0,y+.78,finish-.359,beam*1.84,.09,.61,INK)
		_wheel(Vector3(0,y+.91,finish-.777),.208,finish-.53,y+.54,y+.91)
		_box(.78,y+.96,finish-.419,.46,.246,.075,BLUE)
		_box(.78,y+.96,finish-.462,.41,.186,.021,Color("10c7dd"),LAMP)
		if kind==0:
			_bench(0,y,finish-2.07,1,BLUE,.78)
			_box(0,y+.08,finish-1.342,1.1,.16,.79,TEAK,WOOD)
		else:
			_robot(y,finish-1.357,h)
	else:
		for side in [-1.,1.]:
			for j in 6:
				_bench(beam*.579*side,y,start+1.+j*(length-1.56)/6,1 if j<4 else -1,accent if j%3==0 else BLUE)

func _robot(y:float,z:float,h:float) -> void:
	# The unstaffed harbour services have a little cylindrical autopilot,
	# complete with telegraph arms and a luminous visor.
	var level := y+minf(1.15,h-.49)
	_post(0,y,z,.194,level-y-.23,BLUE)
	_post(0,level-.19,z,.296,.425,PEARL,20)
	_post(0,level-.13,z,.302,.292,INK,20)
	_post(0,level+.201,z,.344,.056,accent,18)
	_post(0,level+.238,z,.267,.104,WHITE,16,FLAT,.217)
	for s in [-1.,1.]:
		_box(s*.102,level,z+.29,.063,.134,.044,AQUA,LAMP)
		_bar(Vector3(s*.21,level-.26,z),Vector3(s*.31,level-.39,z+.16),.072,INK)
		_bar(Vector3(s*.31,level-.39,z+.16),Vector3(s*.182,y+.94,z+.54),.058,PEARL)

func _stairs(level: float) -> void:
	# Exterior stair and handrails between the transom and upper promenade.
	var offset := -6.07
	for i in 12:
		var u := (i+.5)/12.
		_box(lerpf(-1.68,1.65,u),lerpf(DECK,level,u),offset,.302,.106,1.02,TEAK,WOOD)
	_box(1.70,level-.057,-5.89,.91,.113,1.37,TEAK,WOOD)
	for s in [-1.,1.]:
		var a := Vector3(-1.76,DECK,-6.07+s*.52)
		var b := Vector3(1.69,level,-6.07+s*.52)
		_bar(a,b,.095,WHITE)
		_rail(a,b,6)
	_rail(Vector3(1.78,level,-6.57),Vector3(2.11,level,-6.57),1)
	_rail(Vector3(2.13,level,-6.54),Vector3(2.13,level,-5.32),2)

func _mast(y: float,z: float) -> void:
	_post(0,y,z,.27,.125,INK,16)
	_post(0,y+.09,z,.11,1.86,WHITE,12,FLAT,.044)
	_post(0,y+1.96,z,.09,.12,LIFE,12,FLASH)
	_box(0,y+1.13,z,1.44,.068,.11,INK)
	_post(0,y+.51,z,.16,.24,PEARL)
	_box(0,y+.76,z,.96,.137,.126,WHITE)
	_box(0,y+.79,z+.065,.92,.036,.021,accent)
	for s in [-1.,1.]:
		_post(s*.63,y+1.16,z,.09,.115,LIGHT,12,LAMP)
		_bar(Vector3(s*.67,y,z-.7),Vector3(s*.67,y+1.13,z-.9),.014,INK)
		_bar(Vector3(0,y+.96,z),Vector3(s*.99,y,z+.82),.014,INK)
	# A small, double-faced streaming pennant. The hoist is pinned to the mast.
	for i in 12:
		var u := i/12.
		var v := (i+1)/12.
		var a := Vector3(0,y+1.41,z-u*1.34)
		var b := Vector3(0,y+1.41,z-v*1.34)
		var c := LEMON if i in [2,3] else accent
		solid.facet(a,b,b+Vector3.UP*.39,a+Vector3.UP*.39,Vector3.RIGHT,c,CLOTH,u,v)
		solid.facet(a,b,b+Vector3.UP*.39,a+Vector3.UP*.39,Vector3.LEFT,c,CLOTH,u,v)

func _funnel(x: float,y: float,z: float) -> void:
	var base := Vector3(x,y,z)
	var shaft := Vector3(0,1.48,-.32)
	var previous := base
	for stage in [[.12,.42,INK],[.54,.37,hull],[.72,.37,accent],[.83,.37,WHITE],[1.,.375,INK]]:
		var p: Vector3 = base+shaft*float(stage[0])
		_bar(previous,p,stage[1],stage[2],14)
		previous = p

func _lifering(side: float,base: float,z: float,x: float) -> void:
	var center := Vector3(side*x,base+.42,z)
	_loop(center,Vector3.RIGHT,.284,.083,LIFE,24,true)
	_loop(center,Vector3.RIGHT,.385,.014,PEARL,28)
	for s in [-1.,1.]:
		_bar(center+Vector3(0,.20,.22*s),center+Vector3(-side*.122,.407,.22*s),.019,INK)

func _halo(y:float,z:float,r:float) -> void:
	# Observatory crest in two joined elliptic arcs, four-point glint and orbit.
	_loop(Vector3(0,y,z),Vector3.UP,r,.052,LEMON,36,false,LAMP)
	_loop(Vector3(0,y,z),Vector3.UP,.84*r,.024,WHITE,30)
	for i in 4:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/4)
		var across := Vector3.UP.cross(axis)
		var p := Vector3(0,y,z)
		solid.facet(p+across*r*.14,p+axis*r*.72,p-across*r*.14,p-axis*r*.12,Vector3.UP,WHITE,LAMP)

func _express() -> void:
	_house(DECK,-5.18,4.93,1.967,2.16,8,false)
	var upper := 3.76
	_house(upper,-.13,4.7,1.63,1.98,4,true)
	_stairs(upper)
	_rail(Vector3(-2.14,upper,-5.43), Vector3(1.13,upper,-5.43),6)
	_mast(6.,.59)
	# Flush inlaid roof and an illuminated stripe down the nose.
	_box(0,5.997,2.60,3.75,.067,4.94,hull)
	_halo(6.05,3.,1.19)
	_box(0,4.005,4.752,.57,.55,.07,hull)
	_loop(Vector3(0,4.015,4.796),Vector3.BACK,.189,.026,LEMON,18,false,LAMP)
	for k in 4:
		var p := Vector3(0,4.015,4.806)
		var a := Vector3.RIGHT.rotated(Vector3.BACK,k*PI*.5)
		var u := a.cross(Vector3.BACK)
		solid.facet(p+u*.034,p+a*.137,p-u*.034,p,Vector3.BACK,WHITE,LAMP)
	_box(0,5.619,4.97,2.78,.102,.081,LIGHT,LAMP)
	for s in [-1.,1.]:
		var x:float = s*2.122
		_rail(Vector3(x,upper,-5.42),Vector3(x,upper,5.08),15)
		_funnel(s*1.28,upper,-.88)
		_lifering(s,upper,-1.54,2.23)
		_lifering(s,DECK,2.71,2.702)
		_bench(s*1.02,upper,-4.58,1,accent)
		_bench(s*1.02,upper,-2.46,-1,BLUE)
		_post(s*1.05,upper,-3.55,.051,.638,INK)
		_post(s*1.05,upper+.64,-3.55,.468,.053,WHITE,20)
		_post(s*1.05,upper+.69,-3.55,.094,.214,accent)
		_post(s*1.33,upper+.69,-3.45,.063,.19,TEAK)
		_post(s*1.33,upper+.745,-3.45,.068,.107,WHITE)
		_post(s*1.33,upper+.879,-3.45,.074,.035,hull)
		_post(s*1.33,upper+.901,-3.45,.009,.083,LEMON,6)
		for j in [-1.,0.,1.]:
			_bar(Vector3(s*1.05,upper+.88,-3.55),Vector3(s*1.05+j*.147,upper+1.12-absf(j)*.08,-3.55),.076,Color("5ab37d"),5)
		for j in 3:
			_box(s*2.118,upper+.56,2.2+j*.49,.052,.36,.41,WHITE)
		_post(s*1.02,5.95,1.19,.168,.34,PEARL,12,FLAT,.11)
		_bar(Vector3(s*1.02,6.29,1.19),Vector3(s*1.02,6.29,1.89),.084,GOLD,12,FLAT,.164)
		# Sloping windshield at the front of the promenade.
		_bar(Vector3(s*2.12,upper,5.08),Vector3(0,upper,5.281),.054,PEARL)
		_bar(Vector3(s*2.12,upper+.75,5.08),Vector3(0,upper+.75,5.281),.042,PEARL)
		panes.facet(Vector3(s*2.12,upper,5.08),Vector3(0,upper,5.281),
			Vector3(0,upper+.75,5.281),Vector3(s*2.12,upper+.75,5.08),Vector3.BACK,WINDOW)

func _parasol(x: float,y: float,z: float,r: float) -> void:
	_post(x,y,z,.041,2.54,WHITE)
	_post(x,y+2.478,z,.078,.204,GOLD)
	for i in 14:
		var a := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/14)
		var b := Vector3.RIGHT.rotated(Vector3.UP,(i+1)*TAU/14)
		var center := Vector3(x,y+2.56,z)
		var edge_a := center+a*r-Vector3.UP*.48
		var edge_b := center+b*r-Vector3.UP*.48
		var col := accent if i%2==0 else WHITE
		for signum in [-1.,1.]:
			solid.facet(center,edge_a,edge_b,edge_b,Vector3.UP*signum,col)
		solid.facet(edge_a,edge_b,edge_a.lerp(edge_b,.5)-Vector3.UP*.22,
			edge_a.lerp(edge_b,.5)-Vector3.UP*.22,a,col)
		_bar(center,edge_a,.015,PEARL,5)

func _cafe() -> void:
	_house(DECK,-5.18,4.93,1.952,2.16,10,false)
	var upper := 3.76
	_stairs(upper)
	_rail(Vector3(-2.14,upper,-5.43),Vector3(1.13,upper,-5.43),6)
	_rail(Vector3(-2.12,upper,5.08),Vector3(2.12,upper,5.08),6)
	_mast(upper,-.25)
	_box(0,upper+.21,-.42,2.92,.44,.78,WHITE)
	_box(0,upper+.52,-.42,2.95,.221,.81,hull)
	# The pilot's glazed cabin on the bow, steps to twin rooftop parasols.
	_house(DECK,5.21,7.23,1.36,1.89,2,true)
	for s in [-1.,1.]:
		_rail(Vector3(s*2.12,upper,-5.43), Vector3(s*2.12,upper,5.08),14)
		_lifering(s,upper,-3.7,2.22)
		_lifering(s,DECK,3.04,2.70)
		_funnel(s*1.82,upper,-.4)
		_parasol(s*.43,upper,s*2.67,1.96)
		_post(s*.43,upper,s*2.67,.67,.91,TEAK)
		_post(s*.43,upper+.907,s*2.67,.728,.065,WHITE,24)
		for j in [-1.,1.]:
			_bench(s*.432,upper,s*2.67+j*1.34,-j,hull,1.88)
		for col in 9:
			var z := -.1+(col-4.)*1.156
			_bar(Vector3(s*2.16,3.18,z),Vector3(s*2.16,3.41,z),.149,
				LEMON if col%2 else CORAL,10,LAMP)
			_post(s*2.16,3.149,z,.079,.049,INK)

func _tug() -> void:
	_house(DECK,-.41,4.38,1.85,2.28,4,true)
	_mast(3.90,.41)
	_box(0,3.936,2.71,3.48,.146,2.19,accent)
	_halo(4.03,2.71,.88)
	# A-framed cargo crane with hoist, hook, container ribs and capstans.
	_post(0,DECK,-1.65,.5,1.17,INK,16)
	_post(0,2.51,-1.65,.59,.23,GOLD,16)
	for s in [-1.,1.]:
		_funnel(s*1.64,3.91,.23)
		_lifering(s,DECK,1.52,2.72)
		_box(s*1.83,1.873,.99,.192,.49,2.59,accent)
		_bar(Vector3(s*.34,2.74,-1.67),Vector3(s*.084,5.61,-4.37),.179,GOLD)
		_bar(Vector3(s*.084,5.61,-4.37),Vector3(0,5.86,-6.34),.123,accent)
		_bar(Vector3(s*.26,2.76,-1.82),Vector3(s*.025,4.47,-4.57),.077,INK)
		_bar(Vector3(s*.025,4.47,-4.57),Vector3(0,5.79,-6.22),.053,PEARL)
		for j in 2:
			var z := -3.55-j*1.72
			var x: float = s*1.051
			_box(x,2.035,z,1.87,1.34,1.59,BLUE if s>0 else CORAL)
			for k in range(-3,4):
				_box(x+k*.282,2.71,z,.057,.057,1.55,PEARL)
				_box(x+k*.282,2.04,z-.789,.056,1.29,.046,FOG)
			for k in [-1.,1.]:
				_box(x+k*.887,2.04,z,.084,1.389,1.633,INK)
		_post(s*1.53,DECK,-7.01,.238,.65,TEAK,12)
		_post(s*1.53,DECK+.574,-7.01,.307,.084,WHITE,12)
		for z in [-5.91,-4.25,-2.52,2.39,4.16]:
			var offset: float = 2.68 if absf(z)<3.9 else 2.596
			_loop(Vector3(s*offset,.795,z),Vector3.RIGHT,.323,.094,RUBBER,16)
			_bar(Vector3(s*offset,1.12,z),Vector3(s*2.34,1.75,z),.023,TEAK)
	_bar(Vector3(0,5.86,-6.34),Vector3(0,3.29,-6.34),.031,INK)
	_loop(Vector3(0,3.27,-6.34),Vector3.BACK,.147,.031,GOLD,14)

func _sailboat() -> void:
	_house(DECK,-2.79,2.22,1.725,1.46,4,true)
	_post(0,2.94,.72,.084,12.11,INK,10,CHROME,.062)
	_bar(Vector3(0,4.03,.72),Vector3(-.95,4.03,-6.11),.056,PEARL,10)
	for s in [-1.,1.]:
		for z in [1.52,-1.95]:
			_bar(Vector3(s*2.4,DECK,z),Vector3(0,14.,.72),.021,INK,5)
		_lifering(s,DECK,-3.48,2.663)
		_bench(s*.84,DECK,-4.23,-1,hull)
		_bench(s*.84,DECK,-6.26,1,hull)
	# Two billowing sails with curved battens. Both sides carry stitching.
	for j in [1.,-1.]:
		_bar(Vector3(0,14.98,.72),Vector3(0,1.54,j*7.79),.025,INK)
		var rim: Array[Vector3] = []
		for k in 22:
			var a := (k+.0)/22
			var b := (k+1.)/22
			var shade := accent if k in [1,2,15,16] else (LEMON if k in [4,5] else (WHITE if k%3 else PEARL))
			for i in 15:
				var start := _cloth(j,(i+.0)/15,a)
				var next := _cloth(j,(i+1.)/15,a)
				var next_top := _cloth(j,(i+1.)/15,b)
				var top := _cloth(j,(i+.0)/15,b)
				var normal := next.direction_to(start).cross(top.direction_to(start))
				for signum in [-1.,1.]:
					solid.facet(start,next,next_top,top,normal*signum,shade,SAIL)
				if k>0 and k%3==0:
					_bar(start,next,.011,FOG,5,SAIL,-1.,false)
				if i==14:
					rim.append(next)
		for i in range(rim.size()-1):
			_bar(rim[i],rim[i+1],.029,hull,7,FLAT,-1.,false)
		var clew := _cloth(j,1.,0.)
		_bar(clew,Vector3(j*1.43,DECK,6.85*j),.019,INK,6)
		for i in 15:
			_bar(_cloth(j,i/15.,.0),_cloth(j,(i+1)/15.,.0),.024,PEARL,7,SAIL,-1.,false)

func _cloth(side: float,u: float,t: float) -> Vector3:
	var y := lerpf(3.12 if side>0 else 4.14,14.88,t)
	var z := u*6.49*side*(1.-t)
	var belly := .77*sin(u*PI)*(1.-t)
	return Vector3(belly+u*(1.-t)*.82*side,y,z+.72+side*.063)
