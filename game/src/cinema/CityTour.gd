extends Node3D
## A local camera studio built out of the exact scenery of free roam. No new
## game session is required; an open run stays frozen underneath the studio.
signal leaving
const Zone = preload("res://src/world/District.gd")
const SkyRig = preload("res://src/world/Sky.gd")
const Keys = preload("res://src/input/Bindings.gd")
const Viewfinder = preload("res://src/cinema/Viewfinder.gd")
const Book = preload("res://src/cinema/ShotBook.gd")
const Airspace = preload("res://src/cinema/Airspace.gd")
const CityLife = preload("res://src/cinema/CityLife.gd")
const RAIL = preload("res://src/world/Monorail.gd")
enum Mode { FREE, FERRY, DECK, RAILWAY, BLIMP, FILM }
const RATE := [0.,1.,4.,16.,32.]
const VIEWS := ["自由飞行","跟船镜头","登上甲板","天际列车","观光飞艇","潮汐线"]
# Passenger eye in each craft's unscaled deck frame.
const DECK_EYES := [
	Vector3(1.29,3.16,6.91),Vector3(-.81,3.24,7.94),Vector3(1.31,3.47,6.08),
	Vector3(-1.83,3.47,4.06),Vector3(1.4,3.33,7.03),Vector3(-1.27,3.51,6.61),
	Vector3(-1.79,3.37,4.19),Vector3(-1.64,3.8,8.97)
]
var zone := Zone.new()
var sky := SkyRig.new()
var lens := Camera3D.new()
var air := Airspace.new()
var life := CityLife.new()
var overlay := CanvasLayer.new()
var hud := Viewfinder.new()
var keys := Keys.new()
var ink: MeshInstance3D
var inside_game := false
var high := true
var frozen := false
var grabbing := false
var dragging := false
var exporting := false
var auto_light := true
var speed_index := 1
var mode := Mode.FREE
var preset := 0
var vessel := 0
var label := ""
var elapsed := 0.
var reel := 0.
var shot := 0
var turn := 0.
var tilt := -.14
var bank := 0.
var radius := 22.
var wind := Vector3.ZERO
var target_fov := 54.
var time_hold := 0.
var startup := 0.
var photo_file := ""
var announcement := ""
var announce_time := 0.
var settings := {}
var inverted := false
var sensitivity := 1.
var _old_mode: Input.MouseMode
var _old_msaa: Viewport.MSAA
var _old_lod := 1.
var _old_aa: Viewport.ScreenSpaceAA
var manual := false

func _ready() -> void:
	_old_mode = Input.mouse_mode
	var vp := get_viewport()
	_old_msaa = vp.msaa_3d
	_old_lod = vp.mesh_lod_threshold
	_old_aa = vp.screen_space_aa
	sensitivity = settings.get("sensitivity",1.)
	inverted = settings.get("inverse",false)
	high = settings.get("quality",true)
	if not inside_game and not manual:
		var config := ConfigFile.new()
		if config.load("user://arcade-player-settings.cfg")==OK:
			keys.read_from(config)
			sensitivity = config.get_value("controls","sensitivity",1.)
			inverted = config.get_value("controls","inverse",false)
			high = config.get_value("controls","quality",true)
	if DisplayServer.get_name()!="headless":
		vp.mesh_lod_threshold = .55
		vp.msaa_3d = Viewport.MSAA_2X if high else Viewport.MSAA_DISABLED
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if high else Viewport.SCREEN_SPACE_AA_FXAA
	lens.near = .072
	lens.far = 2970
	lens.current = true
	add_child(lens)
	add_child(zone)
	zone.scenic = true
	zone.build("sunny",[],Zone.ZONES)
	# Animated geometry is driven by a single timeline. No free-running
	# AnimationPlayer, shader TIME or decorative tween advances on pause.
	zone.process_mode = Node.PROCESS_MODE_DISABLED
	sky.setup(self,lens,1)
	sky.set_origin(zone.origin)
	sky.set_detail(high)
	sky.set_hour(13.2)
	ink = Zone.Paint.contours(lens)
	if ink: ink.visible = high
	air.build(zone)
	add_child(life)
	life.build(zone)
	add_child(overlay)
	overlay.layer = 56
	overlay.add_child(hud)
	hud.studio = self
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	place(0)
	set_process(not manual)
	if "--film" in OS.get_cmdline_user_args() and not inside_game:
		start_movie()
	present()
	if not inside_game and not manual:
		print("SUMMER BAY / ",zone.bay.tiles.size()," districts / ",zone.harbor.FLEET.size()," craft / ",Book.SHOTS.size()," shots / ",VIEWS[mode])

