extends SceneTree
# Drive the actual main scene and UI. These tests are isolated by KIVOTOS_PROFILE and the test database.
var app
var headless := true
var dest := ""

func _initialize():
	if not OS.get_environment("KIVOTOS_PROFILE").begins_with("test_") or not OS.has_environment("KIVOTOS_PORT"):
		printerr("Select an isolated test profile and test API port.")
		quit(2)
		return
	headless = DisplayServer.get_name()=="headless"
	if not headless:
		dest = OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(dest)
	call_deferred("_boot")

func _boot():
	app = preload("res://main.tscn").instantiate()
	root.add_child(app)
	await idle()
	await run()

func run():
	pass

func wait_frames(n: int):
	for tick in n:
		await physics_frame

func idle():
	for tick in 2400:
		await process_frame
		if not app.busy:
			await process_frame
			if not app.busy:
				return
	check(false,"Timeout at "+app.status)

func check(ok: bool, message := "failed"):
	if not ok:
		printerr("FAIL  ",message," / ",app.screen," / ",app.problem)
		quit(1)
		assert(false)

func button(key: String):
	check(app.panel!=null,"missing panel "+key)
	app.panel.choose(key)
	await idle()

func emit_key(code: int, state: bool):
	var action := InputEventKey.new()
	action.keycode = code
	action.physical_keycode = code
	action.pressed = state
	Input.parse_input_event(action)
	Input.flush_buffered_events()

func keypress(code: int, duration := 1):
	emit_key(code,true)
	await wait_frames(duration)
	emit_key(code,false)
	await idle()

func snap(id: String, n := 2):
	await wait_frames(n)
	if not headless:
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png(dest+"/"+id+".png")
	print("INFO ",id," ",app.screen," ",app.session.revision)

func play_collection():
	var ids: Array = app.session.board.history.tapes.duplicate()
	ids.sort()
	check(not ids.is_empty() and app.screen=="archive","missing collection")
	var revision: int = app.session.revision
	var requests: int = app.session.requests
	var background: String = app.sound.track
	await keypress(KEY_TAB)
	check(app.panel.page==1,"tape shelf")
	await snap("collection")
	if ids.size()<10:
		await button("tape_10")
		check(app.screen=="archive","unowned tape")
		await button("tape_"+str(ids.front()))
	else:
		await keypress(KEY_ENTER)
	for id in ids:
		check(app.screen=="tape" and app.panel.tape==app.catalog.tapes[id-1],"incorrect card")
		check(app.panel.length>40,"empty song")
		await snap("tape_%02d"%id,8)
		if not headless:
			check(app.panel.player.playing,"music player is inactive")
		await keypress(KEY_SPACE)
		check(app.panel.paused,"pause music")
		await keypress(KEY_SPACE)
		check(not app.panel.paused,"resume music")
		await keypress(KEY_RIGHT)
	await keypress(KEY_LEFT)
	await keypress(KEY_ESCAPE)
	check(app.screen=="archive" and app.panel.focus=="tape_"+str(ids.back()),"return to selected card")
	check(app.session.revision==revision and app.session.requests==requests,"listening modified save")
	check(app.sound.track==background,"restore music")
	print("PASS ",ids.size()," bonus tracks, pause, skip and return without network calls")

func goodbye():
	app.sound.close(app)
	app.queue_free()
	await process_frame
	await process_frame
	if not headless:
		await create_timer(.12,true,false,true).timeout
	quit(0)
