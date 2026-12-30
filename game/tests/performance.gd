extends "res://tests/Harness.gd"

var probe := preload("res://tests/FrameProbe.gd").new()

func sample(id: String) -> void:
	var start := probe.offscreen
	for i in 12:
		await probe.next_frame(self)
	var frames := []
	var then := Time.get_ticks_usec()
	for i in 80:
		await probe.next_frame(self)
		var now := Time.get_ticks_usec()
		frames.append(now-then)
		then = now
	frames.sort()
	var pixels := root.get_texture().get_image().get_size()
	print("%14s   %dx%d  p50 %5.2f ms  p95 %5.2f ms  max %5.2f ms    %6d tris  %5d calls"%[id,
		pixels.x,pixels.y,
		frames[40]/1000.0,frames[76]/1000.0,frames.back()/1000.0,Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	if probe.offscreen>start: print("INFO ",id," offscreen frames incl. warmup ",probe.offscreen-start)

func crossing(suffix: String) -> bool:
	await mount("sunny")
	var bay = world.zone.bay
	world.crew.reset_position(bay.roads[0].points[14])
	world.rides.call_ride("car")
	var ride = world.rides.current
	ride.speed = 18.0
	world.landmark = bay.centers.millennium
	var key := InputEventKey.new()
	key.physical_keycode = KEY_W
	key.keycode = KEY_W
	key.pressed = true
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	await sample("ramp"+suffix)
	key.pressed = false
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	return world.zone.id=="millennium" and world.rides.current==ride and world.gps.visible

func promenade(suffix: String) -> bool:
	await mount("sunny")
	var shore = world.zone.bay.waterfront
	var lane: Dictionary=shore.streets.sunny.filter(func(r):return r.axis==Vector3.RIGHT and r.top.z>0).front()
	world.crew.reset_position(lane.top-lane.axis*8.+Vector3.UP*.06)
	world.sky.set_hour(13.2)
	world.yaw=-PI*.5
	world.rides.call_ride("car")
	var car=world.rides.current
	car.speed=15.
	world.landmark=shore.stops.sunny
	var throttle := InputEventKey.new()
	throttle.physical_keycode=KEY_W
	throttle.keycode=KEY_W
	throttle.pressed=true
	Input.parse_input_event(throttle)
	Input.flush_buffered_events()
	await sample("quay"+suffix)
	throttle.pressed=false
	Input.parse_input_event(throttle)
	Input.flush_buffered_events()
	return car==world.rides.current and (car.position-lane.top).dot(lane.axis)>0 and world.gps.visible

func profile(high: bool) -> void:
	root.msaa_3d = Viewport.MSAA_2X if high else Viewport.MSAA_DISABLED
	root.mesh_lod_threshold = .55 if high else 1.
	root.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if high else Viewport.SCREEN_SPACE_AA_FXAA
	options.quality = high

func run():
	if headless:
		printerr("Needs a windowed run")
		quit(1)
		return
	profile(true)
	hud = preload("res://src/ui/Hud.gd").new()
	hud.app = self
	root.add_child(hud)
	await mount("m00")
	await sample("sunny")
	world.sky.light.shadow_enabled = false
	await sample("no_shadow")
	hud.hide()
	await sample("no_hud")
	hud.show()
	await mount("millennium")
	await sample("millennium")
	world.patrol.set_level(4)
	await sample("four stars")
	await mount("m24")
	await sample("boss")
	await mount("club")
	await sample("club")
	for high in [true,false]:
		profile(high)
		var suffix := " high" if high else " medium"
		if not await crossing(suffix):
			printerr("FAIL ramp sample missed the district transition")
			quit(1)
			return
		if not await promenade(suffix):
			printerr("FAIL quay sample missed the arcade")
			quit(1)
			return
		await mount("millennium")
		world.sky.set_period(3)
		world.rides.call_ride("patrol")
		await sample("night"+suffix)
		await mount("m22")
		await sample("bridge"+suffix)
		await mount("m24")
		await sample("core"+suffix)
	world.free()
	await process_frame
	quit(0)
