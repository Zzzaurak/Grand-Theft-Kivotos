extends Node3D
## Seabirds and falling blossom share the city's simulation clock. Every pose
## is absolute, so pausing, seeking, changing lens and replaying are reversible.
const Bay = preload("res://src/world/Bay.gd")
const SkyRig = preload("res://src/world/Sky.gd")
const Gull = preload("res://src/world/Gull.gd")
const Airship = preload("res://src/world/Airship.gd")
const Harbor = preload("res://src/world/Harbor.gd")
const FLIGHT = preload("res://src/world/gull.gdshader")
const PETAL = preload("res://src/world/blossom.gdshader")
const BEAM = preload("res://src/world/beacon.gdshader")
const SILK = preload("res://src/world/airship.gdshader")
const CRUISE_RATE := .0237

# Ferry index, seconds behind it, lateral offset, mean height above water.
# Negative indices are the high flock riding the thermal around the spire.
const FLOCK := [
	Vector4(0,3.7,-5.1,3.0),Vector4(0,4.8,5.7,3.4),Vector4(0,6.4,-1.2,4.5),
	Vector4(-1,0.,0.,0.),Vector4(-1,.79,-5.1,1.8),Vector4(-1,1.05,4.6,-.8),
	Vector4(-1,1.83,8.1,1.2),Vector4(-1,2.38,-10.2,-1.1),
	Vector4(1,6.2,4.4,3.3),Vector4(1,6.7,-3.8,3.4),Vector4(1,9.3,4.5,4.),
	Vector4(2,3.9,-4.1,2.9),Vector4(2,5.5,3.2,2.7),
	Vector4(3,6.45,-3.6,2.4),Vector4(3,6.9,4.1,3.4),
	Vector4(4,5.7,7.4,4.1),Vector4(4,6.5,-6.7,4.6),Vector4(4,8.,15.,5.),
	Vector4(6,6.8,9.5,3.8),Vector4(6,8.9,-6.5,3.9)
]
var display := preload("res://src/world/RiverLights.gd").new()
var birds := MultiMesh.new()
var blossoms: Array[MultiMeshInstance3D] = []
var _air := ShaderMaterial.new()
var _buds := ShaderMaterial.new()
var lantern := MeshInstance3D.new()
var airship := MeshInstance3D.new()
var _silk := ShaderMaterial.new()
var _shaft := ShaderMaterial.new()
var _lens := Vector3.ZERO
var _sea := -7.35
var _last_time := -INF
var _last_night := -INF

func setup(zone) -> void:
	name = "SummerBreeze"
	position = -zone.origin
	_sea = Bay.atlas.sea
	add_child(display)
	display.build()
	if DisplayServer.get_name()!="headless":
		_kitchen(Bay.atlas)
	_air.shader = FLIGHT
	_buds.shader = PETAL
	var formation := MultiMeshInstance3D.new()
	formation.name = "Flock"
	birds.transform_format = MultiMesh.TRANSFORM_3D
	birds.use_custom_data = true
	birds.mesh = Gull.mesh()
	birds.instance_count = FLOCK.size()
	formation.multimesh = birds
	formation.material_override = _air
	formation.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(formation)
	for place in ["sunny","trinity"]:
		if not zone.bay and zone.id!=place: continue
		var tile = zone.bay.tiles[place] if zone.bay else zone
		var trees: Array = tile.layout.get("blossoms",[])
		if trees:
			_canopy(place,trees,Bay._xyz(Bay.atlas.centers[place]))
	# Two rows of flowering trees on Trinity's eastern observation deck.
	var garden: Array = []
	for i in 7:
		for side in [-1.,1.]:
			garden.append([-33.+5.*i,side*21.,1.12])
	_canopy("garden",garden,Bay._xyz(Bay.atlas.sites.garden.samples[-1]))
	var dunes: Array = Bay.atlas.sites.dunes.samples
	var coast := Bay._xyz(dunes[-1])
	var direction := (coast-Bay._xyz(dunes[0])).slide(Vector3.UP).normalized()
	_lens = coast+direction*16.+Vector3.UP*23.77
	var cone := CylinderMesh.new()
	cone.height = 94.
	cone.bottom_radius = .84
	cone.top_radius = 7.8
	cone.radial_segments = 24
	cone.rings = 1
	_shaft.shader = BEAM
	lantern.name = "AbydosLight"
	lantern.mesh = cone
	lantern.material_override = _shaft
	lantern.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lantern)
	airship.name = "KivotosAir"
	_silk.shader = SILK
	_silk.set_shader_parameter("pigment",preload("res://assets/world/pigment.png"))
	_silk.set_shader_parameter("field",preload("res://assets/sky/cumulus.png"))
	SkyRig.bind_clouds(_silk)
	airship.mesh = Airship.mesh()
	airship.material_override = _silk
	airship.transform = airship_pose(0.)
	add_child(airship)