func _exit_tree() -> void:
	if is_inside_tree():
		var vp := get_viewport()
		vp.msaa_3d = _old_msaa
		vp.mesh_lod_threshold = _old_lod
		vp.screen_space_aa = _old_aa
	Input.mouse_mode = _old_mode

func _point(eye: Vector3,target: Vector3,field: float,roll := 0.) -> void:
	lens.look_at_from_position(eye,target)
	if roll: lens.rotate_object_local(Vector3.BACK,roll)
	lens.fov = field
	target_fov = field

func _free() -> void:
	if mode==Mode.FREE: return
	if mode==Mode.FILM:
		speed_index=0
	mode = Mode.FREE
	var direction := -lens.basis.z
	turn = atan2(-direction.x,-direction.z)
	tilt = asin(clampf(direction.y,-1.,1.))
	bank=lens.rotation.z
	lens.rotation = Vector3(tilt,turn,bank)
	target_fov = lens.fov
	wind = Vector3.ZERO
	label = "自由飞行"

func place(index: int) -> void:
	preset = posmod(index,Book.PRESETS.size())
	var row: Array = Book.PRESETS[preset]
	mode = Mode.FREE
	_point(row[1],row[2],row[3])
	bank=0.
	label = row[0]
	wind = Vector3.ZERO
	turn = lens.rotation.y
	tilt = lens.rotation.x

func jump_to(xz: Vector2) -> void:
	_free()
	var at := Vector3(xz.x,42.,xz.y).clamp(air.MIN,air.MAX)
	while at.y<air.MAX.y-6 and air.blocked(at): at.y+=1.
	lens.position=at+Vector3.UP*4.7
	tilt=-.53
	wind=Vector3.ZERO
	bank=0.
	lens.rotation=Vector3(tilt,turn,bank)
	label=air.place_name(at,zone.NAMES)
	present()

func change_view() -> void:
	match mode:
		Mode.FREE:
			mode=Mode.FERRY
			turn=-.95
			tilt=.29
			radius=22.
		Mode.FERRY:
			mode=Mode.DECK
			turn=-.13
			tilt=-.118
		Mode.DECK:
			mode=Mode.RAILWAY
			turn=.96
			tilt=.32
			radius=19.
		Mode.RAILWAY:
			mode=Mode.BLIMP
			turn=-1.35
			tilt=.19
			radius=54.
		_:
			_free()
			return
	target_fov=64. if mode==Mode.DECK else 48.
	_follow()

