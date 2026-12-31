extends SceneTree
## Deterministic lens, collision, clock and real viewport tests.
const Tour := preload("res://src/cinema/CityTour.gd")
const Book := preload("res://src/cinema/ShotBook.gd")
const SkyRig := preload("res://src/world/Sky.gd")
const Fireworks := preload("res://src/world/RiverLights.gd")
const Bindings := preload("res://src/input/Bindings.gd")
var film: Tour
var errors := 0
var checks := 0

func _initialize():
	call_deferred("_run")

func check(value: bool, why: String) -> void:
	checks+=1
	if not value:
		errors+=1
		if errors<18: printerr("FAIL studio ",why)

func _input_key(keycode: int) -> void:
	var key := InputEventKey.new()
	key.physical_keycode=keycode
	key.pressed=true
	film.handle(key)

func _controls() -> void:
	var start_hour := film.sky.get_hour()
	var start_time := film.elapsed
	_input_key(KEY_UP)
	check(film.label=="海湾云影","cloud lookout accessible from the first station")
	check(film.sky.get_hour()==start_hour and film.elapsed==start_time,"camera does not move either clock")
	var marker := film.hud._map_point(film.lens.position)
	check(film.hud._chosen(marker)==film.preset,"cloud lookout selectable on the chart")
	_input_key(KEY_DOWN)
	check(film.preset==0,"original first station is preserved")
	var was_shown := film.hud.visible
	_input_key(KEY_H)
	check(film.hud.visible!=was_shown,"hide the finder")
	_input_key(KEY_H)
	film.set_hour(23.94)
	_input_key(KEY_RIGHT)
	check(is_equal_approx(film.sky.get_hour(),.19),"midnight wrap")
	_input_key(KEY_LEFT)
	check(is_equal_approx(film.sky.get_hour(),23.94),"rewind across midnight")
	_input_key(KEY_T)
	film._process(.06)
	check(film.sky.get_hour()>23.94,"resume clock")
	_input_key(KEY_SPACE)
	var now := film.elapsed
	var hour := film.sky.get_hour()
	var ride := (film.life.vehicles[0].model as Node3D).global_transform
	var boat := film.zone.harbor.boats[0].global_transform
	var rail := (film.zone.bay.tiles.millennium.train.cars[1] as Node3D).global_transform
	var chair := film.zone.gondolas[3].global_transform
	var before := film.lens.position
	film._fly(.06,Vector3(0,1,0))
	film._process(.06)
	check(film.lens.position.y>before.y,"frozen world, movable lens")
	check(film.elapsed==now and film.sky.wind==now and film.sky.get_hour()==hour,"time is frozen")
	check(ride.is_equal_approx(film.life.vehicles[0].model.global_transform),"traffic is frozen")
	check(boat.is_equal_approx(film.zone.harbor.boats[0].global_transform),"ferry is frozen")
	check(rail.is_equal_approx(film.zone.bay.tiles.millennium.train.cars[1].global_transform),"rail is frozen")
	check(chair.is_equal_approx(film.zone.gondolas[3].global_transform),"ferris wheel is frozen")
	var cursor := InputEventMouseButton.new()
	cursor.position=film.hud.RANGE.get_center()+Vector2(film.hud.RANGE.size.x*.25,0.)
	cursor.button_index=MOUSE_BUTTON_LEFT
	cursor.pressed=true
	film.handle(cursor)
	cursor.pressed=false
	film.handle(cursor)
	check(film.frozen and is_equal_approx(film.sky.get_hour(),18.) and film.elapsed==now,"time scrub under pause")
	_input_key(KEY_V)
	check(film.hud.guides,"optional composition lines")
	_input_key(KEY_M)
	check(film.hud.chart_open,"open real bay chart")
	cursor.position=film.hud._map_point(film.Book.PRESETS[5][1])
	cursor.pressed=true
	film.handle(cursor)
	cursor.pressed=false
	film.handle(cursor)
	check(film.preset==5 and not film.hud.chart_open,"select a marked city lens from the map")
	_input_key(KEY_M)
	cursor.position=film.hud._map_point(Vector3(178.,0.,122.))
	cursor.pressed=true
	film.handle(cursor)
	cursor.pressed=false
	film.handle(cursor)
	check(absf(film.lens.position.x-178.)<.01 and film.frozen,"jump above a custom point while paused")
	film.bank=.67
	_input_key(KEY_C)
	check(film.bank==0. and film.frozen,"level the camera")
	_input_key(KEY_TAB)
	check(film.mode==Tour.Mode.FERRY,"enter ferry chase")
	_input_key(KEY_UP)
	check(film.vessel==film.zone.harbor.FLEET.size()-1,"previous vessel")
	_input_key(KEY_DOWN)
	check(film.vessel==0,"cycle through all ships")
	_input_key(KEY_TAB)
	check(film.mode==Tour.Mode.DECK,"passenger camera")
	for index in film.zone.harbor.FLEET.size():
		film.vessel=index
		film._follow()
		film.present()
		check(not film.air.blocked(film.lens.position),"on deck "+str(index))
	_input_key(KEY_TAB)
	check(film.mode==Tour.Mode.RAILWAY,"enter rail chase")
	_input_key(KEY_TAB)
	check(film.mode==Tour.Mode.BLIMP and not film.air.blocked(film.lens.position),"follow airship")
	_input_key(KEY_TAB)
	check(film.mode==Tour.Mode.FREE and film.frozen,"return to frozen free flight")
	check(film.keys.assign(Bindings.FLIGHT,KEY_SPACE,KEY_F12),"rebind freeze")
	_input_key(KEY_F12)
	film._process(.05)
	check(film.elapsed>now,"resume from reassigned key")
	film.keys.reset()
	_input_key(KEY_R)
	check(film.mode==Tour.Mode.FILM and not film.hud.visible,"director mode")
	_input_key(KEY_DOWN)
	check(film.shot==1 and is_equal_approx(film.reel,Book.start(1)),"skip to next cut")
	_input_key(KEY_SPACE)
	var shot_time := film.reel
	var angle := film.lens.transform
	film._process(.05)
	check(film.reel==shot_time and film.lens.transform==angle,"freeze tracking shot")
	_input_key(KEY_H)
	var swipe := InputEventMouseButton.new()
	swipe.button_index=MOUSE_BUTTON_LEFT
	swipe.position=film.hud.TRANSPORT.get_center()
	swipe.pressed=true
	film.handle(swipe)
	swipe.pressed=false
	film.handle(swipe)
	check(film.frozen and absf(film.reel-Book.duration()*.5)<.01,"seek the paused timeline by mouse")
	_input_key(KEY_LEFT)
	check(not film.auto_light,"override lighting cue")
	_input_key(KEY_T)
	check(film.auto_light,"restore lighting cue")
	_input_key(KEY_R)
	check(film.mode==Tour.Mode.FREE and film.hud.visible,"leave director mode")

