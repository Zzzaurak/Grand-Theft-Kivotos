extends Node
# Companion for the two packaged players. Exercise the actual running scene only
# when the launcher has explicitly isolated both the guest file and database.
@onready var app = get_parent()

func _ready() -> void:
	var folder := OS.get_environment("KIVOTOS_TEST_DATA")
	if not OS.get_environment("KIVOTOS_PROFILE").begins_with("test_bundle_") \
			or not folder.is_absolute_path() or not DirAccess.dir_exists_absolute(folder) \
			or app.session.profile.path.get_base_dir()!=folder:
		get_tree().quit(3)
		return
	call_deferred("verify")

func idle():
	for frame in 1200:
		await get_tree().process_frame
		if not app.busy:
			await get_tree().process_frame
			if not app.busy:
				return

func fail(reason):
	printerr("PACK TEST FAILED ",reason," ",app.screen," ",app.problem)
	get_tree().quit(1)

func event(key,down):
	var action = InputEventKey.new()
	action.physical_keycode = key
	action.keycode = key
	action.pressed = down
	Input.parse_input_event(action)
	Input.flush_buffered_events()

func keypress(key,frames=1):
	event(key,true)
	for i in frames:
		await get_tree().physics_frame
	event(key,false)
	await idle()

func shot(label):
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		get_tree().root.get_texture().get_image().save_png(OS.get_environment("KIVOTOS_SHOTS")+"/"+label+".png")

func check_exports() -> bool:
	var files := ["assets/fonts/KivotosUI-Medium.otf","assets/fonts/KivotosUI-Black.otf"]
	if not FileAccess.file_exists("res://assets/fonts/OFL.txt"):
		fail("missing font license")
		return false
	if not FileAccess.file_exists("res://assets/textures/LICENSE_CC0.md"):
		fail("missing CC0 notice")
		return false
	for period in preload("res://src/world/Sky.gd").SKIES:
		files.append("assets/textures/skies/sky_"+period+".jpg")
	for surface in preload("res://src/world/Surfaces.gd").PROFILES:
		for channel in ["albedo","normal","roughness"]:
			files.append("assets/textures/surfaces/"+surface+"/"+channel+".jpg")
	var rides := preload("res://src/world/Ride.gd").INFO.keys()
	for atlas in ["bay","promenades"]:
		if not FileAccess.file_exists("res://assets/world/"+atlas+".json"):
			fail("missing road atlas "+atlas)
			return false
	for sky in ["cumulus","loft","trade","wind"]:
		files.append("assets/sky/"+sky+".png")
	for map in ["chart","relief","shore","lamplight","whitecaps","pigment"]:
		files.append("assets/world/"+map+".png")
	for asset in rides+["heli","sweeper","enforcer","bay","uptown","esplanade"]:
		files.append("assets/world/"+asset+".glb")
	for area in app.catalog.District.NAMES:
		files.append("assets/world/"+area+".glb")
		files.append("assets/postcards/"+area+".png")
		if not FileAccess.file_exists("res://assets/world/"+area+".json"):
			fail("area "+area)
			return false
	for i in app.catalog.props.size():
		files.append("assets/props/"+app.catalog.props[i]+".glb")
		files.append("assets/items/%03d.png"%(i+1))
	for actor in app.catalog.names:
		files.append("assets/actors/"+actor+".glb")
		files.append("assets/portraits/"+actor+".png")
	for recording in app.catalog.tapes:
		files.append("assets/audio/"+recording.track+".ogg")
	for id in ["engine","treads","rotor","cannon","door"]+app.sound.VOICES.values():
		files.append("assets/audio/"+id+".wav")
	for file in files:
		if not ResourceLoader.exists("res://"+file):
			fail("asset "+file)
			return false
	return true

func verify_account(saved: String) -> bool:
	var old_key: String = preload("res://src/api/Wire.gd").command_id()
	var new_key: String = preload("res://src/api/Wire.gd").command_id()
	app.panel.choose("register")
	app.panel.username.text = "bundle_"+preload("res://src/api/Wire.gd").command_id().left(8)
	app.panel.password.text = old_key
	app.panel.choose("submit")
	await idle()
	if app.screen!="title" or app.session.account.role!="player" or app.session.slots.is_empty() or app.session.slots[0].saveId!=saved:
		return false
	app.panel.choose("account")
	await idle()
	if app.screen!="account":
		return false
	app.panel.choose("password")
	await idle()
	if app.screen!="password":
		return false
	await shot("password")
	app.panel.edits[0].text = old_key
	app.panel.edits[1].text = new_key
	app.panel.edits[2].text = new_key
	var token: String = app.session.profile.token
	app.panel.choose("submit")
	await idle()
	if app.screen!="account" or app.session.profile.token==token:
		return false
	app.panel.choose("career")
	await idle()
	if app.screen!="career" or not app.panel.report or app.panel.report.overall.runs.firstClears!=1:
		return false
	app.panel.choose("tab3")
	app.panel.choose("hero2")
	app.panel.choose("badge0")
	app.panel.choose("save")
	await idle()
	return app.session.career_card=={"hero":"yuzu","badge":"debut"}

