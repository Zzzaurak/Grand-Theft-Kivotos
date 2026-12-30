extends RefCounted
## Millennium Skyloop rolling stock. All measurements are local metres, +Z forward.
## A whole car uses two surfaces including the text, fittings and passenger saloon.
const SkyRig = preload("res://src/world/Sky.gd")
const ENAMEL = preload("res://src/world/rail_enamel.gdshader")
const PANE = preload("res://src/world/rail_glass.gdshader")
const FACE = preload("res://assets/fonts/KivotosUI-Black.otf")
const NOSE := 1
const REAR := -1
const CREAM := Color("fffcf0")
const PEARL := Color("e0f2ff")
const FOIL := Color("b3c8dc")
const SHADE := Color("7087a8")
const INK := Color("172b4b")
const SEAL := Color("1c2940")
const RUBBER := Color("263550")
const BLUE := Color("155bba")
const AQUA := Color("00bbc8")
const COOL := Color("60ebfe")
const BEAM := Color("d8fffc")
const SUN := Color("ffe198")
const ORANGE := Color("ffa54c")
const TAIL := Color("ff4669")
const PLUM := Color("ed829c")
const OAK := Color("cb9574")
const SATIN := 0.
const METAL := 1.
const INSIDE := 2.
const LAMP := 3.
const FOCUS := 4.
const END := 2.913
const WALL := 1.143
const AXLE_Y := .113
const WHEEL := .211
const AXLE_Z := .316
static var bodies := {}
static var paint: ShaderMaterial
static var glass: ShaderMaterial
static var typefaces := {}

class Batch:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()

	func facet(a: Vector3,b: Vector3,c: Vector3,d: Vector3,outward: Vector3,
			tint: Color,finish: float) -> void:
		var start := vertices.size()
		var cross := (b-a).cross(c-a)
		var flip := cross.dot(outward)>0.
		var normal := cross.normalized()*(1. if flip else -1.)
		var triangle := c==d
		var points:=[a,b,c,d]
		for i in (3 if triangle else 4):
			vertices.append(points[i])
			colours.append(tint)
			normals.append(normal)
			uv.append(Vector2(finish,0.))
		indices.append(start)
		indices.append(start+2 if flip else start+1)
		indices.append(start+1 if flip else start+2)
		if not triangle:
			indices.append(start)
			indices.append(start+3 if flip else start+2)
			indices.append(start+2 if flip else start+3)

	func commit(mesh: ArrayMesh,material: Material) -> void:
		if vertices.is_empty(): return
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=vertices
		data[Mesh.ARRAY_NORMAL]=normals
		data[Mesh.ARRAY_COLOR]=colours
		data[Mesh.ARRAY_TEX_UV]=uv
		data[Mesh.ARRAY_INDEX]=indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		mesh.surface_set_material(mesh.get_surface_count()-1,material)

var solid := Batch.new()
var windows := Batch.new()

static func piece(id: int) -> ArrayMesh:
	# 0..3 are four individually numbered cars, followed by shared mechanisms.
	if bodies.has(id):
		return bodies[id]
	if not paint:
		paint=ShaderMaterial.new()
		paint.shader=ENAMEL
		SkyRig.bind_clouds(paint)
		paint.set_shader_parameter("pigment",preload("res://assets/world/pigment.png"))
		glass=ShaderMaterial.new()
		glass.shader=PANE
		SkyRig.bind_clouds(glass)
		glass.set_shader_parameter("field",preload("res://assets/sky/cumulus.png"))
	var kit = new()
	match id:
		4: kit._truck()
		5: kit._wheels()
		6: kit._bellows()
		_: kit._car(id)
	var mesh := ArrayMesh.new()
	kit.solid.commit(mesh,paint)
	kit.windows.commit(mesh,glass)
	bodies[id]=mesh
	return mesh

func _panel(p: Vector3,u: Vector3,v: Vector3,n: Vector3,tint: Color,mode := SATIN) -> void:
	solid.facet(p-u-v,p+u-v,p+u+v,p-u+v,n,tint,mode)

