extends Node3D
## World-space water, commuter launches and their reflected surroundings.
## No dependence on the render clock: one elapsed value drives every component.
const SkyRig = preload("res://src/world/Sky.gd")
const PlanarLens = preload("res://src/world/HarborMirror.gd")
const OCEAN = preload("res://src/world/lagoon.gdshader")
const SLOPES = preload("res://assets/world/whitecaps.png")
const SHORE = preload("res://assets/world/shore.png")
const Models := preload("res://src/world/Models.gd")
const Craft := preload("res://src/world/HarborCraft.gd")
const Solstice := preload("res://src/world/Solstice.gd")
const WAKE := preload("res://src/world/ferry_wake.gdshader")
# X/Z centre and radii in the authored atlas, initial phase, angular rate,
# hull type and relative dimensions. Keep the turning circles inside open
# water even when the camera's origin is on another district.
const FLEET := [
	[Vector2(126,-128),Vector2(25,29),0., .115,0,Vector3.ONE,"KIVOTOS   01"],
	[Vector2(121,126),Vector2(20,24),1.65,-.108,1,Vector3(.88,.90,.88),"HARBOR  CAFE"],
	[Vector2(-126,-128),Vector2(26,26),2.71,-.145,2,Vector3(.72,.85,.68),"PORT   03"],
	[Vector2(-122,116),Vector2(22,20),.8,.104,3,Vector3(.61,.84,.83),"WIND   04"],
	[Vector2(123,422),Vector2(54,50),1.63,.086,0,Vector3(1.12,1.06,1.25),"EXPRESS   05"],
	[Vector2(402,-126),Vector2(62,18),1.9,-.079,2,Vector3(.8,.92,.76),"POST   06"],
	[Vector2(-173,410),Vector2(57,45),4.12,.072,3,Vector3(.74,1.11,1.18),"SOUTH   07"],
	[Vector2(-22,479),Vector2(48,19.5),3.61,.108,Solstice.TYPE,Vector3.ONE,"SOLSTICE   08"]
]
const Bay = preload("res://src/world/Bay.gd")
const COLORS := [
	# Hour, broad trough, sunlit patch, shoal, foam
	[0., "092142","18395b","226984","8bc7e9"],
	[4.5,"122645","2f4876","415f8f","9bc3e7"],
	[5.7,"365581","628cb7","7ca7ae","ffdfce"],
	[6.9,"206f99","59b4c2","83ddd3","fff8e2"],
	[10., "125492","119dc1","54d6ce","d9ffff"],
	[14., "105493","139acd","5adfca","ecffff"],
	[16.8,"265e98","3b9eac","7bd6c9","fff1db"],
	[18.2,"483d77","ba667f","dd9c91","ffe2bd"],
	[19.3,"182e65","58488c","755f98","ebc4dd"],
	[20.6,"091f48","21407b","275989","9abfff"],
	[24., "092142","18395b","226984","8bc7e9"]
]
var sea := -7.35
var passengers := []
var boats: Array[Node3D] = []
var _paintwork: Array[ShaderMaterial] = []
var _trails: Array[MeshInstance3D] = []
var _glass := ShaderMaterial.new()
var _foam := Color.WHITE
var _shallows := Color.WHITE
var paint := ShaderMaterial.new()
var surface := MeshInstance3D.new()
var mirror: PlanarLens
var anchor := Vector3.ZERO
var estuary := false
var parent_zone: Node3D

