extends "res://src/world/HarborCraft.gd"
## The long southern crossing is served by a shallow-draft observatory.
## Each float has its own immersed hull, jet nozzle and bow wave. The space
## between them is open up to the bridge deck.
const TYPE := 4
const TRACK := 2.69
const BEAM := 1.14
const LENGTH := 10.94
const FLOOR_Y := 1.76
const SILL := 2.47
const LAGOON := Color("07678a")
const ICE := Color("85ebeb")
const SOLAR := Color("22628c")
const SUN := Color("ff743f")
const OCHRE := Color("bf7521")
const VELVET := Color("17365b")
const PANEL := 8.
const DOME := 9.
# Distance along a float, half beam, and the rise of the weather deck.
const KEEL := [
	Vector3(-10.87,.67,.08),Vector3(-10.75,.84,.043),Vector3(-10.29,.97,.015),
	Vector3(-9.58,1.073,.0),Vector3(-7.3,1.13,.0),Vector3(-1.86,1.14,.0),
	Vector3(2.87,1.14,.0),Vector3(5.83,1.094,.0),Vector3(7.27,.988,.035),
	Vector3(8.25,.869,.108),Vector3(9.19,.731,.217),Vector3(9.92,.562,.379),
	Vector3(10.59,.376,.512),Vector3(11.05,.174,.624),Vector3(11.36,.036,.68)]
# The transverse hoops fan outward from the glass nose towards the salon.
# Each row specifies the station Z, width from the centre and crown height.
const STATIONS := [
	Vector3(-7.61,2.5,4.26),Vector3(-7.44,2.89,4.47),Vector3(-7.07,3.15,4.65),
	Vector3(-6.49,3.35,4.85),Vector3(-5.33,3.48,5.),Vector3(-3.86,3.51,5.11),
	Vector3(-2.43,3.52,5.15),Vector3(-.96,3.52,5.15),Vector3(.52,3.52,5.09),
	Vector3(2.07,3.51,5.02),Vector3(3.62,3.47,4.86),Vector3(4.98,3.39,4.63),
	Vector3(6.06,3.18,4.28),Vector3(6.94,2.83,3.89),Vector3(7.54,2.21,3.51),
	Vector3(7.91,1.33,3.22),Vector3(8.04,.72,3.06)]
const ARCH := [
	Vector2(1.,.0),Vector2(.994,.21),Vector2(.96,.422),Vector2(.89,.606),
	Vector2(.774,.767),Vector2(.641,.865),Vector2(.506,.936),Vector2(.362,.978),
	Vector2(.193,.995),Vector2(.0,1.)]
static var design := {}

static func model() -> Dictionary:
	if not design:
		var yard = new()
		design = yard._construct()
	return design

static func fit(parent: Node3D, title: String, paint: ShaderMaterial, glass: ShaderMaterial) -> void:
	var parts := model()
	for part in ["Body","Glass"]:
		var obj := MeshInstance3D.new()
		obj.name = part
		obj.mesh = parts[part]
		obj.material_override = paint if part=="Body" else glass
		if part=="Glass":
			obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(obj)
	for s in [-1.,1.]:
		_letter(parent,title,Vector3(s*3.591,2.105,-.67),s*PI*.5,.0056,WHITE)
	_letter(parent,"08   SOUTH BAY",Vector3(0,2.144,9.632),.0,.00344,LEMON)
	_letter(parent,"08",Vector3(0,3.847,-7.832),PI,.0044,LEMON)

static func _letter(parent: Node3D, title: String, p: Vector3, yaw: float, size: float, tint: Color) -> void:
	var signboard := Label3D.new()
	signboard.position = p
	signboard.rotation.y = yaw
	signboard.text = title
	signboard.font = FONT
	signboard.font_size = 64
	signboard.pixel_size = size
	signboard.modulate = tint
	signboard.outline_size = 0
	signboard.double_sided = false
	signboard.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	signboard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	signboard.visibility_range_end = 112.
	signboard.visibility_range_end_margin = 26.
	signboard.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	parent.add_child(signboard)

