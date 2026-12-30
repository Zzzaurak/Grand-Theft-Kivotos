extends RefCounted
## The simulation owns both clocks. Jumping to a lighting cue does not jump
## the weather, and a frozen world can still move the camera independently.
const TIMES := ["晴朗清晨","烈日午后","桃色黄昏","霓虹深夜"]
const SKIES := ["morning","afternoon","sunset","night"]
const CLOUDS := preload("res://assets/sky/trade.png")
const LOFT := preload("res://assets/sky/loft.png")
# Cloud origins use the same metres and motion seconds as the harbour.
const CLOUD_BASE := 736.
const TRADE_VELOCITY := Vector2(2.63,.86)
const DAY_SECONDS := 512.0
const BEACON_HEIGHT := 960.0
# Hour, horizon, lower sky, zenith, key light, fill, lit cloud, occluded cloud,
# haze. Rows are painted in display colours, then blended in linear space.
const COLOURS := [
	[0.00,"34498c","222d66","0d1544","9fbfff","7992d9","7eb8ff","252c5e","36417d"],
	[3.75,"443e86","2e296f","0e1342","aebfff","7c91db","96a4fa","353368","464889"],
	[4.75,"fc8f90","8b5bb1","2c3073","d2c3ff","9996db","ffafc8","675d9e","9a88bf"],
	[5.38,"ffcb96","ba94d4","665dbe","ffc6a0","b9b2e9","ffdeb6","a082ba","c7b1cf"],
	[5.95,"ffe1b1","b5b9ef","535fd2","ffd19b","c9c7eb","fff2db","a29dce","dbcede"],
	[7.30,"dbebfc","66bff7","1766c4","ffe9b8","d3e2fa","fffce9","99bbd8","cedfee"],
	[9.75,"abeafd","25b1ff","0255c5","fff2cf","d1e3ff","fffef7","89b9df","9acaef"],
	[12.7,"9de4ff","079dfb","00399d","fff4dd","cfe5ff","fffef9","5598d9","8fbfeb"],
	[15.6,"b4eaff","0ca4ff","0644b7","fff0c4","d6e5ff","fff9ec","89ade2","a2c9f2"],
	[16.9,"ffd4a6","6ca4ee","3257c7","ffcd82","cdd5fb","fff0d3","a4a5d8","d7c8d3"],
	[17.7,"ff8148","f3708c","4e52be","ff9a55","d0beef","ffac6c","a74b7d","edaba4"],
	[18.3,"ff5125","ea4462","4f399d","ff8245","bf9fdf","ff9145","893777","df8289"],
	[18.8,"ff613e","aa3b8c","373191","ff977a","a193df","ff785c","69377e","ac6997"],
	[19.3,"ef6077","3e389e","201d6f","a6aeff","8d93e6","e96d9e","433579","78589d"],
	[20.0,"6643a1","203886","0b1754","7fafff","7996ec","968dff","343579","545499"],
	[21.5,"3b4994","203880","0e1342","82b4ff","7292e7","78b7ff","283169","3c4881"],
	[24.0,"34498c","222d66","0d1544","9fbfff","7992d9","7eb8ff","252c5e","36417d"]
]
# Sun/moon intensity, ambient irradiance, haze density per km, cloud light
# gain and the fraction of the city that has switched on its lamps.
const EXPOSURE := [
	[.43,.52,.77,.63,1.0], [.36,.50,.9,.63,.98], [.14,.57,1.4,.87,.82],
	[.18,.66,1.56,1.28,.35], [.52,.69,1.45,1.38,.06], [.65,.74,.88,1.48,0.],
	[.75,.76,.63,1.46,0.], [.82,.69,.59,1.57,0.], [.74,.74,.64,1.55,0.],
	[.74,.70,.72,1.73,.06], [.87,.64,.81,1.48,.27], [.82,.6,.86,1.66,.49],
	[.42,.6,.84,1.47,.7], [.2,.56,.77,.94,.89], [.35,.51,.73,.78,.98],
	[.44,.5,.72,.67,1.0], [.43,.52,.77,.63,1.0]
]