func _box(x: float,y: float,z: float,w: float,h: float,d: float,tint: Color,mode := SATIN) -> void:
	var p := Vector3(x,y,z)
	var u := Vector3.RIGHT*w*.5
	var v := Vector3.UP*h*.5
	var k := Vector3.BACK*d*.5
	_panel(p+u,k,v,u,tint,mode)
	_panel(p-u,k,v,-u,tint,mode)
	_panel(p+v,u,k,v,tint,mode)
	_panel(p-v,u,k,-v,tint,mode)
	_panel(p+k,u,v,k,tint,mode)
	_panel(p-k,u,v,-k,tint,mode)

func _bar(a: Vector3,b: Vector3,r: float,tint: Color,mode := METAL,n := 6,cap := true) -> void:
	var axis:=a.direction_to(b)
	var u:=axis.cross(Vector3.RIGHT if absf(axis.x)<.71 else Vector3.UP).normalized()
	var v:=axis.cross(u)
	var first:=u*r
	for k in n:
		var phase:=TAU*(k+1.)/n
		var last:=(u*cos(phase)+v*sin(phase))*r
		solid.facet(a+first,a+last,b+last,b+first,first+last,tint,mode)
		if cap:
			solid.facet(a,a+first,a+last,a+last,-axis,tint,mode)
			solid.facet(b,b+first,b+last,b+last,axis,tint,mode)
		first=last

func _stamp(p: Vector3,n: Vector3,w: float,h: float,tint: Color,mode := SATIN) -> void:
	var u:=Vector3.UP.cross(n).normalized()
	_panel(p,u*w*.5,n.cross(u)*h*.5,n,tint,mode)

func _stroke(p: Vector3,n: Vector3,x1: float,y1: float,x2: float,y2: float,
		width: float,tint: Color,mode := SATIN) -> void:
	var u:=Vector3.UP.cross(n).normalized()
	var v:=n.cross(u)
	var a:=p+u*x1+v*y1
	var b:=p+u*x2+v*y2
	_panel(a.lerp(b,.5),(b-a)*.5,n.cross(a.direction_to(b))*width*.5,n,tint,mode)

func _text(p: Vector3,n: Vector3,label: String,w: float,h: float,tint: Color,mode:=SATIN) -> void:
	# Outline geometry is baked once from the game's own font. No screen-space
	# billboards, alpha sorting, font substitution or per-frame text rebuilding.
	if not typefaces.has(label):
		var cutter:=TextMesh.new()
		cutter.font=FACE
		cutter.font_size=44
		cutter.pixel_size=.025
		cutter.depth=0.
		cutter.text=label
		var arrays:=cutter.get_mesh_arrays()
		var pts: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		var bounds:=cutter.get_aabb()
		var strip:=PackedVector2Array()
		for index in indices:
			var q:=pts[index]-bounds.get_center()
			strip.append(Vector2(q.x/bounds.size.x,q.y/bounds.size.y))
		typefaces[label]=strip
	var data: PackedVector2Array=typefaces[label]
	var u:=Vector3.UP.cross(n).normalized()*w
	var v:=n.cross(u).normalized()*h
	for i in range(0,data.size(),3):
		var a:=p+u*data[i].x+v*data[i].y
		var b:=p+u*data[i+1].x+v*data[i+1].y
		var c:=p+u*data[i+2].x+v*data[i+2].y
		if (a-b).cross(a-c).length_squared()>1.e-16:
			solid.facet(a,b,c,c,n,tint,mode)

func _crest(p: Vector3,n: Vector3,size: float,tint: Color,mode := SATIN) -> void:
	# Swept twin wings and the artificial star of the Millennium line.
	for s: float in [-1.,1.]:
		_stroke(p,n,.026*s*size,-.219*size,.266*s*size,.134*size,.109*size,tint,mode)
		_stroke(p,n,.222*s*size,.103*size,.565*s*size,.103*size,.112*size,tint,mode)
		_stroke(p,n,.259*s*size,-.061*size,.432*s*size,-.061*size,.064*size,tint,mode)
	_stroke(p,n,0.,.043*size,0.,.243*size,.052*size,tint,mode)
	_stroke(p,n,-.109*size,.148*size,.109*size,.148*size,.046*size,tint,mode)

