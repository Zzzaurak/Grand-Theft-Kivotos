extends SceneTree
## Inter-frame time over a moving camera. Keep GPU-only export and disk I/O
## out of the measured interval, but include CPU animation and all subviews.
const Tour = preload("res://src/cinema/CityTour.gd")
const Book = preload("res://src/cinema/ShotBook.gd")
var studio: Tour
var probe := preload("res://tests/FrameProbe.gd").new()

func _initialize():
	if DisplayServer.get_name()=="headless":
		printerr("Run with a graphics device and --disable-vsync.")
		quit(2)
		return
	Engine.max_fps=0
	call_deferred("_run")

func _sample(index: int):
	var start := probe.offscreen
	var t := Book.start(index)+.38
	var intervals := PackedFloat64Array()
	var before := Time.get_ticks_usec()
	for step in range(144):
		studio.seek(t+step/48.)
		await probe.next_frame(self)
		var now := Time.get_ticks_usec()
		if step>=24:
			intervals.append(float(now-before)*.001)
		before=now
	intervals.sort()
	var size := root.get_texture().get_image().get_size()
	print("%s %dx%d %-12s p50 %5.2f  p95 %5.2f  max %5.2f ms  draws %d"%[
		"high" if studio.high else "medium",size.x,size.y,studio.label,
		intervals[60],intervals[114],intervals[119],
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	if probe.offscreen>start: print("INFO ",studio.label," offscreen frames incl. warmup ",probe.offscreen-start)

func _run():
	for high in [true,false]:
		seed(68)
		studio=Tour.new()
		studio.manual=true
		studio.settings={"quality":high}
		root.add_child(studio)
		studio.start_movie()
		for index in [3,6,7,10,14,16,19]:
			await _sample(index)
		studio.free()
		await process_frame
	print("PASS live camera benchmark")
	quit(0)