static func blocked(p: Vector3) -> bool:
	var x := absf(p.x)
	if p.y<1.46 and absf(x-TRACK)<1.46 and absf(p.z)<11.58:
		return true
	if p.y>.94 and p.y<2.86 and x<4.2 and p.z>-10.94 and p.z<10.2:
		return true
	if x<3.8 and p.y<5.42 and p.y>1.0 and p.z>-7.92 and p.z<8.31:
		return true
	if p.y<7.82 and x<2.18 and p.y>5. and absf(p.z+1.76)<2.42:
		return true
	return x<2.68 and p.y>2.3 and p.y<4.71 and absf(p.z+9.37)<.36

func _construct() -> Dictionary:
	hull = LAGOON
	accent = SUN
	for side in [-1.,1.]:
		_float_body(side)
		_bow_spray(side)
	_bridge_deck()
	_vault()
	_salon()
	_terrace()
	_antenna()
	return {"Body":solid.mesh(),"Glass":panes.mesh()}

func _shell_point(row: Vector3, side: float, face: float, line: Array) -> Vector3:
	var rise := smoothstep(-1.1,1.4,line[0])
	return Vector3(side*TRACK+face*row.y*line[1],line[0]+row.z*rise,row.x-row.z*(1.-rise)*1.31)

func _float_body(side: float) -> void:
	var lines := [
		[-1.23,.24,INK],[-.84,.74,INK],[-.21,.94,VELVET],[.11,1.,RUBBER],
		[.23,1.03,AQUA],[.327,1.05,SUN],[.49,1.06,LEMON],[.59,1.045,LAGOON],
		[.814,1.056,VELVET],[.881,1.07,ICE],[1.22,1.09,WHITE],
		[1.279,1.078,FOG],[1.34,1.04,LAGOON],[1.43,1.,PEARL]]
	var previous: Vector3 = KEEL[0]
	for row: Vector3 in KEEL:
		for i in range(1,lines.size()):
			var low: Array = lines[i-1]
			var high: Array = lines[i]
			var mode := LAMP if i==9 else FLAT
			if row==KEEL.front() or row==KEEL.back():
				solid.facet(_shell_point(row,side,-1.,low),_shell_point(row,side,1.,low),
					_shell_point(row,side,1.,high),_shell_point(row,side,-1.,high),
					Vector3.BACK*signf(row.x),high[2],mode)
			if row==previous:
				continue
			for face in [-1.,1.]:
				solid.facet(_shell_point(previous,side,face,low),_shell_point(row,side,face,low),
					_shell_point(row,side,face,high),_shell_point(previous,side,face,high),
					Vector3.RIGHT*face,high[2],mode)
		if row!=previous:
			for cap in [lines.front(),lines.back()]:
				solid.facet(_shell_point(previous,side,-1.,cap),_shell_point(row,side,-1.,cap),
					_shell_point(row,side,1.,cap),_shell_point(previous,side,1.,cap),
					Vector3.UP*signf(cap[0]),TEAK if cap[0]>0 else INK,WOOD if cap[0]>0 else FLAT)
		previous = row
	# Flush intake grilles and twin concentric hydrojet rings.
	for k in range(-5,6):
		var p := Vector3(side*(TRACK+1.202),.706,k*.957)
		_bar(p-Vector3.BACK*.286,p+Vector3.BACK*.286,.028,ICE,6,LAMP)
	for j in 5:
		_box(side*3.892,1.042,-3.75-j*.26,.058,.16,.144,LAGOON)
	var jet := Vector3(side*TRACK,.298,-10.9)
	_bar(jet+Vector3.BACK*.1,jet-Vector3.BACK*.34,.452,VELVET,24,CHROME,.378)
	_loop(jet-Vector3.BACK*.34,Vector3.BACK,.36,.043,PEARL,24)
	_loop(jet-Vector3.BACK*.362,Vector3.BACK,.24,.026,ICE,24,false,LAMP)
	_bar(jet,jet-Vector3.BACK*.399,.137,FOG,14,CHROME,.053)
	for i in 6:
		var blade := Vector3.UP.rotated(Vector3.BACK,TAU*i/6.)
		_bar(jet-Vector3.BACK*.349+blade*.09,jet-Vector3.BACK*.36+blade*.23,.024,PEARL)
	_post(side*TRACK,1.852,10.579,.099,.189,INK)
	_post(side*TRACK,2.04,10.579,.104,.141,CORAL if side>0 else AQUA,12,LAMP)