func _window(p: Vector3,n: Vector3,w: float,h: float,bevel: float,cockpit:=false) -> void:
	# Eight-sided bevel return and inset smoked pane; the view through both
	# sides is open, so even the hanging straps exhibit real parallax.
	var u:=Vector3.UP.cross(n).normalized()
	var v:=n.cross(u)
	var outer:=PackedVector3Array()
	var inner:=PackedVector3Array()
	var lip:=PackedVector3Array()
	for corner: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		var corner_u:=u*corner.x
		var corner_v:=v*corner.y
		var start:=p+corner_u*w*.5+corner_v*h*.5
		var inset:=start-(corner_u+corner_v)*.041
		var reverse:=corner.x*corner.y>0
		for edge in [0,1]:
			var direction:=corner_v if reverse==(edge==0) else corner_u
			outer.append(start-direction*.001)
			inner.append(inset-direction*bevel)
			lip.append(inset-direction*bevel-n*.021)
	for i in 8:
		var j:=(i+1)%8
		solid.facet(outer[i],outer[j],inner[j],inner[i],n,SEAL,SATIN)
		solid.facet(inner[i],inner[j],lip[j],lip[i],p-inner[i],FOIL,METAL)
		windows.facet(p-n*.021,lip[i],lip[j],lip[j],n,PEARL,1. if cockpit else 0.)

func _side_span(s: float,a: float,b: float,driver:=false,wordmark:=false) -> void:
	var z:=(a+b)*.5
	var d:=b-a
	var n:=Vector3.RIGHT*s
	_box(s*1.119,.714,z,.076,.594,d,PEARL)
	_box(s*1.143,.481,z,.069,.124,d,BLUE)
	_box(s*1.147,.562,z,.067,.063,d,AQUA)
	_box(s*1.154,.623,z,.051,.043,d,COOL,METAL)
	_box(1.12*s,1.994,z,.085,.136,d,INK)
	for edge in [a+.049,b-.049]:
		_box(1.12*s,1.477,edge,.086,1.013,.112,INK)
	_window(Vector3(s*1.166,1.474,z),n,d-.139,1.009,.056,driver)
	if driver:
		_box(s*1.128,1.477,a+.033,.084,.979,.114,SEAL)
		_stamp(Vector3(s*1.163,.826,z),n,d*.721,.189,INK)
		for k in 5:
			_stamp(Vector3(s*1.172,.821,z+(k-2)*.086),n,.041,.123,FOIL,METAL)
		return
	_livery(Vector3(s*1.164,.799,z),n,d,wordmark)
	for j in range(3):
		_stamp(Vector3(s*1.194,.513,z+d*.411-j*.064),n,.044,.089,BEAM)

func _doors(s: float,z: float,id: int) -> void:
	var normal:=Vector3.RIGHT*s
	for k: float in [-1.,1.]:
		var q:=z+k*.308
		_box(s*1.124,.657,q,.088,.572,.601,CREAM)
		_box(s*1.141,1.942,q,.085,.171,.603,CREAM)
		_box(s*1.161,.494,q,.051,.118,.602,AQUA)
		for o: float in [-1.,1.]:
			_box(s*1.142,1.414,q+o*.275,.092,1.024,.052,CREAM)
		_window(Vector3(s*1.197,1.401,q),normal,.533,.962,.049)
		_stamp(Vector3(s*1.175,.824,q),normal,.381,.088,ORANGE)
		for i in 3:
			_stamp(Vector3(s*1.184,.821,q+.1*i-.1),normal,.059,.031,SEAL)
		_box(s*1.184,.779,q-k*.203,.041,.22,.039,INK)
		_box(s*1.189,.78,q-k*.204,.052,.164,.026,FOIL,METAL)
		_box(s*1.192,1.416,z+k*.619,.036,1.23,.028,BLUE)
		_box(s*1.183,1.879,z+k*.711,.077,.132,.118,SUN,LAMP)
	_box(s*1.181,1.181,z,.053,1.676,.029,SEAL)
	_box(s*1.174,.366,z,.112,.078,1.316,SHADE,METAL)
	_box(s*1.192,.405,z,.083,.029,1.284,SUN,LAMP)
	_box(s*1.149,2.049,z,.092,.217,1.297,INK)
	var right:=Vector3.UP.cross(normal)
	var position:=Vector3(s*1.201,2.048,z)
	_stamp(position-right*.467,normal,.266,.171,AQUA,LAMP)
	_text(position+normal*.007-right*.467,normal,"0"+str(id+1),.167,.12,INK)
	_text(position+right*.133,normal,"千年环线",.808,.139,SUN,LAMP)