func _kitchen(atlas: Dictionary) -> void:
	# The same counter stations as Headland.stall. Only the ramen and
	# coffee stands have hot cups. Twelve little trails are one draw.
	var row: Array=atlas.sites.market.samples[0]
	var plume := CylinderMesh.new()
	plume.height=1.
	plume.bottom_radius=.049
	plume.top_radius=.115
	plume.radial_segments=9
	plume.rings=16
	plume.cap_top=false
	plume.cap_bottom=false
	var ribbon := ShaderMaterial.new()
	ribbon.shader=preload("res://src/world/vapour.gdshader")
	plume.material=ribbon
	var haze := MultiMesh.new()
	haze.transform_format=MultiMesh.TRANSFORM_3D
	haze.use_custom_data=true
	haze.instance_count=12
	haze.mesh=plume
	var index := 0
	for signum in [-1.,1.]:
		for d in [54.,70.]:
			for j in 3:
				var level: float=atlas.sites.market.samples[16][1]+2.082
				var p := Vector3(row[0]-d-signum*(.44+.54*j),level,18.37*signum)
				haze.set_instance_transform(index,Transform3D(Basis.IDENTITY,p))
				haze.set_instance_custom_data(index,Color(fposmod(float(index)*.619,1.),0,0,1))
				index+=1
	var air := MultiMeshInstance3D.new()
	air.multimesh=haze
	air.name="Yatai"
	air.layers=2
	air.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	air.extra_cull_margin=.54
	add_child(air)

static func airship_pose(seconds: float) -> Transform3D:
	# One continuous pass, even across midnight. +Z is the bow and the
	# origin is the centre of the envelope, in authored bay coordinates.
	var a := .49-seconds*CRUISE_RATE
	var b := 2.*a+.6
	var c := 3.*a-.3
	var at := Vector3(14.+246.*cos(a),128.+8.7*sin(b)+3.2*cos(c),4.+220.*sin(a))
	var forward := Vector3(246.*sin(a),-17.4*cos(b)+9.6*sin(c),-220.*cos(a)).normalized()
	var axes := Basis.looking_at(forward,Vector3.UP,true)
	return Transform3D(axes.rotated(forward,.029+.007*sin(b)),at)

func airship_contains(point: Vector3, margin := .26) -> bool:
	# This is a camera clearance volume. Keep the sky visible between
	# the stabilisers, screw disks, passenger car and suspension struts.
	if point.distance_squared_to(airship.global_position)>pow(30.+margin,2):
		return false
	var p := airship.to_local(point)
	var x := absf(p.x)
	var q := clampf(p.z/(Airship.LENGTH+margin),-1.,1.)
	var radius := Airship.radius(q)
	var radial := Vector2(x,(p.y+.35*q)/.961).length()
	if absf(p.z)<26.31+margin and radial<radius+.21+margin:
		return true
	if radial<1.27+margin and absf(p.z)<26.73+margin:
		return true
	if x<.19+margin:
		var line := absf(p.z-1.3)
		if line<.19+margin and absf(p.y-8.26)<1.58+margin:
			return true
		if line<6.6+margin and absf(p.y-9.41+.42*line)<.152+margin:
			return true
	if absf(p.z+20.98)<6.+margin and (x<.44+margin or absf(p.y-.28)<.44+margin):
		if maxf(x,absf(p.y-.28))<10.51+margin:
			return true
	if absf(p.z-2.86)<12.58+margin and x<2.65+margin and absf(p.y+8.25)<3.19+margin:
		return true
	if p.y<-4. and absf(p.z-2.13)<10.3+margin and radial<radius+.66+margin:
		return true
	if absf(p.z+4.3)<2.67+margin and x<9.55+margin and absf(p.y+6.43)<1.65+margin:
		return true
	var engine := Vector2(x-Airship.ENGINE.x,p.y-Airship.ENGINE.y).length()
	if absf(p.z-Airship.ENGINE.z)<2.61+margin and engine<1.19+margin:
		return true
	return absf(p.z-Airship.SCREW_Z)<.33+margin and engine<2.37+margin