func _bow_spray(side: float) -> void:
	for i in 36:
		var u := fmod(.27+.618034*i,1.)
		var z := 9.6-u*4.55
		var x: float = side*(TRACK+1.26-.58*pow(1.-u,1.74))
		var center := Vector3(x,0.,z)
		var r := .014+.052*absf(cos(i*31.93))
		var top := Vector3.UP*r*.83
		var phase: float = (i*2.413+7.89)*side
		for j in 4:
			var a := Vector3.RIGHT.rotated(Vector3.UP,j*PI*.5)*r
			var b := a.rotated(Vector3.UP,PI*.5)
			solid.facet(center+a,center+b,center+top,center+top,Vector3.UP,WHITE,SPRAY,phase,phase)
			solid.facet(center+a,center+b,center-top,center-top,Vector3.DOWN,PEARL,SPRAY,phase,phase)

# A rounded rectangle keeps a usable open terrace at each end while the
# sides of the promenade run close to the vertical faces of the pontoons.
func _rim(angle: float, y: float, w: float, d: float) -> Vector3:
	var a := cos(angle)
	var b := sin(angle)
	var x := .0 if absf(a)<.000001 else signf(a)*pow(absf(a),.46)
	var z := .0 if absf(b)<.000001 else signf(b)*pow(absf(b),.62)
	return Vector3(x*w,y,z*d-.48)

func _bridge_deck() -> void:
	var rings := [
		[1.115,3.53,9.71,VELVET],[1.27,3.87,9.82,LAGOON],
		[1.405,3.96,9.98,PEARL],[1.478,4.016,10.05,VELVET],
		[1.528,4.03,10.056,AQUA],[1.614,4.,10.05,SUN],
		[1.685,3.978,10.04,WHITE],[FLOOR_Y,3.91,9.981,PEARL]]
	var count := 72
	for j in rings.size():
		var row: Array = rings[j]
		var y: float = row[0]
		var previous: Array = rings[maxi(0,j-1)]
		for i in count:
			var u := TAU*i/count
			var v := TAU*(i+1)/count
			var p := _rim(u,y,row[1],row[2])
			var q := _rim(v,y,row[1],row[2])
			if j>0:
				var a := _rim(u,previous[0],previous[1],previous[2])
				var b := _rim(v,previous[0],previous[1],previous[2])
				solid.facet(a,b,q,p,Vector3(cos(u),0,sin(u)),row[3],LAMP if j==4 else FLAT)
			if j==0 or j==rings.size()-1:
				var middle := Vector3(0,y,-.48)
				solid.facet(middle,p,q,q,Vector3.DOWN if j==0 else Vector3.UP,INK if j==0 else TEAK,
					FLAT if j==0 else WOOD)
			if j==rings.size()-1 and absf(sin((u+v)*.5))>.53:
				for height in [0.,.385,.791]:
					var up: Vector3 = Vector3.UP*height
					if height==0.:
						_bar(p,p+Vector3.UP*.83,.029,PEARL,7)
					else:
						_bar(p+up,q+up,.038 if height>.4 else .021,TEAK if height>.4 else WHITE,8,FLAT,-1.,false)
				if absf(sin(v+PI/count))<=.53:
					_bar(q,q+Vector3.UP*.83,.029,PEARL,7)
				panes.facet(p,q,q+Vector3.UP*.37,p+Vector3.UP*.37,Vector3(cos(u),0,sin(u)),WINDOW)