func _roof(cab: int) -> void:
	# The curved shoulder rolls from the enamel cantrail into a ridged top.
	_box(0,2.274,0,1.94,.121,5.845,PEARL)
	for s: float in [-1.,1.]:
		_box(s*1.124,2.092,0,.085,.171,5.841,BLUE)
		_box(s*1.157,2.166,0,.056,.047,5.842,SUN,LAMP)
		_box(s*1.17,2.124,0,.013,.044,5.84,ORANGE)
		var profile:=[Vector2(1.163,2.179),Vector2(1.142,2.226),Vector2(1.071,2.283),
				Vector2(.987,2.324),Vector2(.902,2.338),Vector2(.012,2.343)]
		for k in range(profile.size()-1):
			var a: Vector2=profile[k]
			var b: Vector2=profile[k+1]
			var p:=Vector3(s*a.x,a.y,-END)
			var q:=Vector3(s*b.x,b.y,-END)
			var offset:=Vector3.BACK*(2*END)
			solid.facet(p,q,q+offset,p+offset,Vector3(s,1.,0.),PEARL if k!=1 else CREAM,SATIN)
			for j: float in [-1.,1.]:
				var close:=Vector3(0.,2.146,j*END)
				var end:=Vector3.BACK*(1.+j)*END
				solid.facet(p+end,q+end,close,close,Vector3.BACK*j,PEARL,SATIN)
		_box(s*.969,2.219,0,.181,.107,5.827,FOIL)
		_box(s*.85,2.358,0,.033,.041,5.759,FOIL,METAL)
		_box(s*.712,2.366,0,.084,.048,5.759,SHADE,METAL)
		for i in 7:
			_box(s*.717,2.389,(i-3)*.824,.123,.039,.093,FOIL,METAL)
		var z:=s*(1.233 if cab==0 else 1.369)
		_box(0,2.397,z,1.205,.109,1.521,SHADE)
		_box(0,2.454,z,1.174,.111,1.463,CREAM)
		if s<0:
			_fan(z)
		else:
			_box(0,2.511,z,.943,.018,1.153,INK)
			for i in 8:
				_box(0,2.523,z+(i-3.5)*.14,.924,.033,.093,FOIL,METAL)
		for k: float in [-1.,1.]:
			_box(k*.519,2.507,z,.037,.028,1.364,BLUE)
	_box(0,2.428,0,.534,.18,.569,PEARL)
	_box(0,2.522,0,.345,.048,.339,FOIL,METAL)
	_box(0,2.557,0,.229,.019,.221,INK)