func setup(zone) -> void:
	parent_zone = zone
	estuary = zone.id in zone.ZONES
	if estuary:
		anchor = zone.bay.anchor if zone.bay else Bay._xyz(Bay.atlas.centers[zone.id])
		sea = float(Bay.atlas.sea)-anchor.y
	else:
		sea = -7.5 if zone.id=="bridge" else -1.24
	name = "Harbor"
	var grid := PlaneMesh.new()
	grid.size = Vector2.ONE*4200
	grid.subdivide_width = 187
	grid.subdivide_depth = 187
	paint.shader = OCEAN
	paint.set_shader_parameter("whitecaps",SLOPES)
	paint.set_shader_parameter("coast",SHORE)
	SkyRig.bind_clouds(paint)
	paint.set_shader_parameter("atlas_offset",Vector2(anchor.x,anchor.z))
	paint.set_shader_parameter("estuary",estuary)
	surface.name = "Sea"
	surface.mesh = grid
	surface.position.y = sea
	surface.material_override = paint
	surface.extra_cull_margin = .54
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surface.layers = PlanarLens.WATER_LAYER
	add_child(surface)
	_palette(11.5)
	paint.set_shader_parameter("horizon_light",Color("a9defa"))
	paint.set_shader_parameter("solar",Vector3(.32,.76,-.57))
	paint.set_shader_parameter("pearl",Vector3.ONE)
	# The same ferries cross the horizon behind an enclosed chapter. Only
	# the continuous world needs close-up passengers. Standalone sets and
	# garage previews use their own waterline, with no duplicate fleet.
	if (zone.bay or zone.landscape) and DisplayServer.get_name()!="headless":
		_launch()
		if zone.bay:
			_manifest()
	elif zone.bay and zone.scenic:
		for i in FLEET.size():
			_vessel(i)

func _palette(hour: float) -> void:
	var j := 1
	while j<COLORS.size()-1 and hour>COLORS[j][0]:
		j += 1
	var a: Array = COLORS[j-1]
	var b: Array = COLORS[j]
	var blend := smoothstep(a[0],b[0],hour)
	var names := ["water_deep","water_light","water_shallows","water_foam"]
	for i in names.size():
		var shade := Color(a[i+1]).lerp(Color(b[i+1]),blend)
		paint.set_shader_parameter(names[i],shade)
		if i==3:
			_foam = shade
		elif i==2:
			_shallows = shade

func _amount(pos: Vector3, camera: Camera3D) -> float:
	if DisplayServer.get_name()=="headless" or pos.y<sea-.01:
		return 0.
	# Account for the corners of rolled and ultra-wide photographs. Fade out
	# only over the last few pixels of visible water when looking into the sky.
	var size := camera.get_viewport().get_visible_rect().size
	var screen := size/maxf(1.,size.y if camera.keep_aspect==Camera3D.KEEP_HEIGHT else size.x)
	var down := absf(camera.global_basis.y.y)*screen.y+absf(camera.global_basis.x.y)*screen.x
	var reach := camera.global_basis.z.y+tan(deg_to_rad(camera.fov*.5))*down
	var coverage := smoothstep(0.,.038,reach)
	if coverage<=0. or parent_zone.id=="arena":
		return 0.
	# Beneath the roofline, the strip of street between the eye and
	# its nearest quay masks the reflection. Wake the planar lens
	# continuously on approach, even if the camera is still on land.
	if not estuary:
		return coverage
	var at := pos+anchor
	for row in Bay.atlas.centers.values():
		var margin: float = row[3]-maxf(absf(at.x-row[0]),absf(at.z-row[2]))
		if margin<=0:
			continue
		return coverage*maxf(smoothstep(5,23,at.y-row[1]),1.-smoothstep(2,20,margin))
	return coverage

func animate(elapsed: float, sky, camera: Camera3D) -> void:
	var pos := camera.global_position-global_position
	surface.position = Vector3(pos.x,sea,pos.z)
	_palette(sky.get_hour())
	paint.set_shader_parameter("water_clock",elapsed)
	paint.set_shader_parameter("night",sky.night)
	paint.set_shader_parameter("horizon_light",sky.horizon_color)
	paint.set_shader_parameter("solar",sky.sun_dir)
	var pearl: Color = sky.sun_color.srgb_to_linear()
	paint.set_shader_parameter("pearl",Vector3(pearl.r,pearl.g,pearl.b))
	if not _trails.is_empty():
		_sail(elapsed,sky)
	else:
		for i in boats.size():
			boats[i].transform = boat_pose(i,elapsed)
	var amount := _amount(pos,camera)
	paint.set_shader_parameter("mirror_amount",amount)
	if amount>0.0:
		if not mirror:
			mirror = PlanarLens.new()
			mirror.setup(self,paint)
		mirror.update(camera,global_position.y+sea,sky.high,elapsed,sky.get_hour())

func _vessel(i: int) -> Node3D:
	var ferry := Node3D.new()
	ferry.name = FLEET[i][6]
	add_child(ferry)
	boats.append(ferry)
	ferry.transform = boat_pose(i,0)
	return ferry