func _arch_point(row: Vector3, side: float, line: int) -> Vector3:
	var curve: Vector2 = ARCH[line]
	return Vector3(curve.x*row.y*side,lerpf(SILL,row.z,curve.y),row.x)

func _arch_normal(i: int, s: float, j: int) -> Vector3:
	# Interpolate the polished glass across the station joints. The enamel
	# framing retains its own separate highlights.
	var prev := _arch_point(STATIONS[maxi(0,i-1)],s,j)
	var after := _arch_point(STATIONS[mini(STATIONS.size()-1,i+1)],s,j)
	var low := _arch_point(STATIONS[i],s,maxi(0,j-1))
	var high := _arch_point(STATIONS[i],s,mini(j+1,ARCH.size()-1))
	return (high-low).cross(after-prev).normalized()*s

func _vault() -> void:
	for s in [-1.,1.]:
		for i in STATIONS.size():
			var row: Vector3 = STATIONS[i]
			var next: Vector3 = STATIONS[mini(i+1,STATIONS.size()-1)]
			var cap := i in [0,STATIONS.size()-1]
			var end := Vector3.BACK*signf(row.x)
			for j in range(ARCH.size()-1):
				var a := _arch_point(row,s,j)
				var b := _arch_point(row,s,j+1)
				if cap:
					panes.facet(Vector3(0,SILL,row.x),a,b,b,end,WINDOW,DOME)
				if row!=next:
					var c := _arch_point(next,s,j+1)
					var d := _arch_point(next,s,j)
					var out := Vector3(s*ARCH[j].x,ARCH[j].y,0.)
					if j>=7:
						var solar_cell := j==8 and i>2 and i<12
						solid.facet(a,b,c,d,out,SOLAR if solar_cell else WHITE,PANEL if solar_cell else FLAT)
						solid.facet(a,b,c,d,-out,FOG)
					else:
						panes.facet(a,b,c,d,out,WINDOW,DOME)
						panes.normals[-4] = _arch_normal(i,s,j)
						panes.normals[-3] = _arch_normal(i,s,j+1)
						panes.normals[-2] = _arch_normal(i+1,s,j+1)
						panes.normals[-1] = _arch_normal(i+1,s,j)
					if j in [0,2,7]:
						_bar(a,d,.064 if j!=2 else .026,LIGHT if j==7 else LAGOON,7,LAMP if j==7 else FLAT,-1.,false)
				_bar(a,b,.065 if cap or i%3==0 else .042,WHITE if cap or i%3==0 else LAGOON,7,FLAT,-1.,false)
			if row!=next:
				_skirt(row,next,s)
		# Name panels and a small sunrise disc set under the passenger glass.
		_box(s*3.495,2.11,-.67,.17,.524,4.02,VELVET)
		for z in [-2.653,1.312]:
			_box(s*3.575,2.11,z,.027,.47,.039,GOLD)
		var coin := Vector3(s*3.523,2.108,1.77)
		_bar(coin-Vector3.RIGHT*s*.06,coin+Vector3.RIGHT*s*.079,.23,WHITE,22)
		_bar(coin+Vector3.RIGHT*s*.08,coin+Vector3.RIGHT*s*.095,.17,SUN,22,LAMP)
		_box(s*3.625,2.08,1.77,.028,.05,.31,LEMON,LAMP)
		for z in [-5.04,4.63]:
			_lifering(s,1.79,z,3.63)
	for e in [STATIONS.front(),STATIONS.back()]:
		_box(0,2.095,e.x,e.y*2.,.74,.056,PEARL)
	# The line indicator sits outside the stanchions so it is legible
	# when the operator approaches head-on at the waterline.
	_box(0,2.144,9.548,1.91,.52,.088,PEARL)
	_box(0,2.144,9.588,1.846,.465,.063,VELVET)
	_box(0,2.982,-7.692,1.64,2.48,.102,VELVET)
	_box(0,3.843,-7.784,.91,.408,.09,INK)
	for s in [-1.,1.]:
		_box(s*.37,2.695,-7.773,.706,1.88,.076,WHITE)
		_box(s*.37,2.929,-7.82,.557,1.149,.039,WINDOW)
		_box(s*.129,2.417,-7.865,.046,.288,.066,FOG)