var light := DirectionalLight3D.new()
var env := Environment.new()
var sky := ShaderMaterial.new()
var panoramas: Array[Texture2D] = []
var _pair := -1
var time := 0.0
var wind := 0.0
var index := 0
var high := true
var night := 0.0
var sun_dir := Vector3.UP
var moon_dir := Vector3.DOWN
var horizon_color := Color.WHITE
var zenith_color := Color.WHITE
var sun_color := Color.WHITE
var origin := Vector3.ZERO
var beacon := Vector3(64,206,-360)
var _shaft: MeshInstance3D

# Both lenses, all daylight receivers and the environment probe share
# the same linear maps. Only the hour and wind change after setup.
static func bind_clouds(material: ShaderMaterial) -> void:
	material.set_shader_parameter("cloud_base",CLOUD_BASE)
	material.set_shader_parameter("trade_velocity",TRADE_VELOCITY)
	material.set_shader_parameter("cloud_deck",CLOUDS)
	material.set_shader_parameter("loft",LOFT)

func setup(parent: Node3D, camera: Camera3D, start := 0) -> void:
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.radiance_size = Sky.RADIANCE_SIZE_64
	# A cut or a clock scrub must replace all levels of reflected light on
	# the same frame. Incremental convolution kept the previous sun on the
	# banks and bridge soffits for up to a dozen frames after pausing.
	env.sky.process_mode = Sky.PROCESS_MODE_QUALITY
	sky.shader = preload("res://src/world/panorama.gdshader")
	for period in SKIES:
		panoramas.append(load("res://assets/textures/skies/sky_"+period+".jpg"))
	sky.set_shader_parameter("cumulus",preload("res://assets/sky/cumulus.png"))
	bind_clouds(sky)
	sky.set_shader_parameter("weather",preload("res://assets/sky/wind.png"))
	sky.set_shader_parameter("sanctum",beacon)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.15
	env.tonemap_white = 3.2
	env.ssao_radius = 1.17
	env.ssao_intensity = 1.13
	env.ssao_power = 1.3
	env.ssao_detail = .30
	env.ssao_light_affect = .34
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_hdr_threshold = 1.04
	env.glow_hdr_scale = 1.17
	env.glow_hdr_luminance_cap = 6.5
	env.glow_bloom = .013
	env.glow_strength = 1.06
	env.fog_enabled = true
	env.fog_light_energy = .75
	env.fog_sky_affect = 0.
	camera.environment = env
	parent.add_child(light)
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	light.directional_shadow_split_1 = .28
	light.directional_shadow_blend_splits = true
	light.directional_shadow_max_distance = 75
	light.directional_shadow_fade_start = .78
	light.shadow_bias = .026
	light.shadow_normal_bias = .46
	set_detail(true)
	set_period(start)

func set_detail(enabled: bool) -> void:
	high = enabled
	light.shadow_enabled = high
	env.ssao_enabled = high and RenderingServer.get_current_rendering_method()=="forward_plus"
	env.glow_enabled = high
	env.glow_normalized = true
	for i in 7:
		env.set_glow_level(i,[.36,.39,.25,.0,.0,.0,.0][i])
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY if high else Environment.REFLECTION_SOURCE_DISABLED
	sky.set_shader_parameter("fine_brush",high)

func set_origin(offset: Vector3) -> void:
	origin = offset
	sky.set_shader_parameter("bay_origin",origin)
	if not is_instance_valid(_shaft):
		_shaft = MeshInstance3D.new()
		var tube := CylinderMesh.new()
		tube.top_radius = 9.3
		tube.bottom_radius = 3.2
		tube.height = BEACON_HEIGHT
		tube.cap_top = false
		tube.cap_bottom = false
		tube.radial_segments = 32
		_shaft.mesh = tube
		_shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://src/world/shaft.gdshader")
		_shaft.material_override = mat
		light.get_parent().add_child(_shaft)
		_shaft.name = "SanctumRay"
	set_beacon(beacon)