func _click(at: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	var pointer := InputEventMouseButton.new()
	pointer.button_index=button
	pointer.position=at
	pointer.pressed=true
	film.handle(pointer)
	pointer.pressed=false
	film.handle(pointer)

func _album() -> void:
	var panel := film.hud
	check(Book.STILLS.size()==Book.COUNT*Book.PAGES and Book.STILLS.size()==Book.SHOTS.size(),"each cut has one print")
	check(panel.FILMSTRIP.get_width()==Book.CELL.x*Book.COUNT and panel.FILMSTRIP.get_height()==Book.CELL.y*Book.PAGES,
			"atlas fits the live frames")
	check(film.keys.assign(Bindings.FLIGHT,KEY_B,KEY_F10),"album rebind")
	_input_key(KEY_B)
	check(not panel.album_open,"unbound default")
	_input_key(KEY_M)
	_input_key(KEY_F10)
	check(panel.album_open and not panel.chart_open,"album replaces the open map")
	_click(panel.ALBUM.get_center(),MOUSE_BUTTON_WHEEL_DOWN)
	check(panel.page==1 and panel.album_open,"page without camera zoom")
	_input_key(KEY_UP)
	check(film.shot==9 and film.frozen and panel.album_open,"browse back from a fresh page")
	_input_key(KEY_DOWN)
	check(film.shot==10 and panel.page==2,"next page by keyboard")
	_input_key(KEY_F10)
	for i in Book.STILLS.size():
		_input_key(KEY_F10)
		_click(panel._tab_box(floori(float(i)/Book.COUNT)).get_center())
		_click(panel._slot_box(i%Book.COUNT).get_center())
		var cue := Book.sample(Book.still_time(i),film.zone.harbor)
		var direction: Vector3 = cue.eye.direction_to(cue.target)
		check(panel.selected==i and film.mode==Tour.Mode.FREE and film.frozen and not panel.album_open,
				"detach print "+str(i))
		check(film.shot==i and film.label==cue.title and is_equal_approx(film.sky.get_hour(),Book.still_hour(i)),
				"caption and light "+str(i))
		check(film.lens.position.distance_to(cue.eye)<.003 and direction.dot(-film.lens.basis.z)>.99999
				and is_equal_approx(film.lens.fov,cue.fov),"print matches the shot "+str(i))
		check(is_equal_approx(film.elapsed,cue.elapsed),"same absolute motion clock "+str(i))
		var pose := film.lens.transform
		film._process(1./30.)
		check(pose.is_equal_approx(film.lens.transform) and film.frozen,"frozen camera after choice "+str(i))
	_click(panel.HELP.get_center())
	check(panel.help_open,"expanded key legend")
	_click(panel.HELP.get_center())
	check(not panel.help_open,"collapse legend")
	_input_key(KEY_SPACE)
	check(not film.frozen and film.speed_index==0,"resume actors under locked light")
	film.keys.reset()
	print("INFO album / ",Book.STILLS.size()," real, detached cameras / mouse, rebind, arrows and clock")

func _display() -> void:
	var show: Fireworks=film.zone.breeze.display
	check(is_equal_approx(Fireworks.strength(24.),Fireworks.strength(.0)),"flower light crosses midnight")
	check(Fireworks.strength(1.)==0. and Fireworks.strength(13.)==0. and Fireworks.strength(22.)==1.,
			"river show belongs to the evening")
	for row in Fireworks.CUES:
		check(absf(Fireworks.age(Fireworks.DOWNBEAT+row[0]+.3,row[0])-.3)<.001,"bloom phase")
		check(absf(Fireworks.age(113.81,row[0])-Fireworks.age(113.81+Fireworks.PERIOD,row[0]))<.001,
				"cycle join")
	film.frame_print(19)
	var seconds := film.elapsed
	check(show.visible and film.sky.get_hour()>22.,"last print is on the night river")
	var ages := []
	if DisplayServer.get_name()!="headless":
		for shell in show.ribbons:
			if shell.visible: ages.append(shell.get_instance_shader_parameter("age"))
		check(ages.size()==3,"three overlapping shells at the final composition")
		for group in film.life.neighbours.parties:
			check(group[4].rig and group[4].shadow,"two foot contacts on "+str(group[0].name))
	film.set_hour(11.)
	film.present()
	check(not show.visible and film.elapsed==seconds,"hide fireworks during daytime scrub")
	film.set_hour(23.)
	film.present()
	check(show.visible and film.elapsed==seconds,"scrub back to the same motion pose")
	var again := []
	for shell in show.ribbons:
		if shell.visible: again.append(shell.get_instance_shader_parameter("age"))
	check(ages==again,"identical glints after restoring the light")

func _clearance() -> void:
	var air := film.air
	for i in Book.PRESETS.size():
		film.place(i)
		check(not air.blocked(film.lens.position),"obstructed preset "+film.label)
	var p := air.travel(Vector3(0,2,3),Vector3.DOWN*8.)
	check(p.y>0 and p.y<.6,"street deck")
	var q := air.travel(Vector3(124,15,303),Vector3.DOWN*30.)
	check(q.y>film.zone.harbor.sea,"waterline")
	check(air.blocked(Vector3(64,126,-360)),"sanctum core")
	check(air.blocked(Vector3(96,111,-360)) and air.blocked(Vector3(64,109,-388)),
			"two separate open rings around the Sanctum")
	check(not air.blocked(Vector3(64,114,-391)),"fly above the ring")
	check(air.blocked(Vector3(238.809,29.67,-275)),"archive tilted orbit")
	var high := Vector3(96,117,-360)
	check(air.travel(high,Vector3.DOWN*12.).y>112.,"fast descent stops at the outer rail")
	var vehicle: Node3D=film.life.vehicles[0].model
	var obstacle := vehicle.global_position+Vector3.UP*.68
	air.nearby(obstacle,film.life,film.elapsed)
	check(air.blocked(obstacle) and not air.blocked(air.recover(obstacle)),"escape a moving vehicle")
	var railcar := film.RAIL.pose(0.)
	railcar.origin+=film.zone.bay.centers.millennium
	var inside := railcar.origin+Vector3.UP
	air.nearby(inside,film.life,0.)
	check(air.blocked(inside) and not air.blocked(air.recover(inside)),"escape a moving train")
	air.moving.clear()
	var last := Vector3.ZERO
	var bearing := Vector3.FORWARD
	var max_pan := 0.
	var max_shadow_speed := 0.
	var previous_deck := Vector2.ZERO
	var previous_altitude := 0.
	var part := -1
	var sea := film.zone.harbor
	for frame in range(int(Book.duration()*30)):
		var t := frame/30.
		var sample := Book.sample(t,sea)
		film.zone.breeze.airship.transform=film.zone.breeze.airship_pose(sample.elapsed)
		for j in sea.boats.size():
			sea.boats[j].transform=sea.boat_pose(j,sample.elapsed)
		var pos: Vector3 = sample.eye
		# The frame's cast and traffic are evaluated at the shot's local
		# in-point. Film time alone would offset both ferry and train.
		if pos.y<23.:
			for bus in film.life.vehicles:
				bus.model.transform=film.life.car_pose(bus,sample.elapsed)
			for person in film.life.pedestrians:
				var dist: float=person.dist+sample.elapsed*person.speed*person.dir
				person.node.visible=true
				person.node.position=film.life.Crowd.sidewalk(person,dist)
		air.nearby(pos,film.life,sample.elapsed)
		check(pos.is_finite() and not air.blocked(pos),"camera clearance at %.3f"%t)
		check(sample.fov>=21. and sample.fov<=80. and pos.distance_to(sample.target)>.2,"optics at %.3f"%t)
		var look := pos.direction_to(sample.target)
		# At sea level the moving footprint follows both the solar sweep
		# and the wind. A smooth camera alone cannot rule out racing shade.
		var sun := SkyRig.sun_at(sample.hour)
		var deck := Vector2(sun.x,sun.z)*(SkyRig.CLOUD_BASE/maxf(.15,sun.y))
		deck-=SkyRig.TRADE_VELOCITY*float(sample.elapsed)
		if sample.index==part and minf(previous_altitude,sun.y)>.33:
			max_shadow_speed=maxf(max_shadow_speed,deck.distance_to(previous_deck)*30.)
		previous_altitude=sun.y
		previous_deck=deck
		if sample.index==part:
			check(pos.distance_to(last)<2.6,"unmarked camera cut %.3f"%t)
			max_pan=maxf(max_pan,rad_to_deg(bearing.angle_to(look))*30.)
		last=pos
		bearing=look
		part=sample.index
	air.moving.clear()
	check(part==Book.SHOTS.size()-1 and Book.sample(Book.duration(),sea).index==0,"complete loop")
	check(max_pan<30.,"camera turned more than one degree in one 30 fps frame")
	check(max_shadow_speed>.1 and max_shadow_speed<8.,"within-shot shadow velocity")
	print("INFO cloud deck / peak sea-level shadow speed %.2f m/s"%max_shadow_speed)
	print("INFO safe path at 30 fps / ",int(Book.duration()*30)," positions / ",Book.SHOTS.size(),
			" shots / fastest pan %.2f deg/s"%max_pan)

static func _overlap(a: Transform3D,b: Transform3D) -> bool:
	# Conservative footprint including Toramaru's 2.38 m wide tracks,
	# mirrors and the longest delivery van's bumpers.
	var d := a.origin-b.origin
	if absf(d.y)>1.71 or d.length_squared()>32.: return false
	var parallel := absf(a.basis.z.dot(b.basis.z))
	var across := absf(a.basis.x.dot(b.basis.z))
	var length := 2.39*(1.+parallel)+1.20*across
	var width := 1.20*(1.+parallel)+2.39*across
	return (absf(d.dot(a.basis.z))<length and absf(d.dot(b.basis.z))<length and
		absf(d.dot(a.basis.x))<width and absf(d.dot(b.basis.x))<width)

func _traffic() -> void:
	# The full arterial set repeats every headway. Four headways sweep
	# all junctions of the slowest local cars. Never test just the still.
	var fleet: Array=film.life.vehicles
	var tank = fleet.filter(func(v):return v.model.style=="heavy").front()
	film.life.animate(12.5,0.,film.lens)
	var belt: float=tank.model.treads[0].uv1_offset.y
	film.life.animate(12.55,0.,film.lens)
	check(not is_equal_approx(tank.model.treads[0].uv1_offset.y,belt),"tracks roll with distance")
	film.life.animate(12.5,0.,film.lens)
	check(is_equal_approx(tank.model.treads[0].uv1_offset.y,belt),"rewind restores tread position")
	var observations := 0
	var contacts := 0
	for t in 352:
		var poses: Array[Transform3D]=[]
		var at: float = t*film.life.HEADWAY/88.
		for bus in fleet:
			var pose := film.life.car_pose(bus,at)
			for other in poses:
				if _overlap(pose,other):
					contacts+=1
			poses.append(pose)
		observations+=poses.size()
	check(contacts==0,"cinema traffic overlaps "+str(contacts))
	print("INFO traffic schedule / ",observations," poses / ",contacts," overlapping pairs")

func _chases() -> void:
	var sea := film.zone.harbor
	var sky := film.zone.breeze
	film.place(0)
	var observations := 0
	var worst := 0.
	for mode in [Tour.Mode.FERRY,Tour.Mode.DECK,Tour.Mode.RAILWAY,Tour.Mode.BLIMP]:
		film.change_view()
		var ships: bool = mode==Tour.Mode.FERRY or mode==Tour.Mode.DECK
		var length: int = sea.FLEET.size() if ships else 1
		for k in length:
			film.vessel=k
			var period: float = TAU/absf(sea.FLEET[k][3]) if ships else (
				TAU/sky.CRUISE_RATE if mode==Tour.Mode.BLIMP else film.RAIL.PERIOD/film.RAIL.SPEED)
			var previous := Vector3.ZERO
			var steps := ceili(period*8.)
			for j in range(steps+1):
				var t := j*period/steps
				film.elapsed=t
				sky.airship.transform=sky.airship_pose(t)
				if ships:
					for v in sea.boats.size():
						sea.boats[v].transform=sea.boat_pose(v,t)
				film._follow()
				var point := film.lens.position
				if j>0: worst=maxf(worst,point.distance_to(previous)*steps/period)
				previous=point
				observations+=1
				check(point.is_finite() and not film.air.blocked(point),"blocked chase "+film.label+" %.2f"%t)
	check(worst<48.0,"unexpected discontinuity in a chase")
	print("INFO chase loops / ",observations," frames / max %.2f metres per second"%worst)

func _pause_plate() -> PackedByteArray:
	var picture := root.get_texture().get_image()
	picture.resize(320,180,Image.INTERPOLATE_BILINEAR)
	return picture.get_data()

func _stillness():
	film.start_movie()
	film.frozen=true
	var largest := 0.
	for i in Book.SHOTS.size():
		film.seek(Book.start(i)+.52*Book.SHOTS[i][1])
		for j in 6:
			film._process(1./30.)
			await RenderingServer.frame_post_draw
		var a := _pause_plate()
		for j in 3:
			film._process(1./30.)
			await RenderingServer.frame_post_draw
		var b := _pause_plate()
		var error := 0
		for j in range(0,a.size(),7):
			error+=absi(int(a[j])-int(b[j]))
		var mean := error/ceilf(a.size()/7.)
		largest=maxf(largest,mean)
		check(mean<.42,"paused frame changed at "+film.label)
	print("INFO paused across ",Book.SHOTS.size()," shots / maximum sampled mean channel error ",largest)

func _revisit() -> void:
	# Compare a real director frame with the same mark reopened from the
	# contact sheet after moving a different camera across town.
	var peak := 0.
	for index in [4,6,9,13,17,19]:
		film.start_movie()
		film.seek(Book.still_time(index))
		for k in 6: await RenderingServer.frame_post_draw
		var first := _pause_plate()
		film.seek(Book.start((index+5)%Book.SHOTS.size()))
		for k in 4: await RenderingServer.frame_post_draw
		film.frame_print(index)
		for k in 6: await RenderingServer.frame_post_draw
		var copy := _pause_plate()
		var error := 0.
		for i in range(0,first.size(),5):
			error+=absf(first[i]-copy[i])
		var mean := error/ceilf(first.size()/5.)
		peak=maxf(peak,mean)
		check(mean<.62,"recalled light or pose changed at "+film.label)
	print("INFO six live album returns / peak channel difference ",peak)

func _capture() -> void:
	film.start_movie()
	film.seek(Book.start(2)+2.)
	film.frozen=true
	for i in 4: await RenderingServer.frame_post_draw
	var before := root.get_texture().get_image()
	var first := before.get_data()
	for i in 3: await RenderingServer.frame_post_draw
	var still := root.get_texture().get_image().get_data()
	var diff := 0
	for i in range(0,first.size(),53):
		diff+=absi(int(first[i])-int(still[i]))
	var mae := float(diff)/ceilf(first.size()/53.)
	print("INFO static image mean channel error ",mae)
	check(mae<.42,"temporal stability of a paused frame")
	var dest := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args() else "user://test-photos"
	film.toggle_overlay()
	await film.photograph(dest)
	var image := Image.load_from_file(film.photo_file)
	check(image and image.get_size()==Vector2i(3840,2160),"4K output without the viewfinder")
	if image:
		before.resize(144,81,Image.INTERPOLATE_LANCZOS)
		image.resize(144,81,Image.INTERPOLATE_LANCZOS)
		var distance := 0.
		for y in 81:
			for x in 144:
				var a := before.get_pixel(x,y)
				var b := image.get_pixel(x,y)
				distance+=absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b)
		print("INFO photograph vs. live view ",distance/(144*81*3))
		check(distance/(144*81*3)<.055,"same perspective in the photo")
	film.toggle_overlay()
	film.set_hour(22.)
	film.present()
	for i in 4: await RenderingServer.frame_post_draw
	var after := root.get_texture().get_image().get_data()
	var daylight_delta := 0
	for i in range(0,first.size(),53):
		daylight_delta+=absi(int(first[i])-int(after[i]))
	check(daylight_delta/ceilf(first.size()/53.)>4.,"day to night illumination on the same vista")

func _run():
	film=Tour.new()
	film.manual=true
	root.add_child(film)
	check(film.zone.bay.tiles.size()==6 and film.zone.gondolas.size()==24,"complete bay")
	var tanks := film.life.vehicles.filter(func(v):return v.model.style in ["light","heavy"])
	check(tanks.size()*2>film.life.vehicles.size() and tanks.all(func(v):return not v.model.treads.is_empty()),"tracked traffic majority")
	check(film.life.pedestrians.size()==80 and film.life.vehicles.size()>=55,"street population")
	check(film.zone.harbor.boats.size()==film.zone.harbor.FLEET.size(),"all ferries")
	_controls()
	_album()
	_display()
	_clearance()
	_traffic()
	_chases()
	if DisplayServer.get_name()!="headless":
		await _stillness()
		await _revisit()
		await _capture()
	film.free()
	await process_frame
	if not errors:
		print("PASS city studio / ",checks," checks / safe lenses, time, pause, follow and director")
	quit(1 if errors else 0)