func _saloon(cab: int,door: float) -> void:
	_box(0,.403,0,2.147,.071,5.796,FOIL,INSIDE)
	_box(0,2.156,0,2.212,.088,5.819,PEARL,INSIDE)
	_box(0,2.096,0,.734,.045,5.62,FOIL,INSIDE)
	_box(0,.442,door,2.113,.017,1.292,SHADE,INSIDE)
	for j in range(-2,3):
		_box(0,2.071,j*1.07,.654,.024,.896,PEARL,INSIDE)
		for k in 5:
			_box(0,2.053,j*1.07+.066*k-.132,.469,.019,.041,SHADE,INSIDE)
	for s: float in [-1.,1.]:
		_box(.677*s,2.098,0,.069,.039,5.641,SUN,LAMP)
		_box(.528*s,.448,0,.044,.016,5.536,AQUA,INSIDE)
		_box(.49*s,.451,0,.011,.014,5.543,CREAM,INSIDE)
		_box(.973*s,.455,door,.131,.013,1.118,ORANGE,INSIDE)
		for j in range(-4,5):
			_box(.972*s,.466,door+j*.112,.078,.011,.039,SEAL)
		_box(1.087*s,1.011,door,.056,.937,.021,SEAL)
		_box(1.075*s,.816,door,.037,.061,1.13,AQUA,INSIDE)
		_box(1.077*s,1.991,door,.056,.178,1.157,INK,INSIDE)
		_box(1.048*s,1.981,door,.029,.026,1.016,AQUA,LAMP)
		for j in range(-3,4):
			_box(1.029*s,1.984,door+j*.152,.026,.07,.07,ORANGE if j==0 else PEARL,INSIDE)
		_bar(Vector3(.507*s,1.989,-2.683),Vector3(.507*s,1.989,2.683),.018,FOIL)
		for side: float in [-1.,1.]:
			var a:=door+side*.791
			var b:=side*(1.714 if side==cab else 2.727)
			var d:=absf(a-b)
			var center:=(a+b)*.5
			var count:=maxi(2,roundi(d/.431))
			_box(.894*s,.548,center,.298,.226,d-.057,INK,INSIDE)
			_box(1.049*s,.952,center,.083,.451,d-.023,SHADE,INSIDE)
			_box(1.047*s,1.169,center,.098,.031,d-.027,FOIL,METAL)
			_box(1.102*s,1.091,center,.063,.021,d-.027,AQUA)
			_box(.837*s,.631,center,.383,.056,d-.063,FOIL,METAL)
			for k in count:
				var z:=lerpf(a,b,(k+.5)/count)
				var tint:=PLUM if k==0 else (BLUE if k%2 else AQUA)
				_box(.822*s,.711,z,.399,.119,d/count-.014,tint,INSIDE)
				_box(.984*s,.939,z,.087,.371,d/count-.018,tint,INSIDE)
				_box(.969*s,1.111,z,.081,.101,d/count-.041,CREAM,INSIDE)
				_box(.939*s,1.143,z,.034,.012,d/count-.057,tint,INSIDE)
				_box(.645*s,.708,z,.064,.065,d/count-.027,tint,INSIDE)
				if k%2==0:
					# Hanging triangular hand grips under the overhead rail.
					_box(.508*s,1.877,z,.026,.224,.031,OAK,INSIDE)
					for t: float in [-1.,1.]:
						_bar(Vector3(.51*s,1.772,z),Vector3(.51*s,1.652,z+.076*t),.018,CREAM,INSIDE,5,false)
					_box(.51*s,1.657,z,.035,.037,.177,CREAM,INSIDE)
			_bar(Vector3(.6*s,.445,a),Vector3(.6*s,2.077,a),.023,FOIL)
			_bar(Vector3(.51*s,1.981,a),Vector3(.61*s,1.981,a),.019,FOIL)
			_bar(Vector3(.508*s,1.987,b),Vector3(.508*s,2.137,b),.018,FOIL)
			_box(.7*s,1.014,a,.42,.041,.032,FOIL,METAL)
	if not cab:
		return
	# Unattended operation: a sealed console, lit instruments, and an emergency phone.
	_box(0,.986,1.817*cab,2.14,1.102,.091,PEARL,INSIDE)
	_box(0,1.839,1.817*cab,2.14,.521,.091,INK,INSIDE)
	_box(0,1.532,1.817*cab,2.095,.137,.101,BLUE,INSIDE)
	_box(0,.739,2.613*cab,1.898,.578,.516,INK,INSIDE)
	_box(0,1.046,2.573*cab,1.996,.059,.729,SHADE,INSIDE)
	for side: float in [-1.,1.]:
		_box(.324*side,1.119,2.633*cab,.433,.159,.09,INK,INSIDE)
		_box(.324*side,1.121,2.581*cab,.381,.102,.019,COOL,LAMP)
	_box(.804,1.208,1.748*cab,.123,.258,.097,TAIL,INSIDE)
	_box(0,1.286,1.741*cab,.792,.343,.069,INK,INSIDE)
	var normal:=Vector3.FORWARD*cab
	var badge:=Vector3(0,1.301,1.694*cab)
	_crest(badge,normal,.412,COOL,LAMP)
	for i in range(-3,4):
		_box(i*.103,1.229,1.859*cab,.066,.072,.031,AQUA if i%3 else SUN,LAMP)
	_auto_pilot(cab)