func _follow() -> void:
	var afloat := mode in [Mode.FERRY,Mode.DECK]
	var at: Transform3D
	var focus := Vector2(1.4,1.)
	if afloat:
		at=zone.harbor.boat_pose(vessel,elapsed)
		label=zone.harbor.FLEET[vessel][6]
		focus=zone.harbor.follow_frame(vessel)
	elif mode==Mode.BLIMP:
		at=zone.breeze.airship_pose(elapsed)
		label="基沃托斯航空"
		focus.x=-2.3
	else:
		at=RAIL.pose(elapsed,0)
		at.origin+=zone.bay.centers.millennium
		label="千年环线"
	var yaw := atan2(at.basis.z.x,at.basis.z.z)
	var center := at.origin+Vector3.UP*focus.x
	var arm := Vector3(sin(turn+yaw)*cos(tilt),sin(tilt),cos(turn+yaw)*cos(tilt))
	if mode==Mode.DECK:
		var span: Vector3=zone.harbor.FLEET[vessel][5]
		var eye: Vector3 = at*(DECK_EYES[vessel]*span)
		lens.look_at_from_position(eye,eye+arm)
		return
	var pos := center+arm*radius*focus.y
	pos.y=maxf(zone.harbor.sea+.37,pos.y)
	if mode==Mode.RAILWAY:
		# In the return bends the camera floats off the outer rail. In the
		# two narrow bores it rides in front of the cab, hugging the track.
		var line: Vector3 = zone.bay.centers.millennium
		var track := RAIL.rail(RAIL.run_at(elapsed)+10.74)+line+Vector3.UP*1.63
		var open := smoothstep(74.,104.,minf(absf(track.x),absf(at.origin.x)))
		var distance := center.distance_to(pos)
		var shot_yaw := atan2(arm.x,arm.z)
		var down_track := atan2(track.x-center.x,track.z-center.z)
		var pan := lerp_angle(down_track,shot_yaw,open)
		var pitch := lerpf(.02,tilt,open)
		var orbit := Vector3(sin(pan)*cos(pitch),sin(pitch),cos(pan)*cos(pitch))
		var goal := center+orbit*lerpf(track.distance_to(center),distance,open)
		pos=air.travel(track,goal-track) if open>0. else track
		center-=at.basis.z*open*4.7
	elif mode==Mode.BLIMP:
		# Keep clear of a neighbouring roof when orbiting underneath.
		while air.blocked(pos) and pos.y<air.MAX.y:
			pos.y+=1.
	elif air.blocked(pos):
		pos = air.travel(at.origin+Vector3.UP*8.6,pos-at.origin-Vector3.UP*8.6)
	if pos.distance_squared_to(center)>.12:
		lens.look_at_from_position(pos,center)

func frame_print(index: int) -> void:
	# Seek through the normal director, then release the rig. The
	# composition remains a live 3D camera, including its original roll.
	var slot := posmod(index,Book.STILLS.size())
	frozen=true
	auto_light=true
	dragging=false
	grabbing=false
	time_hold=0.
	wind=Vector3.ZERO
	hud.chart_open=false
	hud.help_open=false
	hud.selected=slot
	hud.page=floori(float(slot)/Book.COUNT)
	reel=Book.still_time(slot)
	mode=Mode.FILM
	_film_frame()
	_free()
	auto_light=false
	label=Book.SHOTS[shot][0]
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if hud.visible else Input.MOUSE_MODE_HIDDEN
	present()

func start_movie() -> void:
	grabbing=false
	dragging=false
	hud.chart_open=false
	hud.album_open=false
	hud.help_open=false
	hud.selected=-1
	hud.guides=false
	mode=Mode.FILM
	wind=Vector3.ZERO
	auto_light=true
	frozen=false
	reel=0.
	elapsed=0.
	hud.visible=false
	Input.mouse_mode=Input.MOUSE_MODE_HIDDEN
	_film_frame()
	present()

func _film_frame() -> void:
	var frame := Book.sample(reel,zone.harbor)
	elapsed=frame.elapsed
	shot=frame.index
	label=frame.title
	if auto_light: sky.set_hour(frame.hour)
	_point(frame.eye,frame.target,frame.fov,frame.roll)

func seek(seconds: float) -> void:
	mode=Mode.FILM
	reel=fposmod(seconds,Book.duration())
	_film_frame()
	present()

func next_view(direction: int) -> void:
	if hud.visible and hud.album_open and not grabbing:
		var at := hud.selected
		if at<0 or floori(float(at)/Book.COUNT)!=hud.page:
			at=hud.page*Book.COUNT+(-1 if direction>0 else Book.COUNT)
		frame_print(at+direction)
		return
	if mode in [Mode.FERRY, Mode.DECK]:
		vessel=posmod(vessel+direction,zone.harbor.FLEET.size())
		_follow()
	elif mode==Mode.RAILWAY or mode==Mode.BLIMP:
		turn+=direction*PI*.5
		_follow()
	elif mode==Mode.FILM:
		seek(Book.start(posmod(shot+direction,Book.SHOTS.size())))
	else:
		place(preset+direction)

func set_hour(value: float) -> void:
	auto_light=false
	speed_index=0
	sky.set_hour(value)