func _skirt(row: Vector3, following: Vector3, side: float) -> void:
	var edge := [
		Vector2(1.714,-.143),Vector2(1.864,-.046),Vector2(2.066,.0),Vector2(2.289,.01),
		Vector2(2.341,.031),Vector2(2.399,.038),Vector2(SILL,.0)]
	var colours := [FOG,LAGOON,WHITE,WHITE,SUN,LEMON,LAGOON]
	var n := Vector3.RIGHT*side
	for k in range(1,edge.size()):
		var lo: Vector2 = edge[k-1]
		var hi: Vector2 = edge[k]
		var a := Vector3(side*(row.y+lo.y),lo.x,row.x)
		var b := Vector3(side*(following.y+lo.y),lo.x,following.x)
		var c := Vector3(side*(following.y+hi.y),hi.x,following.x)
		var d := Vector3(side*(row.y+hi.y),hi.x,row.x)
		solid.facet(a,b,c,d,n,colours[k])
		solid.facet(a,b,c,d,-n,PEARL)

func _salon() -> void:
	# Central aisle through five bays of paired seats, a snack counter at
	# the rear, and an elevated automatic pilot behind a curved dashboard.
	for s in [-1.,1.]:
		for i in 6:
			var z := -4.08+1.51*i
			var seat := LAGOON if i%3 else SUN
			_bench(s*1.61,FLOOR_Y,z,1 if i!=2 else -1,seat,1.83)
			_box(s*1.61,2.415,z-.29,1.54,.23,.08,PEARL)
			_box(s*1.62,2.446,z-.34,.051,.314,.042,LAGOON)
			_post(s*2.45,2.236,z,.045,.16,ICE)
		for k in 7:
			_box(s*.55,1.772,-4.4+1.52*k,.106,.022,.809,LIGHT,LAMP)
		_box(s*1.84,2.17,-5.927,1.83,.82,.91,VELVET)
		_box(s*1.84,2.603,-5.927,1.96,.085,.973,TEAK,WOOD)
		for j in 4:
			_post(s*(1.26+j*.242),2.66,-6.1,.072,.236,SUN if j%2 else AQUA)
			_post(s*(1.26+j*.242),2.909,-6.1,.049,.084,WHITE)
		_bar(Vector3(s*1.55,1.76,-6.83),Vector3(s*1.55,4.15,-6.83),.054,PEARL)
		_bar(Vector3(s*.96,4.08,-6.32),Vector3(s*.96,4.08,5.04),.035,LIGHT,8,LAMP)
		for i in range(4,12):
			var arch := _arch_point(STATIONS[i],s,7)
			_bar(Vector3(s*.96,4.08,arch.z),arch,.028,FOG)
	_box(0,1.896,5.524,2.015,.272,1.62,SOLAR)
	_box(0,2.38,6.34,3.12,.928,.643,LAGOON)
	_box(0,2.878,6.32,3.21,.12,.665,INK)
	_robot(2.032,5.432,2.1)
	_wheel(Vector3(0,3.012,5.971),.214,6.19,2.828,3.001)
	for s in [-1.,1.]:
		_box(s*1.089,3.007,6.278,.577,.327,.071,INK)
		_box(s*1.089,3.007,6.232,.472,.265,.023,ICE,LAMP)