func set_beacon(top: Vector3) -> void:
	beacon = top
	sky.set_shader_parameter("sanctum",beacon)
	if is_instance_valid(_shaft):
		_shaft.position = beacon-origin+Vector3.UP*(BEACON_HEIGHT*.5)

func set_period(period: int) -> void:
	time = posmod(period,4)
	_apply()

func get_hour() -> float:
	return fposmod(6.0+time*6.0,24.0)

func set_hour(hour: float) -> void:
	time = fposmod((hour-6.)/6.,4.)
	_apply()

func set_wind(seconds: float) -> void:
	wind = seconds
	sky.set_shader_parameter("wind",wind)

func drift(dt: float) -> void:
	if dt!=0.0:
		set_wind(wind+dt)

func advance(dt: float) -> void:
	if dt==0.:
		return
	drift(dt)
	time = fposmod(time + dt*4.0/DAY_SECONDS, 4)
	_apply()

static func _colour(row: int, col: int, t: float) -> Color:
	var a := Color(COLOURS[row][col]).srgb_to_linear()
	var b := Color(COLOURS[row+1][col]).srgb_to_linear()
	return a.lerp(b,t).linear_to_srgb()

func _tint(key: String, value: Color) -> void:
	var c := value.srgb_to_linear()
	sky.set_shader_parameter(key,Vector3(c.r,c.g,c.b))

static func sun_at(hour: float) -> Vector3:
	var phase := (hour-6.)*TAU/24.
	return Vector3(cos(phase),sin(phase)*.84+.075,-sin(phase)*.54).normalized()

func _apply() -> void:
	var hour := get_hour()
	var row := 0
	while row+2<COLOURS.size() and hour>COLOURS[row+1][0]:
		row += 1
	var u := smoothstep(COLOURS[row][0],COLOURS[row+1][0],hour)
	var a: Array = EXPOSURE[row]
	var b: Array = EXPOSURE[row+1]
	horizon_color = _colour(row,1,u)
	zenith_color = _colour(row,3,u)
	sun_color = _colour(row,4,u)
	night = lerpf(a[4],b[4],u)
	sun_dir = sun_at(hour)
	moon_dir = -sun_dir
	# The low grazing key hands off to the moon below the horizon. During
	# the handoff the fill carries the shadows across the terminator.
	var moonlight := 1.-smoothstep(-.21,-.012,sun_dir.y)
	var shadow_dir := sun_dir.rotated(Vector3.UP,PI*moonlight)
	shadow_dir.y = maxf(.25,absf(sun_dir.y))
	light.basis = Basis.looking_at(-shadow_dir.normalized(),Vector3.UP)
	var mobile := RenderingServer.get_current_rendering_method()=="gl_compatibility"
	light.light_color = sun_color
	light.light_energy = lerpf(a[0],b[0],u)*lerpf(1.61,1.03,night)*lerpf(.18,1.,absf(moonlight*2.-1.))*(.68 if mobile else 1.)
	env.glow_intensity = lerpf(.4,.91,night)
	env.fog_light_color = _colour(row,8,u)
	env.fog_density = lerpf(a[2],b[2],u)*lerpf(.000425,.000292,smoothstep(.16,.57,sun_dir.y))
	env.ambient_light_color = _colour(row,5,u)
	env.ambient_light_energy = lerpf(a[1],b[1],u)*lerpf(.671,.835,night)*(.76 if mobile else 1.)
	_tint("horizon",horizon_color)
	_tint("middle",_colour(row,2,u))
	_tint("zenith",zenith_color)
	_tint("key_light",sun_color)
	_tint("cloud_lit",_colour(row,6,u))
	_tint("cloud_dark",_colour(row,7,u))
	sky.set_shader_parameter("cloud_gain",lerpf(a[3],b[3],u))
	sky.set_shader_parameter("night",night)
	sky.set_shader_parameter("sun",sun_dir)
	index = int(time)
	var j := (index+1)%4
	if _pair!=index:
		_pair = index
		sky.set_shader_parameter("first_sky",panoramas[index])
		sky.set_shader_parameter("next_sky",panoramas[j])
	sky.set_shader_parameter("phase",smoothstep(0.,1.,time-index))