func _held(code: int) -> float:
	return 1. if keys.down(Keys.FLIGHT,code) else 0.

func _fly(dt: float,axes: Vector3) -> void:
	bank=wrapf(bank+(_held(KEY_Z)-_held(KEY_X))*dt*.76,-PI,PI)
	lens.rotation=Vector3(tilt,turn,bank)
	var velocity := lens.basis.x*axes.x-lens.basis.z*axes.z+Vector3.UP*axes.y
	var height := smoothstep(6,110,lens.position.y)
	var speed := lerpf(11.,35.,height)
	if _held(KEY_SHIFT)>0: speed*=4.6
	if _held(KEY_CTRL)>0: speed=1.65
	wind=wind.lerp(velocity.limit_length()*speed,1.-exp(-dt*9.6))
	if wind.length_squared()>.0001:
		lens.position=air.travel(lens.position,wind*dt)
		if velocity:
			label=air.place_name(lens.position,zone.NAMES)

func _process(dt: float) -> void:
	if exporting: return
	dt=minf(.0667,dt)
	startup+=dt
	announce_time=maxf(0,announce_time-dt)
	var axes := Vector3(_held(KEY_D)-_held(KEY_A),_held(KEY_E)-_held(KEY_Q),_held(KEY_W)-_held(KEY_S))
	if (axes or _held(KEY_Z)>0. or _held(KEY_X)>0.) and startup>.27:
		_free()
	elif startup<=.27:
		axes=Vector3.ZERO
	var forward := _held(KEY_RIGHT)-_held(KEY_LEFT)
	time_hold = time_hold+dt if forward else 0.
	if time_hold>.29: set_hour(sky.get_hour()+forward*dt*3.)
	if not frozen:
		elapsed+=dt
		if mode==Mode.FILM:
			reel=fposmod(reel+dt,Book.duration())
			_film_frame()
		elif speed_index:
			sky.advance(dt*RATE[speed_index])
	if mode!=Mode.FILM:
		lens.fov=lerpf(lens.fov,target_fov,1.-exp(-dt*12.))
		if mode==Mode.FREE:
			lens.position=air.recover(lens.position)
			_fly(dt,axes)
		else: _follow()
	present()

func present() -> void:
	sky.set_wind(elapsed)
	zone.present(elapsed,sky,lens)
	life.animate(elapsed,sky.night,lens)
	if mode==Mode.FREE:
		# A moving body can reach a hovering lens while the operator is
		# stationary. Resolve it against this frame, then realign the mirror.
		air.nearby(lens.position,life,elapsed)
		var position_now := air.recover(lens.position)
		if not position_now.is_equal_approx(lens.position):
			lens.position=position_now
			zone.harbor.animate(elapsed,sky,lens)
	else:
		air.moving.clear()
	if hud.visible: hud.queue_redraw()

func toggle_overlay() -> void:
	hud.visible=not hud.visible
	if not grabbing:
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if hud.visible else Input.MOUSE_MODE_HIDDEN

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_inside_tree() and not manual:
		wind=Vector3.ZERO
		dragging=false
		hud.dragging=false
		if hud.scrubbing: frozen=hud.saved_freeze
		hud.scrubbing=false
		if grabbing:
			grabbing=false
			Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func _input(event: InputEvent) -> void:
	if not inside_game and not manual:
		handle(event)

func handle(event: InputEvent) -> void:
	if exporting: return
	if event is InputEventKey and event.echo: return
	if hud.visible and not grabbing and hud.pointer(event):
		if event is InputEventMouseButton and not event.pressed: dragging=false
		return
	if event is InputEventMouseMotion:
		if dragging or grabbing:
			if mode==Mode.FILM: _free()
			var gain := .0028*sensitivity*clampf(target_fov/56.,.32,1.65)
			turn -= event.relative.x*gain
			tilt = clampf(tilt+event.relative.y*gain*(-1 if (mode in [Mode.FREE,Mode.DECK])!=inverted else 1),-1.547,1.547)
		return
	if event is InputEventMouseButton:
		if event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			dragging = event.pressed
			return
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
			var delta: float = (1. if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1.)*event.factor
			if mode==Mode.FILM: _free()
			if mode in [Mode.FREE,Mode.DECK]:
				target_fov=clampf(target_fov+delta*3.5,17.,86.)
			elif mode==Mode.BLIMP:
				radius=clampf(radius+delta*4.,30.5,124.)
			else:
				radius=clampf(radius+delta*1.6,10.2,31.)
			return
	if not (event is InputEventKey or event is InputEventMouseButton) or not event.is_pressed():
		return
	var code := keys.resolve(Keys.FLIGHT,Keys.physical(event))
	if code: act(code)