func _cab(s: float) -> void:
	# Each station narrows from the side walls to the raked windscreen.
	var profile:=[Vector3(.891,.319,3.031),Vector3(.957,.438,3.109),
			Vector3(.991,.647,3.135),Vector3(.996,.766,3.137),
			Vector3(.993,.871,3.113),Vector3(.959,.936,3.089)]
	var paints:=[INK,PEARL,BLUE,AQUA,INK]
	var n:=Vector3.BACK*s
	for j in range(profile.size()-1):
		var a:Vector3=profile[j]
		var b:Vector3=profile[j+1]
		for signum: float in [-1.,1.]:
			var k:=Vector3(signum,1.,s)
			var e:=a*k
			var t:=b*k
			var u:=Vector3(1.14*signum,a.y,END*s)
			var v:=Vector3(1.14*signum,b.y,END*s)
			solid.facet(e,u,v,t,Vector3(signum,0.,s),paints[j],SATIN)
		solid.facet(Vector3(-a.x,a.y,s*a.z),Vector3(a.x,a.y,s*a.z),
			Vector3(b.x,b.y,s*b.z),Vector3(-b.x,b.y,s*b.z),n,paints[j],SATIN)
	_box(0,.319,s*2.944,1.82,.061,.251,INK)
	_box(0,.534,s*3.136,1.899,.203,.079,INK)
	for i: float in [-1.,1.]:
		_box(.748*i,.549,s*3.177,.347,.127,.038,SEAL)
		_box(.744*i,.552,s*3.201,.226,.067,.029,BEAM if s>0 else TAIL,FOCUS)
		_box(.911*i,.564,s*3.189,.053,.101,.026,ORANGE,LAMP)
		_box(.723*i,.745,s*3.139,.432,.032,.027,BEAM if s>0 else TAIL,LAMP)
		for j in range(3):
			_box(.403*i,.498+j*.049,s*3.18,.283,.022,.022,SHADE,METAL)
	_crest(Vector3(0,.756,s*3.151),n,.271,CREAM,LAMP)
	var p:=Vector3(0,1.434,s*3.019)
	var normal:=Vector3(0,.143,s).normalized()
	_window(p,normal,1.924,1.039,.092,true)
	for i: float in [-1.,1.]:
		solid.facet(Vector3(i*.951,.92,s*3.099),Vector3(i*1.156,.92,s*2.872),
			Vector3(i*1.156,2.133,s*2.876),Vector3(i*.948,1.959,s*2.948),Vector3(i,0,s),INK,SATIN)
		var pivot:=Vector3(i*.414,.934,s*3.117)
		_bar(pivot-n*.064,pivot+n*.013,.037,SHADE,METAL,8)
		_bar(pivot,Vector3(i*.298,1.253,s*3.069),.013,SEAL,SATIN)
		_bar(Vector3(i*.517,1.112,s*3.089),Vector3(i*.079,1.394,s*3.049),.015,SEAL,SATIN)
		_box(i*.298,1.253,s*3.067,.047,.044,.048,SHADE,METAL)
		solid.facet(Vector3(i*.951,1.932,s*2.929),Vector3(i*1.153,2.116,s*2.87),
			Vector3(i*1.127,2.168,s*2.916),Vector3(i*.951,2.124,s*2.971),Vector3(i,0.,s),INK,SATIN)
		_box(i*1.031,2.085,s*2.931,.074,.103,.062,COOL,LAMP)
	_box(0,2.029,s*2.942,2.058,.213,.114,INK)
	_box(0,2.165,s*2.924,1.942,.098,.108,BLUE)
	_box(0,2.21,s*2.927,1.838,.034,.102,AQUA)
	var route:=Vector3(0,2.034,s*3.01)
	var axis:=Vector3.UP.cross(n)
	_stamp(route-axis*.669,n,.28,.159,AQUA,LAMP)
	_text(route-axis*.669+n*.009,n,"M1",.213,.112,INK)
	_text(route+axis*.135,n,"千年环线",1.072,.147,SUN,LAMP)
	_box(0,.328,s*3.036,.436,.156,.207,SHADE,METAL)
	_box(0,.308,s*3.134,.275,.076,.037,SEAL)

func _gangway(s: float) -> void:
	_box(0,1.266,s*2.879,2.311,1.827,.094,PEARL)
	_box(0,1.25,s*2.942,1.604,1.739,.073,SEAL)
	_box(0,1.261,s*2.791,1.087,1.624,.095,INK,INSIDE)
	_box(0,1.314,s*2.735,.863,1.437,.039,FOIL,INSIDE)
	_box(0,1.472,s*2.706,.661,.68,.027,BLUE,INSIDE)
	_line_map(s)
	for k: float in [-1.,1.]:
		_box(k*.932,1.314,s*2.94,.115,1.216,.034,SHADE,METAL)
		_box(k*.944,1.917,s*2.956,.081,.069,.047,ORANGE,LAMP)

