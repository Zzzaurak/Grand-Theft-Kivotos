extends RefCounted
## A second lens reflected in the waterline. The camera keeps the main lens's
## roll, pitch and FOV; the vertical flip happens only at sampling time.
const WATER_LAYER := 1 << 19
const OVERSCAN := 1.16
const FLIP := Basis(Vector3.RIGHT,Vector3.DOWN,Vector3.BACK)
var viewport: SubViewport
var lens: Camera3D
var source: Environment
var mirror_env: Environment
var _time := -INF
var _hour := -INF
var _settle := 0

func setup(parent: Node3D, material: ShaderMaterial) -> void:
	viewport = SubViewport.new()
	viewport.name = "HarborReflection"
	viewport.size = Vector2i(512,288)
	# Ripples scatter subpixel features. The reflected lens can drop the
	# smallest triangles while retaining real building and boat silhouettes.
	viewport.mesh_lod_threshold=2.2
	viewport.disable_3d = false
	viewport.use_hdr_2d = true
	viewport.gui_disable_input = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	viewport.positional_shadow_atlas_size = 0
	parent.add_child(viewport)
	lens = Camera3D.new()
	viewport.add_child(lens)
	lens.cull_mask = 1
	lens.current = true
	material.set_shader_parameter("mirror_map",viewport.get_texture())
	material.set_shader_parameter("mirror_radius",1.0/OVERSCAN)

func _environment(env: Environment) -> void:
	if not env:
		return
	if source!=env:
		source = env
		mirror_env = env.duplicate()
		mirror_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		mirror_env.tonemap_exposure = 1.0
		mirror_env.glow_enabled = false
		mirror_env.ssao_enabled = false
		mirror_env.ssil_enabled = false
		mirror_env.ssr_enabled = false
		mirror_env.sdfgi_enabled = false
		mirror_env.volumetric_fog_enabled = false
		lens.environment = mirror_env
	mirror_env.fog_light_color = env.fog_light_color
	mirror_env.fog_density = env.fog_density
	mirror_env.ambient_light_color = env.ambient_light_color
	mirror_env.ambient_light_energy = env.ambient_light_energy
	mirror_env.reflected_light_source = env.reflected_light_source

func update(camera: Camera3D, sea: float, high: bool, elapsed: float, hour: float) -> void:
	var screen := camera.get_viewport().get_visible_rect().size
	var wide := 768 if high else 416
	var dims := Vector2i(wide, roundi(wide*screen.y/maxf(1.0,screen.x)))
	var tr := camera.get_camera_transform()
	tr.basis = FLIP*tr.basis*FLIP
	tr.origin.y = 2.0*sea-tr.origin.y
	var angle := rad_to_deg(2*atan(OVERSCAN*tan(deg_to_rad(camera.fov)*.5)))
	# Retain the completed reflection when reviewing a still photograph. A
	# paused dolly, clock scrub or quality change must wake it independently.
	var still := _time==elapsed and _hour==hour and viewport.size==dims and source==camera.environment
	still = still and lens.global_transform==tr and is_equal_approx(lens.fov,angle)
	still = still and lens.far==camera.far and lens.keep_aspect==camera.keep_aspect and lens.projection==camera.projection
	if still and _settle==0:
		if viewport.render_target_update_mode!=SubViewport.UPDATE_DISABLED:
			viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	_settle = _settle-1 if still else 3
	_time = elapsed
	_hour = hour
	if viewport.size!=dims:
		viewport.size = dims
	_environment(camera.environment)
	lens.global_transform = tr
	lens.far = camera.far
	lens.near = maxf(.04,(camera.global_position.y-sea)*.36)
	lens.keep_aspect = camera.keep_aspect
	lens.projection = camera.projection
	lens.fov = angle
	lens.size = camera.size*OVERSCAN
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