func act(code: int) -> void:
	if exporting: return
	match code:
		KEY_ESCAPE:
			if inside_game: leaving.emit()
			else: get_tree().quit()
		KEY_F11:
			var state := DisplayServer.window_get_mode()
			var full := state not in [DisplayServer.WINDOW_MODE_FULLSCREEN,DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
			if inside_game:
				get_parent().option("fullscreen",full)
			else:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if full else DisplayServer.WINDOW_MODE_WINDOWED)
		KEY_SPACE:
			frozen=not frozen
			if frozen:
				wind=Vector3.ZERO
				target_fov=lens.fov
		KEY_H: toggle_overlay()
		KEY_C:
			_free()
			bank=0.
			lens.rotation=Vector3(tilt,turn,bank)
		KEY_V:
			if not hud.visible: toggle_overlay()
			hud.guides=not hud.guides
		KEY_M,KEY_B:
			if not hud.visible: toggle_overlay()
			if grabbing: act(KEY_G)
			hud.help_open=false
			dragging=false
			if code==KEY_M:
				hud.chart_open=not hud.chart_open
				hud.album_open=false
			else:
				hud.album_open=not hud.album_open
				hud.chart_open=false
				if hud.album_open and mode==Mode.FILM:
					hud.page=floori(float(shot)/Book.COUNT)
		KEY_TAB: change_view()
		KEY_LEFT: set_hour(sky.get_hour()-.25)
		KEY_RIGHT: set_hour(sky.get_hour()+.25)
		KEY_UP: next_view(-1)
		KEY_DOWN: next_view(1)
		KEY_T:
			if mode==Mode.FILM:
				auto_light=not auto_light
				if auto_light: _film_frame()
			else:
				speed_index=posmod(speed_index+1,RATE.size())
		KEY_R:
			if mode==Mode.FILM:
				_free()
				if not hud.visible: toggle_overlay()
			else: start_movie()
		KEY_G:
			grabbing=not grabbing
			Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if grabbing else (
				Input.MOUSE_MODE_VISIBLE if hud.visible else Input.MOUSE_MODE_HIDDEN)
		KEY_F2: photograph()

func photograph(folder := "user://wallpapers") -> void:
	if exporting or DisplayServer.get_name()=="headless": return
	exporting=true
	var record := SubViewport.new()
	record.name="Print"
	record.size=Vector2i(3840,2160)
	record.msaa_3d=Viewport.MSAA_2X
	record.gui_disable_input=true
	record.mesh_lod_threshold=.42
	record.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(record)
	var copy := Camera3D.new()
	record.add_child(copy)
	copy.environment=sky.env
	copy.global_transform=lens.global_transform
	copy.fov=lens.fov
	copy.far=lens.far
	copy.near=lens.near
	copy.current=true
	# Sharing the world keeps every pose fixed. The 2D viewfinder lives on
	# the outer viewport and cannot enter the photograph.
	for pass_index in 2:
		record.render_target_update_mode=SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
	var picture := record.get_texture().get_image()
	record.queue_free()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var stamp := Time.get_datetime_string_from_system().replace(":","-")
	var file := folder+"/Bay-"+stamp+"-"+str(Time.get_ticks_msec())+".png"
	if picture and picture.save_png(file)==OK:
		photo_file=ProjectSettings.globalize_path(file)
		announcement="已保存 4K 壁纸   /   "+photo_file
		print("PHOTO ",photo_file)
	else:
		announcement="壁纸保存失败，请检查存储空间"
	announce_time=4.0
	exporting=false