func _livery(p: Vector3,n: Vector3,d: float,wordmark: bool) -> void:
	var u:=Vector3.UP.cross(n)
	if wordmark:
		_crest(p-u*.489,n,.248,BLUE)
		_text(p+u*.136,n,"SKYLOOP",.811,.116,BLUE)
		return
	# Compass roundel and two interleaved ribbons on the opposite panel.
	var origin:=p-u*(.311*d)
	var back:=origin-n*.001
	_bar(back,back+n*.004,.146,BLUE,SATIN,18)
	_crest(back+n*.006,n,.186,CREAM)
	for k in 4:
		var a:=.152+float(k)*.096
		_stroke(origin,n,a,-.089,a+.097,.089,.034,AQUA if k<2 else FOIL)
	var tail:=p+u*.119*d
	_stamp(tail,n,.431*d,.042,BLUE)
	_stamp(tail+Vector3.UP*.063-u*.061,n,.317*d,.021,AQUA)
	_stamp(tail-Vector3.UP*.063+u*.067,n,.264*d,.021,SHADE)

func _fan(z: float) -> void:
	_bar(Vector3(0,2.509,z),Vector3(0,2.517,z),.49,SHADE,METAL,22)
	_bar(Vector3(0,2.517,z),Vector3(0,2.524,z),.439,SEAL,METAL,22)
	var center:=Vector3(0,2.53,z)
	for j in 8:
		var theta:=TAU*j/8.
		var radial:=Vector3(cos(theta),0,sin(theta))
		var across:=Vector3(-radial.z,0,radial.x)
		var a:=center+radial*.058
		var b:=center+radial*.358+across*.154
		solid.facet(a-across*.044,b-across*.114,b+across*.039,a+across*.044,
				Vector3.UP,FOIL,METAL)
	_bar(Vector3(0,2.524,z),Vector3(0,2.543,z),.119,AQUA,METAL,12)
	for j in [-1.,0.,1.]:
		_box(j*.261,2.551,z,.019,.011,1.087,FOIL,METAL)
		_box(0,2.551,z+.291*j,.912,.011,.019,FOIL,METAL)

func _line_map(s: float) -> void:
	# A printed concourse map on the inward face of the gangway door.
	var normal:=Vector3.FORWARD*s
	var p:=Vector3(0,1.469,s*2.684)
	_stamp(p,normal,.614,.632,PEARL,INSIDE)
	_stamp(p+normal*.007+Vector3.UP*.222,normal,.601,.155,BLUE,INSIDE)
	_crest(p+normal*.011+Vector3.UP*.233,normal,.204,CREAM,INSIDE)
	var a:=p+normal*.011-Vector3.UP*.069
	for k in range(12):
		var phi:=TAU*k/12.
		var psi:=TAU*(k+1)/12.
		_stroke(a,normal,.208*cos(phi),.117*sin(phi),.208*cos(psi),.117*sin(psi),.031,AQUA,INSIDE)
		if k%2==0:
			var stop:=a+Vector3.UP.cross(normal)*.208*cos(phi)+Vector3.UP*.117*sin(phi)
			_stamp(stop+.004*normal,normal,.051,.051,ORANGE if k==2 else INK,INSIDE)
	_stamp(a+normal*.004,normal,.167,.012,SHADE)
	_stamp(a+normal*.004+Vector3.UP*.036,normal,.209,.013,SHADE)
	_stamp(Vector3(0,.802,2.706*s),normal,.718,.143,SHADE,METAL)
	_box(.404,1.216,2.691*s,.041,.305,.061,INK,METAL)
	_box(.409,1.218,2.664*s,.025,.248,.039,FOIL,METAL)
	for i in [-1.,1.]:
		_box(.846*i,1.481,2.809*s,.334,.632,.08,INK)
		_box(.846*i,1.507,2.76*s,.276,.518,.04,FOIL,METAL)
		_box(.846*i,1.675,2.733*s,.248,.131,.036,BLUE)
		_box(.846*i,1.46,2.717*s,.166,.178,.069,TAIL)
		_box(.846*i,1.46,2.676*s,.113,.029,.035,CREAM)
		_box(.846*i,1.46,2.67*s,.031,.114,.035,CREAM)