func _launch() -> void:
	_glass.shader = Craft.GLASS
	var foam := PlaneMesh.new()
	foam.size = Vector2(26,63)
	foam.subdivide_width = 7
	foam.subdivide_depth = 99
	for i in FLEET.size():
		var row: Array = FLEET[i]
		var ferry := _vessel(i)
		var appearance := ShaderMaterial.new()
		appearance.shader = Craft.PAINT
		SkyRig.bind_clouds(appearance)
		appearance.set_shader_parameter("phase_offset",i*2.4)
		var twin: bool = row[4]==Solstice.TYPE
		if i>=4 and not twin:
			var base: Color = Craft.BODY[row[4]]
			var band: Color = Craft.TRIM[row[4]]
			appearance.set_shader_parameter("alternate",true)
			appearance.set_shader_parameter("yard_hull",Vector3(base.r,base.g,base.b))
			appearance.set_shader_parameter("yard_band",Vector3(band.r,band.g,band.b))
			appearance.set_shader_parameter("second_hull",Color(["15716e","9c363d","395790"][i-4]))
			appearance.set_shader_parameter("second_band",Color(["f4a542","28bacb","ef6f5e"][i-4]))
		_paintwork.append(appearance)
		var detail := Node3D.new()
		detail.name = "Detail"
		ferry.add_child(detail)
		detail.scale = row[5]
		if twin:
			Solstice.fit(detail,row[6],appearance,_glass)
		else:
			Craft.attach(detail,row[4],row[6],appearance,_glass,i==4)
		var wash := MeshInstance3D.new()
		add_child(wash)
		_trails.append(wash)
		wash.name = "Wake_%02d"%i
		wash.mesh = foam
		wash.layers = PlanarLens.WATER_LAYER
		wash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wash.extra_cull_margin = 42
		var m := ShaderMaterial.new()
		m.shader = WAKE
		m.set_shader_parameter("whitecaps",SLOPES)
		m.set_shader_parameter("radii",row[1])
		m.set_shader_parameter("motion",row[3])
		m.set_shader_parameter("axis",Solstice.TRACK if twin else .0)
		m.set_shader_parameter("beam",Solstice.BEAM if twin else 2.67*row[5].x)
		m.set_shader_parameter("length_from_centre",Solstice.LENGTH if twin else 8.54*row[5].z)
		m.set_shader_parameter("trail",32. if twin else 25.*row[5].z)
		wash.material_override = m
		_wake(i,0)

## Tracking shot in metres above the waterline and a multiplier on the
## director's dolly arm. A tall mast needs headroom even on a short yacht.
func follow_frame(index: int) -> Vector2:
	var row: Array = FLEET[index]
	var span: Vector3 = row[5]
	match row[4]:
		Solstice.TYPE: return Vector2(2.8,1.22)
		3: return Vector2(5.24*span.y,1.21*span.y)
		2: return Vector2(2.67*span.y,maxf(.85,span.z))
		1: return Vector2(2.86*span.y,1.)
		_: return Vector2(2.3*span.y,span.z)

## Use the posed ship's coordinate system, including its roll and scale.
## Open decks remain accessible above the bulwarks. Only close the actual
## cabin, mast and rig beyond that height.
func camera_blocked(pos: Vector3) -> bool:
	if pos.y>sea+18.:
		return false
	for i in boats.size():
		var ship := boats[i]
		if pos.distance_squared_to(ship.position)>410.:
			continue
		var p: Vector3 = ship.to_local(pos)/FLEET[i][5]
		if FLEET[i][4]==Solstice.TYPE:
			if Solstice.blocked(p):
				return true
			continue
		var x := absf(p.x)
		if p.y<1.66 and x<2.96 and p.z>-9.2 and p.z<9.15:
			return true
		if p.y<2.42 and x<2.92 and p.z>-8.55 and p.z<8.57:
			return true
		match FLEET[i][4]:
			0:
				if p.y<4.02 and x<2.57 and p.z>-6.81 and p.z<5.58:
					return true
				if p.y<6.27 and x<2.28 and p.z>-1.68 and p.z<5.49:
					return true
				if p.y<8.33 and x<1.3 and absf(p.z-.59)<1.37:
					return true
			1:
				if p.y<4.13 and x<2.65 and absf(p.z)<6.15:
					return true
				if p.y<6.86 and x<2.32 and absf(p.z)<5.21:
					return true
			2:
				if p.y<4.37 and x<2.53 and p.z>-.91 and p.z<5.1:
					return true
				if p.y<6.26 and x<1.22 and p.z>-6.73 and p.z<1.72:
					return true
			3:
				if p.y<3.36 and x<2.27 and absf(p.z)<3.35:
					return true
				if p.y<15.31 and x<1.61 and absf(p.z-.72)<.52+maxf(0.,15.-p.y)*.65:
					return true
	return false