func verify():
	await idle()
	if app.screen!="title" or not app.panel.ready_to_play:
		fail("title")
		return
	await shot("title")
	var restored: bool = app.keys.resolve("field",KEY_9)==KEY_3
	if restored:
		app.panel.choose("career")
		await idle()
		if app.screen!="career" or app.panel.hero!=2 or app.panel.badge!="debut" or app.panel.report.overall.runs.settled!=1:
			fail("career after restart")
			return
		await shot("career")
		await keypress(KEY_ESCAPE)
	else:
		await keypress(KEY_F1)
		if app.screen!="help":
			fail("settings")
			return
		await shot("options")
		app.panel.choose("bindings")
		await idle()
		app.panel.choose("tab_2")
		app.panel.choose("bind_hero3")
		await keypress(KEY_9)
		if app.keys.resolve("field",KEY_9)!=KEY_3:
			fail("custom key")
			return
		await shot("bindings")
		await keypress(KEY_ESCAPE)
		await keypress(KEY_ESCAPE)
	await keypress(KEY_ENTER)
	if restored:
		if app.screen!="play" or app.world.zone.id!="club":
			fail("continue in club")
			return
		await keypress(KEY_P)
	if app.screen!="board" or app.session.board.entries.size()!=53:
		fail("board")
		return
	if app.session.revision==2:
		if not restored or app.session.account.role!="player" or "m00" not in app.session.board.history.cleared:
			fail("persistence")
			return
		app.panel.choose("go_decor")
		await idle()
		if app.screen!="decor" or app.session.workshop.store.size()!=217:
			fail("decor")
			return
		await shot("decor")
		if not check_exports():
			return
		app.open_panel("map")
		await idle()
		app.panel.choose("zone_sunny")
		app.panel.choose("enter")
		await idle()
		await keypress(KEY_M)
		if app.screen!="map" or not app.world or not app.world.zone.bay:
			fail("world map")
			return
		await shot("summer_map")
		app.panel.choose("shore_sunny")
		await idle()
		if app.screen!="play" or not app.world.gps.visible or app.world.zone.bay.waterfront.ramps.size()!=25:
			fail("summer street navigation")
			return
		await shot("summer_road")
		print("PACK PASS persist + account + career + controls + 217 shop items + districts, music and portraits + summer street navigation")
	else:
		await shot("board")
		await keypress(KEY_ENTER)
		if app.screen!="dialogue":
			fail("intro")
			return
		await keypress(KEY_ESCAPE)
		if app.screen!="play":
			fail("world")
			return
		await shot("play")
		await keypress(KEY_9)
		if app.world.crew.selected!=2 or app.world.crew.members.filter(func(actor): return actor.is_visible_in_tree()).size()!=1:
			fail("solo swap")
			return
		for c in [KEY_1,KEY_2,KEY_4]:
			await keypress(c,18)
			await keypress(KEY_Z)
			await keypress(KEY_J,3)
		for n in 55:
			await get_tree().physics_frame
		if app.world.mission.step!="drive":
			fail("relay")
			return
		event(KEY_W,true)
		for i in 290:
			if app.world.mission.step!="drive":
				break
			# A window focus change clears injected held keys in Godot.
			if not Input.is_physical_key_pressed(KEY_W):
				print("Restoring simulated throttle after focus change")
				event(KEY_W,true)
			await get_tree().physics_frame
		event(KEY_W,false)
		await shot("chase")
		await keypress(KEY_Z)
		await keypress(KEY_X)
		for t in 185:
			if app.world.ended:
				break
			if t%7==0:
				await keypress(KEY_Z)
				await keypress(KEY_J,2)
			await get_tree().physics_frame
		await idle()
		if app.screen!="dialogue" or app.session.revision!=2:
			fail("results")
			return
		await keypress(KEY_ESCAPE)
		for i in 36:
			await get_tree().physics_frame
		await shot("results")
		var saved: String = app.session.save_id
		await app.show_title()
		app.panel.choose("account")
		await idle()
		if app.screen!="account" or app.session.account.role!="guest":
			fail("guest account")
			return
		await shot("account")
		if not await verify_account(saved):
			fail("account and career")
			return
		print("PACK PASS native title, mission, settlement + guest binding + password rotation + career card")
	app.close_game()