func _auto_pilot(s: float) -> void:
	# Compact railway inspection instrument: windscreen camera pair, horizontal
	# charging cradle and a round antenna. The housing is bolted to the console.
	var x:=-.481*s
	var z:=s*2.633
	_box(x,1.206,z,.281,.082,.231,SEAL,INSIDE)
	_bar(Vector3(x,1.201,z),Vector3(x,1.391,z),.097,FOIL,METAL,10)
	_bar(Vector3(x,1.269,z),Vector3(x,1.309,z),.116,AQUA,LAMP,10)
	_box(x,1.466,z,.453,.269,.25,CREAM,INSIDE)
	_box(x,1.467,z+s*.047,.348,.291,.18,PEARL,INSIDE)
	_box(x,1.452,z+s*.155,.383,.205,.092,INK,METAL)
	_box(x,1.453,z+s*.17,.326,.242,.087,INK,METAL)
	_box(x,1.449,z+s*.226,.057,.013,.012,COOL,LAMP)
	for k in [-1.,1.]:
		_box(x+k*.102,1.47,z+s*.22,.034,.063,.022,COOL,FOCUS)
		_box(x+k*.103,1.412,z+s*.22,.043,.011,.022,PLUM,LAMP)
		_bar(Vector3(x+k*.198,1.45,z),Vector3(x+k*.25,1.45,z),.072,BLUE,METAL,12)
		_bar(Vector3(x+k*.243,1.45,z),Vector3(x+k*.262,1.45,z),.044,AQUA,LAMP,10)
	_box(x,1.601,z,.241,.043,.19,BLUE)
	_bar(Vector3(x,1.621,z),Vector3(x,1.71,z),.016,FOIL)
	_bar(Vector3(x,1.7,z),Vector3(x,1.742,z),.039,ORANGE,LAMP,8)

func _car(id: int) -> void:
	var cab := NOSE if id==0 else (REAR if id==3 else 0)
	var door := -.371*cab
	_box(0,.334,0,2.219,.146,5.811,INK)
	_box(0,.247,0,1.508,.236,2.462,SHADE,METAL)
	for s: float in [-1.,1.]:
		_box(.986*s,.391,0,.331,.089,5.778,BLUE)
		_box(.832*s,.211,0,.17,.234,2.378,INK,METAL)
		for j in 10:
			_box(.921*s,.219,(j-4.5)*.199,.042,.122,.102,FOIL,METAL)
		_doors(s,door,id)
		for k: float in [-1.,1.]:
			var a:=door+k*.641
			var b:=k*(1.812 if k==cab else END)
			_side_span(s,minf(a,b),maxf(a,b),false,k==cab or (cab==0 and k>0))
			if k==cab:
				_side_span(s,minf(k*END,b),maxf(k*END,b),true)
		if s==cab:
			_cab(s)
		else:
			_gangway(s)
	_roof(cab)
	_saloon(cab,door)

func _truck() -> void:
	# The two suspension cradles pivot independently on entering a return.
	_box(0,.219,0,1.33,.102,1.011,SHADE,METAL)
	for i: float in [-1.,1.]:
		_box(.891*i,.169,0,.091,.104,1.039,INK,METAL)
		_box(.936*i,.188,0,.073,.062,.851,FOIL,METAL)
		for k: float in [-1.,1.]:
			_bar(Vector3(.857*i,.097,k*.12),Vector3(.857*i,.26,k*.12),.069,SEAL,METAL,8)
			for j in 3:
				_bar(Vector3(.857*i,.112+j*.046,k*.12),Vector3(.857*i,.133+j*.046,k*.12),.081,FOIL,METAL,8)
		_box(.884*i,.114,0,.148,.127,.241,SHADE,METAL)
		_box(.971*i,.126,0,.057,.063,.183,ORANGE,METAL)

func _wheels() -> void:
	_bar(Vector3(-.811,0,0),Vector3(.811,0,0),.039,SEAL,METAL,8)
	for s: float in [-1.,1.]:
		var outer:=Vector3.RIGHT*s
		_bar(outer*.644,outer*.788,WHEEL,RUBBER,METAL,16)
		_bar(outer*.791,outer*.824,.152,FOIL,METAL,16)
		_bar(outer*.824,outer*.88,.079,SHADE,METAL,12)
		_bar(outer*.874,outer*.932,.044,FOIL,METAL,8)
		for i in 5:
			var center:=Vector3(.831*s,.111*cos(i*TAU/5),.111*sin(i*TAU/5))
			_bar(center-outer*.008,center+outer*.012,.021,INK,METAL,5)

func _bellows() -> void:
	_box(0,1.209,0,1.443,1.651,.747,RUBBER)
	_box(0,.336,0,.576,.203,.805,SEAL,METAL)
	for i in range(5):
		_box(0,1.223,(i-2)*.112,1.523,1.711,.058,SHADE if i%2==0 else INK)