func boat_pose(index: int,at_time: float) -> Transform3D:
	var row: Array = FLEET[index]
	var radii: Vector2 = row[1]
	var a: float = row[2]+row[3]*at_time
	var place: Vector2 = row[0]+Vector2(cos(a),sin(a))*radii
	var front := Vector2(-sin(a),cos(a))*radii*signf(row[3])
	var yaw := atan2(front.x,front.y)
	var pitch := .016*sin(1.12*at_time+index)+.005*sin(.66*at_time)
	var bank: float = .012*cos(1.53*at_time+index*2.34)+row[3]*.1
	var floatation := .047*sin(1.28*at_time+index*.32)+.013*cos(at_time*2.26)
	var at := Vector3(place.x-anchor.x,sea+floatation,place.y-anchor.z)
	return Transform3D(Basis.from_euler(Vector3(pitch,yaw,bank)),at)

func _wake(index: int,clock: float) -> void:
	var row: Array = FLEET[index]
	var pos := boats[index].position
	var wave := _trails[index]
	wave.position = Vector3(pos.x,sea,pos.z)
	var mat: ShaderMaterial = wave.material_override
	mat.set_shader_parameter("heading",row[2]+row[3]*clock)
	mat.set_shader_parameter("atlas_point",Vector2(pos.x+anchor.x,pos.z+anchor.z))
	mat.set_shader_parameter("water_clock",clock)
	mat.set_shader_parameter("water_foam",_foam)
	mat.set_shader_parameter("water_light",_shallows)

func _manifest() -> void:
	# Cafe poses put the crew's weapons away. Keep the clips on the ship
	# clock so that a frozen crossing never leaves a passenger waving.
	for row in [
		[0,"Kirino",Vector3(0,3.92,3.381),.0,1.47],
		[0,"Fubuki",Vector3(-1.616,3.77,-1.89),-1.53,1.38],
		[0,"Noa",Vector3(1.21,1.441,5.91),.62,1.47],
		[1,"Haruna",Vector3(-1.53,3.77,1.9),-1.82,1.44],
		[7,"Serika",Vector3(.31,Solstice.FLOOR_Y,-9.56),2.83,1.49]
	]:
		var ferry := boats[int(row[0])]
		var guest := Models.character(row[1],row[4])
		ferry.add_child(guest)
		guest.position = row[2]*FLEET[row[0]][5]
		guest.rotation.y = row[3]
		Models.blob(guest,.28,.26)
		var player := Models.animation(guest)
		player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		player.play("Cafe_Idle")
		var phase := passengers.size()*.77
		passengers.append([player,phase,player.current_animation_length])
		player.seek(fmod(phase,player.current_animation_length),true)
		for body in guest.find_children("*","MeshInstance3D",true,false):
			body.visibility_range_end = 138.
			body.visibility_range_end_margin = 28.
			body.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF

func _sail(elapsed: float,sky) -> void:
	for role in passengers:
		var player: AnimationPlayer = role[0]
		player.seek(fposmod(elapsed*.62+role[1],role[2]),true)
	_glass.set_shader_parameter("night",sky.night)
	_glass.set_shader_parameter("horizon_light",sky.horizon_color)
	_glass.set_shader_parameter("upper_sky",sky.zenith_color)
	_glass.set_shader_parameter("solar",sky.sun_dir)
	for i in boats.size():
		boats[i].transform = boat_pose(i,elapsed)
		_paintwork[i].set_shader_parameter("water_clock",elapsed)
		_paintwork[i].set_shader_parameter("night",sky.night)
		_wake(i,elapsed)