func _terrace() -> void:
	# Open stern loggia with a suspended string of shades.
	for side in [-1.,1.]:
		_bench(side*1.84,FLOOR_Y,-8.15,-1,SUN,1.34)
		_post(side*1.59,FLOOR_Y,-8.995,.053,.702,LAGOON)
		_post(side*1.59,2.46,-8.995,.336,.054,WHITE,24)
		_post(side*1.59,2.514,-8.995,.068,.162,ICE,10)
		_post(side*2.24,FLOOR_Y,-9.27,.068,2.69,WHITE,12,FLAT,.039)
		_post(side*2.24,4.415,-9.27,.089,.123,LIGHT,12,LAMP)
		_bar(Vector3(side*2.24,4.237,-9.27),Vector3(side*1.33,4.247,-7.26),.029,LAGOON)
		_post(side*1.72,FLOOR_Y,8.353,.106,.215,VELVET)
		_box(side*1.72,1.994,8.353,.464,.091,.166,PEARL)
		for j in 3:
			_loop(Vector3(side*1.167,1.792+j*.007,8.563),Vector3.UP,.12+.069*j,.031,OCHRE,20)
	for z in [-10.451,9.491]:
		for x in [-.634,.634]:
			_post(x,FLOOR_Y,z,.028,.788,PEARL)
	var last := Vector3.ZERO
	for k in 19:
		var u := k/9.-1.
		var p := Vector3(u*2.24,4.262-.284*(1.-u*u),-9.27)
		if k>0:
			_bar(last,p,.014,INK,5,FLAT,-1.,false)
		if k%2!=0:
			var tint := LIGHT if k%4==1 else (CORAL if k<9 else AQUA)
			_post(p.x,p.y-.116,p.z,.017,.126,INK,7)
			_post(p.x,p.y-.264,p.z,.079,.17,tint,12,LAMP,.088)
			_post(p.x,p.y-.112,p.z,.108,.069,PEARL,12,FLAT,.034)
			_post(p.x,p.y-.292,p.z,.056,.027,INK,8)
		last = p

func _antenna() -> void:
	# An inclined brass astrolabe floats on two forks above the solar cells.
	# Interrupted arcs, dawn-coloured inlays and three cursor marks form the
	# route emblem both directly overhead and against the evening light.
	var hub := Vector3(0,6.074,-1.73)
	var n := Vector3.UP.rotated(Vector3.RIGHT,.265)
	var v := n.cross(Vector3.RIGHT)
	for s in [-1.,1.]:
		var base := Vector3(s*.773,5.061,-1.08)
		var top: Vector3 = hub+Vector3.RIGHT*(s*1.334)
		_bar(base,top,.153,WHITE,10,FLAT,.078)
		_bar(base-Vector3.BACK*1.77,top,.089,LAGOON,8,FLAT,.044)
		_bar(base-Vector3.BACK*1.77,Vector3(s*.86,6.657,-3.14),.041,INK,8,FLAT,.022)
		_post(s*.86,6.65,-3.14,.069,.111,AQUA,10,LAMP)
	for i in 72:
		var a := TAU*i/72.
		var b := TAU*(i+1.)/72.
		var p := Vector3.RIGHT*cos(a)+v*sin(a)
		var q := Vector3.RIGHT*cos(b)+v*sin(b)
		_bar(hub+p*1.334,hub+q*1.334,.082,LAGOON,8,FLAT,-1.,false)
		if i%24>2:
			_bar(hub+p*1.474,hub+q*1.474,.048,LEMON if i<48 else ICE,8,LAMP,-1.,false)
		if i%24==1:
			_bar(hub+p,hub+p*1.62,.055,WHITE,8,LAMP)
		if i%6==0:
			_bar(hub+p*1.219,hub+p*1.282,.036,GOLD)
	_bar(Vector3(0,5.092,-1.73),hub+Vector3.UP*1.26,.098,PEARL,12,FLAT,.039)
	_post(0,7.319,-1.73,.074,.127,SUN,14,FLASH)
	for k in 4:
		var axis := Vector3.RIGHT.rotated(n,k*PI*.5)
		var cross := axis.cross(n)
		var a := hub+axis*.91
		var c := hub+cross*.228
		var b := hub+axis*.204
		var d := hub-cross*.228
		solid.facet(a,c,b,d,n,ICE,LAMP)
		solid.facet(a,c,b,d,-n,WHITE,LAMP)