func _canopy(place: String, trees: Array, centre: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 336 if place=="trinity" else 705
	var count := 5 if place=="sunny" else 9
	var spray := MultiMeshInstance3D.new()
	spray.name = "Bloom_"+place
	spray.position = centre
	var field := MultiMesh.new()
	field.transform_format = MultiMesh.TRANSFORM_3D
	field.mesh = _blossom()
	field.use_custom_data = true
	field.instance_count = count*trees.size()
	for i in trees.size():
		var tree: Array = trees[i]
		var size: float = tree[2]
		for k in count:
			var angle := TAU*(k+rng.randf())/count
			var sway := Vector3(cos(angle),0.,sin(angle))*rng.randf_range(.85,2.25)*size
			var height := rng.randf_range(2.8,3.98)*size
			var start := Vector3(tree[0],height,tree[1])+sway
			field.set_instance_transform(i*count+k,Transform3D(Basis.IDENTITY,start))
			field.set_instance_custom_data(i*count+k,Color(rng.randf(),rng.randf(),rng.randf(),(height-.16)/3.6))
	spray.multimesh = field
	spray.material_override = _buds
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spray.extra_cull_margin = 8.
	add_child(spray)
	blossoms.append(spray)

static func _blossom() -> ArrayMesh:
	# A folded, notched petal catches alternately warm and cool light.
	var border := [Vector2(.0,.0),Vector2(-.19,.18),Vector2(-.32,.5),
			Vector2(-.27,.82),Vector2(-.11,1.),Vector2(.0,.89),Vector2(.1,.97),
			Vector2(.29,.8),Vector2(.33,.56),Vector2(.23,.23)]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in border.size():
		for p: Vector2 in [Vector2(0,.52),border[i],border[(i+1)%border.size()]]:
			surface.set_uv(p)
			var fold := .23*absf(p.x)+.32*pow(p.y-.45,2.)
			surface.add_vertex(Vector3(p.x,p.y-.5,fold)*.074)
	surface.generate_normals()
	return surface.commit()

func _position(i: int, t: float) -> Vector3:
	var lane: Vector4 = FLOCK[i]
	var phase := 2.4*i
	var lag := t-lane.y
	if lane.x<0:
		var turn := lag*.103
		return Vector3(64+cos(turn)*(74+lane.z),173+lane.w+18*sin(lag*.2)+.6*sin(t*.46+phase),
				-360+sin(turn)*(60+lane.z))
	var row: Array = Harbor.FLEET[int(lane.x)]
	var centre: Vector2 = row[0]
	var radii: Vector2 = row[1]
	var angle: float = row[2]+lag*row[3]+.032*sin(.68*t+phase)
	var lateral := lane.z+1.43*sin(.67*t+phase)+.69*sin(1.13*t-phase)
	var above := lane.w+(.56*sin(t*.59+phase)+.22*sin(t*.29-phase))*(lane.w-1.)
	return Vector3(centre.x+cos(angle)*(radii.x+lateral),_sea+above,centre.y+sin(angle)*(radii.y+lateral))

func bird_pose(i: int, seconds: float) -> Transform3D:
	var at := _position(i,seconds)
	var before := _position(i,seconds-.22)
	var after := _position(i,seconds+.22)
	var forward := (after-before).normalized()
	var acceleration := (after+before-2.*at)/(.22*.22)
	var axes := Basis.looking_at(forward,Vector3.UP,true)
	var lean := -clampf(atan(acceleration.dot(axes.x)/9.81),-.64,.64)
	axes = axes.rotated(forward,lean+.043*sin(seconds*1.6+i))
	var size := 1.03+.11*cos(7.*i)
	if FLOCK[i].x<0:
		size *= 1.14
	return Transform3D(axes.scaled(Vector3.ONE*size),at)

static func _stroke(i: int, t: float) -> Color:
	var turn := t*(.89+.18*cos(i))+i*3.49
	var effort := smoothstep(-.27,.76,sin(turn)+.21*sin(turn*2.74))
	var angle := t*(15.+cos(i))+i*2.73+.12*sin(turn)
	var shoulder := .054+.045*sin(turn)+effort*.75*sin(angle)
	var elbow := -.096+.43*effort*sin(angle-1.32)
	var neck := .19*sin(turn*.69)+.063*cos(angle*.16)
	return Color(shoulder,elbow,effort*sin(angle+1.07),neck)

func animate(elapsed: float, sky, _camera: Camera3D) -> void:
	display.show_at(elapsed,sky.get_hour())
	if sky.night!=_last_night:
		_last_night = sky.night
		_air.set_shader_parameter("night",_last_night)
		_buds.set_shader_parameter("night",_last_night)
		_shaft.set_shader_parameter("night",_last_night)
		lantern.visible = _last_night>.01
	if elapsed==_last_time:
		return
	_last_time = elapsed
	_buds.set_shader_parameter("air_time",elapsed)
	airship.transform = airship_pose(elapsed)
	_silk.set_shader_parameter("flight_clock",elapsed)
	var angle := .97+elapsed*.41
	var axis := Vector3(cos(angle),-.048,sin(angle)).normalized()
	var side := axis.cross(Vector3.UP).normalized()
	lantern.transform = Transform3D(Basis(side,axis,side.cross(axis)),_lens+axis*49.66)
	for i in FLOCK.size():
		birds.set_instance_transform(i,bird_pose(i,elapsed))
		birds.set_instance_custom_data(i,_stroke(i,elapsed))
