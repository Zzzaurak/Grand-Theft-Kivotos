extends Node

const Keys = preload("res://src/input/Bindings.gd")
const ResumeStore = preload("res://src/api/ResumeStore.gd")
const WorldResume = preload("res://src/world/WorldResume.gd")
const Session = preload("res://src/api/Session.gd")
const Catalog = preload("res://src/Catalog.gd")
const Sound = preload("res://src/Sound.gd")
const World = preload("res://scenes/world/World.tscn")
const CityTour := preload("res://src/cinema/CityTour.gd")
const Backdrop = preload("res://scenes/world/Backdrop.tscn")
const PANELS := {
	"password":preload("res://scenes/title/Password.tscn"),
	"career":preload("res://scenes/hub/Career.tscn"),
	"account":preload("res://scenes/title/Account.tscn"),
	"title":preload("res://scenes/title/Title.tscn"),
	"board":preload("res://scenes/hub/Board.tscn"),
	"studio":preload("res://scenes/hub/Studio.tscn"),
	"decor":preload("res://scenes/hub/Decor.tscn"),
	"garage":preload("res://scenes/hub/Garage.tscn"),
	"archive":preload("res://scenes/hub/Archive.tscn"),
	"tape":preload("res://scenes/hub/TapePlayer.tscn"),
	"map":preload("res://scenes/world/CityMap.tscn"),
	"mini":preload("res://scenes/world/Mini.tscn"),
	"dialogue":preload("res://scenes/story/Dialogue.tscn"),
	"pause":preload("res://scenes/common/Pause.tscn"),
	"help":preload("res://scenes/common/Help.tscn"),
	"bindings":preload("res://scenes/common/KeyEditor.tscn"),
	"offline":preload("res://scenes/common/Offline.tscn"),
	"credits":preload("res://scenes/results/Credits.tscn"),
	"results":preload("res://scenes/results/Results.tscn"),
	"hud":preload("res://scenes/world/Hud.tscn"),
	"veil":preload("res://scenes/common/Veil.tscn")
}
# Solar hour and weather/harbour time are independent of mission timers.
const SUMMER_NOON := Vector2(13.2,0.)
const DEFAULTS := {"sensitivity":1.0,"inverse":false,"assist":true,"shake":true,"easy":false,
	"quality":true,"dynamicHud":true,"fps":false,"fullscreen":false,"music":.48,"sfx":.68}
var options := DEFAULTS.duplicate()
var keys := Keys.new()
var session := Session.new()
var catalog := Catalog.new()
var sound := Sound.new()
var stage := Node.new()
var layer := CanvasLayer.new()
var hud
var veil
var panel
var backdrop
var tour: CityTour
var world
# Only a visit to the club suspends an existing free-roam bay. A title,
# slot or mission change must release it, including its patrol and car.
var outside
var screen := ""
var return_panel := ""
var last_district := "sunny"
var bay_clock := SUMMER_NOON
var street_origin := {}
var story_key := ""
var last_request := ""
var settlement := {}
var failure := ""
var problem := ""
var status := ""
var busy := false
var last_slot := 1
var chosen := {}
var result_report := {}
var old_context := ""
var profile_path := ""
var pass_until := {}
var playing := false
var test_mode := false
var closing := false

func _ready() -> void:
	test_mode = OS.get_environment("KIVOTOS_PROFILE").begins_with("test_")
	get_tree().auto_accept_quit = false
	profile_path = session.profile.path.trim_suffix(".json")+"-settings.cfg"
	var config := ConfigFile.new()
	if config.load(profile_path)==OK:
		for key in DEFAULTS:
			options[key] = config.get_value("controls",key,DEFAULTS[key])
		if not keys.read_from(config):
			push_warning("按键配置冲突或损坏，本次使用默认键位。")
		pass_until = config.get_value("extras","passes",{})
	add_child(session)
	add_child(sound)
	add_child(stage)
	add_child(layer)
	hud = PANELS.hud.instantiate()
	hud.app = self
	hud.hide()
	layer.add_child(hud)
	veil = PANELS.veil.instantiate()
	veil.app = self
	veil.z_index = 32
	veil.hide()
	layer.add_child(veil)
	sound.settings(options)
	_render_quality(options.quality)
	if options.fullscreen and not test_mode:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	show_title()
	if test_mode and "--check-package" in OS.get_cmdline_user_args():
		add_child(preload("res://src/PackCheck.gd").new())

func _render_quality(high: bool) -> void:
	if DisplayServer.get_name()=="headless": return
	var viewport := get_viewport()
	viewport.msaa_3d=Viewport.MSAA_2X if high else Viewport.MSAA_DISABLED
	viewport.mesh_lod_threshold=.55 if high else 1.
	viewport.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED if high else Viewport.SCREEN_SPACE_AA_FXAA
	if world and world.ink: world.ink.visible=high

func option(key: String, value) -> void:
	options[key] = value
	if key=="fullscreen" and not test_mode:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if value else DisplayServer.WINDOW_MODE_WINDOWED)
	if key=="quality": _render_quality(value)
	if key=="quality" and world:
		world.high_detail = value
		world.sky.set_detail(value)
	if key=="quality" and backdrop:
		backdrop.sky.set_detail(value)
	sound.settings(options)
	_save_settings()

func _save_settings() -> Error:
	var config := ConfigFile.new()
	for key in options:
		config.set_value("controls",key,options[key])
	config.set_value("extras","passes",pass_until)
	keys.save_to(config)
	return config.save(profile_path)

func has_pass() -> bool:
	return float(pass_until.get(session.save_id,0.0))>Time.get_unix_time_from_system()

func music(id: String) -> void:
	sound.play_music(id)

func sfx(id: String) -> void:
	sound.effect(id)

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		close_game()
	elif what==NOTIFICATION_APPLICATION_FOCUS_OUT and not tour and playing and not busy and not test_mode:
		if world and not world.ended:
			open_panel("pause")

func close_game() -> void:
	if closing:
		return
	closing = true
	_remember_scene()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	process_mode = Node.PROCESS_MODE_DISABLED
	# Stop music, effects and the tape player before the audio mixer shuts down.
	sound.close(self)
	var tree := get_tree()
	if DisplayServer.get_name()!="headless":
		await tree.create_timer(.08,true,false,true).timeout
	tree.quit()

func _input(event: InputEvent) -> void:
	if busy or not is_inside_tree():
		return
	if tour:
		tour.handle(event)
		return
	if screen in ["account","password"] and is_instance_valid(panel) and panel.editing() and event is InputEventKey:
		# During text entry even rebound movement/menu keys must reach the LineEdit.
		if event.pressed and not event.echo and event.keycode in [KEY_ESCAPE,KEY_TAB,KEY_ENTER,KEY_KP_ENTER]:
			get_viewport().set_input_as_handled()
			panel.text_key(event.keycode)
		return
	if screen=="bindings" and is_instance_valid(panel) and panel.capturing():
		panel.capture(event)
		return
	if event is InputEventKey and event.echo:
		return
	var scope := Keys.FIELD if playing else (Keys.MINI if screen=="mini" else Keys.MENU)
	var code := keys.resolve(scope,Keys.physical(event))
	if code==KEY_F5 and screen in ["play","title","pause"] and event.is_pressed():
		view_city()
		return
	if code==KEY_F11:
		if event.is_pressed():
			option("fullscreen",not options.fullscreen)
		return
	if code==KEY_F1 and screen=="title" and event.is_pressed():
		settings()
		return
	if is_instance_valid(panel):
		panel.register_input(event,code)
	elif world and playing:
		world.handle(event,code)

func view_city() -> void:
	if tour or busy or not screen in ["title","play","pause"]:
		return
	# Leave the live action tree and profile untouched. In particular, an
	# uncompleted mission cannot be settled or abandoned by the camera.
	var previous := screen
	var current = backdrop if backdrop else world
	if not current: return
	if world: world.freeze(true)
	var processing: int = current.process_mode
	current.process_mode = Node.PROCESS_MODE_DISABLED
	current.hide()
	layer.hide()
	screen = "tour"
	playing = false
	tour = CityTour.new()
	tour.inside_game = true
	tour.keys = keys
	tour.settings = options
	add_child(tour)
	if world and world.zone.id in world.zone.ZONES:
		tour.lens.transform = world.camera.transform
		tour.lens.position += world.zone.origin
		tour.lens.fov = world.camera.fov
		tour.elapsed = world.sky.wind
		tour.mode = CityTour.Mode.FERRY
		tour._free()
		tour.set_hour(world.sky.get_hour())
		tour.speed_index = 1
		tour.present()
	tour.leaving.connect(_leave_city.bind(previous,current,processing),CONNECT_DEFERRED|CONNECT_ONE_SHOT)

func _leave_city(previous: String,current,processing: int) -> void:
	if not tour: return
	tour.free()
	tour = null
	layer.show()
	current.show()
	current.camera.current = true
	current.process_mode = processing
	screen=previous
	if previous=="play":
		resume_world()
	elif world:
		world.zone.present(world.sky.wind,world.sky,world.camera)

func _discard_panel() -> void:
	if is_instance_valid(panel):
		panel.hide()
		panel.process_mode = Node.PROCESS_MODE_DISABLED
		panel.queue_free()
		panel = null

func _exit_tree() -> void:
	_release_outside()

func _release_outside() -> void:
	if outside:
		outside.free()
		outside = null

func _discard_stage(keep_bay := false) -> void:
	if not keep_bay:
		_release_outside()
	if world and world.zone.bay and not world.mission.active:
		bay_clock=Vector2(world.sky.get_hour(),world.sky.wind)
		if keep_bay:
			outside = world
			stage.remove_child(outside)
	for node in stage.get_children():
		node.hide()
		node.process_mode = Node.PROCESS_MODE_DISABLED
		node.queue_free()
	world = null
	backdrop = null
	playing = false
	hud.hide()

func _display(name_of_panel: String, extra := "") -> void:
	_discard_panel()
	playing = false
	if world:
		world.freeze(true)
	hud.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	screen = name_of_panel
	panel = PANELS[name_of_panel].instantiate()
	panel.app = self
	if name_of_panel!="title":
		panel.configure(extra)
	layer.add_child(panel)
	sound.duck = .62 if name_of_panel in ["pause","dialogue","help","bindings","offline"] else 1.0

func _pending_in_club() -> bool:
	return world!=null and world.zone.id=="club" and not world.mission.active and session.board.get("active")!=null

func open_panel(key: String, arg := "") -> void:
	if busy:
		return
	if _pending_in_club() and key in ["board","map","studio","decor"]:
		_display("pause","restore")
		return
	if key=="career":
		_display("career",arg)
		refresh_career()
		return
	if key=="account" and session.account.role!="guest" and session.career_card.is_empty():
		_working("正在读取玩家名片…")
		var result := await session.read_career()
		_idle()
		_display("account",arg)
		if not result.ok:
			panel.say(result.error)
		return
	if key=="tape" and not int(arg) in session.board.history.tapes:
		return
	if key=="map" and not world:
		await _build_world(last_district,{},"start",backdrop.index if backdrop else 0,0)
	if key=="help":
		return_panel = panel.subject if screen=="pause" else screen
	if key=="mini":
		_display("mini",arg)
		if arg=="cabinet":
			music("ride")
		return
	if key=="pause":
		_display("pause","pause")
		return
	_display(key,arg)

func refresh_career() -> void:
	if busy or screen!="career":
		return
	_working("正在读取生涯战绩…")
	var result := await session.read_career()
	_idle()
	if result.ok:
		panel.present(result.value)
	else:
		panel.problem = result.error
		panel.focus = "retry"

func update_card(hero: String, badge: String) -> void:
	if busy or screen!="career":
		return
	_working("正在保存玩家名片…")
	var result := await session.save_card(hero,badge)
	_idle()
	if result.ok:
		panel.saved(result.value)
		sfx("ok")
	else:
		panel.say(result.error)
		sfx("warn")

func account_action(action: String, username := "", password := "", bring := true) -> void:
	if busy or screen!="account":
		return
	var reply: Dictionary
	_working("正在同步账号…")
	match action:
		"logout":
			reply = await session.logout()
		"invulnerable","oneShot":
			var next := session.account.duplicate()
			next[action] = not next[action]
			reply = await session.set_assists(next.invulnerable,next.oneShot)
		_:
			reply = await session.authenticate(username,password,action=="register",bring)
	_idle()
	if not reply.ok:
		if reply.get("code","")=="storage" or (action=="logout" and session.account.role=="guest"):
			show_title()
			return
		panel.problem = reply.error
		sfx("warn")
		return
	sfx("ok")
	if action in ["invulnerable","oneShot"]:
		panel.problem = ""
	else:
		_title_panel()

func change_password(current: String, replacement: String) -> void:
	if busy or screen!="password":
		return
	_working("正在更新密码和玩家证…")
	var result := await session.change_password(current,replacement)
	_idle()
	if not result.ok and result.get("code","")!="storage":
		if result.get("code","")=="authrequired":
			show_title()
			return
		panel.problem = result.error
		sfx("warn")
		return
	sfx("ok")
	_display("account","title")
	if result.ok:
		panel.say("密码已更新，下次登录请使用新密码。")
	else:
		panel.problem = result.error

func settings() -> void:
	open_panel("help")

func back() -> void:
	if screen=="career":
		match panel.subject:
			"pause": _display("pause","pause")
			"account": _display("account","title")
			_: _title_panel()
	elif screen=="password":
		_display("account","title")
	elif screen=="account":
		if panel.subject=="pause":
			_display("pause","pause")
		else:
			_title_panel()
	elif screen=="bindings":
		_display("help")
	elif screen=="help" and return_panel in ["pause","failed","restore"]:
		_display("pause",return_panel)
	elif screen=="help" and return_panel=="title":
		_title_panel()
	elif world and not world.ended:
		resume_world()
	elif session.board.get("active"):
		_display("pause","restore")
	else:
		travel("club")

func resume_world() -> void:
	if not world or world.ended:
		return
	_discard_panel()
	world.freeze(false)
	hud.show()
	playing = true
	screen = "play"
	sound.duck = 1.0
	if not test_mode and DisplayServer.get_name()!="headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _working(text: String, request := "") -> void:
	status = text
	busy = true
	if request:
		last_request = request
	veil.show()

func _idle() -> void:
	busy = false
	veil.hide()

func _error(reply: Dictionary) -> void:
	_idle()
	problem = reply.get("error","连接暂时中断。")
	old_context = reply.get("code","")
	_display("offline")

func _title_panel() -> void:
	_display("title")
	panel.slot = session.profile.last_slot
	panel.ready_to_play = true
	panel.sync_slots()

func show_title() -> void:
	_remember_scene()
	_discard_stage()
	street_origin = {}
	session.slot = 0
	session.save_id = ""
	session.board = {}
	session.workshop = {}
	last_district = "sunny"
	bay_clock = SUMMER_NOON
	backdrop = Backdrop.instantiate()
	stage.add_child(backdrop)
	backdrop.sky.set_detail(options.quality)
	_title_panel()
	music("title")
	panel.ready_to_play = false
	busy = true
	last_request = "title"
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
	var result := await session.connect_guest()
	_idle()
	if not result.ok:
		_error(result)
		return
	panel.ready_to_play = true
	panel.sync_slots()

func enter_slot(slot: int) -> void:
	last_slot = slot
	var continuing := session.slots.any(func(row): return int(row.slot)==slot)
	_working("正在打开存档  0"+str(slot),"open")
	var result := await session.open_slot(slot)
	if not result.ok:
		_error(result)
		return
	_idle()
	if continuing and await _continue_scene():
		return
	if continuing or session.board.active!=null:
		# A pre-checkpoint save can still own a registered run. Keep it
		# available at the club board without abandoning it on the server.
		await _build_world("club",{},"start",backdrop.index if backdrop else 0,0)
		if session.board.active!=null:
			world.notice("上次行动还未结算，按 {board} 继续或放弃。",5.)
	else:
		_open_board()

# Capture only the selected slot, never an account credential or an
# unconfirmed server write. Menus and F5 leave the underlying game intact.
func _remember_scene() -> void:
	if not session.save_id or session.profile.pending or not session.board: return
	var state := {"last":last_district,"entry":street_origin}
	var active = session.board.active
	if world and not world.ended and world.mission.active==(active!=null):
		state.field=WorldResume.capture(world)
		if outside: state.outside=WorldResume.capture(outside)
		if screen=="mini":
			state.mini=WorldResume.Fields.capture(panel,WorldResume.Stage.MINI)
	elif active and screen=="dialogue" and panel.phase=="open":
		state.page=panel.page
		state.intro=panel.intro!=null
	else:
		return
	if not ResumeStore.save(session,state):
		push_warning("无法保存当前现场，请检查本机可用空间。")

func _continue_scene() -> bool:
	var state := ResumeStore.read(session)
	if not state: return false
	var active = session.board.active
	if active and active.version!=catalog.edition: return false
	var plan: Dictionary=active.choice if active else {}
	last_district=state.last if state.get("last") in session.board.access.districts else "sunny"
	street_origin=state.get("entry",{})
	if active and state.has("page"):
		restore_run()
		if not state.intro:
			panel.page=clampi(state.page,0,maxi(0,panel.lines.size()-1))
			if panel.intro: panel._reveal()
			elif panel.page>0: panel._line()
		return true
	if not state.has("field") or not WorldResume.valid(state.field,self,plan): return false
	_working("正在返回上次的现场…")
	_discard_panel()
	_discard_stage()
	await get_tree().process_frame
	chosen=plan
	story_key=catalog.key(plan) if active else ""
	if state.has("outside") and state.field.origin=="club" and not active and WorldResume.valid(state.outside,self,{}):
		outside=_rebuild_scene(state.outside,{})
		if outside:
			outside.freeze(true)
			stage.remove_child(outside)
	world=_rebuild_scene(state.field,plan)
	_idle()
	if not world:
		_release_outside()
		return false
	resume_world()
	if state.has("mini") and active and world.mission.action:
		open_panel("mini",world.mission.action)
		WorldResume.Fields.restore(panel,WorldResume.Stage.MINI,state.mini)
	return true

func _rebuild_scene(data: Dictionary, plan: Dictionary):
	var scene=World.instantiate()
	stage.add_child(scene)
	scene.build(self,data.origin,plan)
	if WorldResume.restore(scene,data):
		return scene
	scene.free()
	return null

func _open_board(suggestion := "") -> void:
	music("home")
	_display("board",suggestion)

func join_street(plan: Dictionary) -> void:
	if busy or not playing or not world or world.mission.active or session.board.active:
		return
	var id := catalog.key(plan)
	var pin: Dictionary = world.roam.near
	if not pin or pin.action not in ["event","story"] or pin.value!=id or pin.offer.plan!=plan:
		return
	if not catalog.available(session.board,id) or not catalog.find_entry(session.board,id).choice.Available.options.any(
			func(offer):return offer.plan==plan):
		return
	world.freeze(true)
	start(plan,{"id":id,"at":world.crew.body.position-world.zone.offset,"district":world.zone.id,"yaw":world.yaw,
		"leader":world.crew.selected,"period":world.sky.index,"outfit":world.crew.dress,
		"vehicle":world.rides.current.kind if world.rides.mounted() else ""})

func start(plan: Dictionary, origin := {}) -> void:
	if busy or not plan:
		return
	street_origin = origin
	chosen = plan
	_working("正在登记本次行动…","start")
	var reply := await session.start_run(plan,catalog.edition)
	if not reply.ok:
		_error(reply)
		return
	_idle()
	ResumeStore.clear(session)
	restore_run()

func restore_run() -> void:
	if session.board.active==null:
		_open_board()
		return
	chosen = session.board.active.choice
	story_key = catalog.key(chosen)
	_discard_stage()
	if story_key=="m15" or story_key in ["m16","m17","m20","m24","secret"]:
		music("rain")
	elif story_key=="m25":
		music("clear")
	else:
		music("home")
	_display("dialogue","open")

func after_dialogue(phase: String) -> void:
	if phase=="open":
		replay()
	elif phase=="outro":
		story_key = "m25"
		_display("dialogue","close")
	elif story_key=="m25":
		_display("credits",settlement.result.outcome.ending)
	else:
		_display("results")

func watch_credits(ending: String) -> void:
	if ending in session.board.history.endings:
		_display("credits",ending)
		panel.from_archive = true
		music("clear")

func after_credits(from_archive: bool) -> void:
	if from_archive:
		_display("archive")
		if world:
			world.music_stage()
		else:
			music("home")
	else:
		_display("results")

func replay() -> void:
	if busy or not session.board.active:
		return
	ResumeStore.clear(session)
	chosen = session.board.active.choice
	story_key = catalog.key(chosen)
	_build_world(catalog.zone(story_key),chosen,"start",0,0)

func _build_world(area: String, plan: Dictionary, start_point: String, leader: int, period: int, outfit := false) -> void:
	_working("正在前往"+preload("res://src/world/District.gd").NAMES[area])
	_discard_panel()
	var entering: bool = (area=="club" and not plan and world!=null and world.zone.bay!=null
		and not world.mission.active and not world.ended)
	if entering:
		world.freeze(true)
		await get_tree().process_frame
	_discard_stage(entering)
	await get_tree().process_frame
	world = World.instantiate()
	stage.add_child(world)
	world.build(self,area,plan,start_point,leader,period)
	if world.zone.bay and not plan:
		world.sky.set_hour(bay_clock.x)
		world.sky.set_wind(bay_clock.y)
		world.zone.present(bay_clock.y,world.sky,world.camera)
	if outfit:
		world.crew.set_outfit(true)
	_idle()
	resume_world()

func travel(area: String, start_point := "start") -> void:
	if not busy and _pending_in_club():
		_display("pause","restore")
		return
	if busy or session.board.active!=null:
		return
	if area!="club" and area not in session.board.access.districts:
		return
	var current: bool = world!=null and not world.mission.active and not world.ended
	var leader: int = world.crew.selected if current else (backdrop.index if backdrop else 0)
	var period: int = world.sky.index if current else 0
	var outfit: bool = current and world.crew.dress
	if area!="club":
		last_district = area
		if current and outside:
			var bay = outside
			outside = null
			_discard_stage()
			world = bay
			stage.add_child(world)
			world.camera.current = true
			world.high_detail = options.quality
			world.sky.set_detail(options.quality)
			if world.ink: world.ink.visible = options.quality
			world.crew.select(leader)
			if world.crew.dress!=outfit and not world.rides.mounted():
				world.crew.set_outfit(outfit)
		if current and world.zone.bay:
			world.quick_travel(area,start_point)
			resume_world()
			return
	elif current and world.zone.id=="club":
		resume_world()
		return
	_build_world(area,{},start_point,leader,period,outfit)

func mini_done(success: bool, grade: int) -> void:
	if busy or screen!="mini" or not world:
		return
	resume_world()
	world.mission.response(success,grade)
	world.music_stage()

func failed(reason: String) -> void:
	ResumeStore.clear(session)
	failure = reason
	sfx("damage")
	_display("pause","failed")

func abandon() -> void:
	if busy or session.board.active==null:
		return
	var current_key := catalog.key(session.board.active.choice)
	_working("正在关闭本局…","abandon")
	var reply := await session.abandon()
	if reply.ok:
		reply = await session.refresh()
	_idle()
	if not reply.ok:
		_error(reply)
		return
	ResumeStore.clear(session)
	_discard_stage()
	street_origin = {}
	_open_board(current_key)

func won(report: Dictionary, clips: Array) -> void:
	if busy:
		return
	result_report = report
	_working("正在结算行动…","finish")
	var reply := await session.finish(report,clips)
	if not reply.ok:
		_error(reply)
		return
	_show_settlement(reply.value)

func _show_settlement(value: Dictionary) -> void:
	ResumeStore.clear(session)
	settlement = value
	_working("正在保存通关记录…","results")
	var reply := await session.refresh()
	if not reply.ok:
		_error(reply)
		return
	_idle()
	var outcome: Dictionary = settlement.result.outcome
	story_key = outcome.key
	if story_key=="e03":
		pass_until[session.save_id] = Time.get_unix_time_from_system()+1800
		_save_settings()
	music("clear")
	if outcome.ending!=null:
		story_key = outcome.ending
		_display("dialogue","outro")
	else:
		_display("dialogue","close")

func after_result(pick: String) -> void:
	var district: String = catalog.districts.get(settlement.result.outcome.key,last_district)
	var origin := street_origin
	street_origin = {}
	if pick=="city" and origin and settlement.result.outcome.key==origin.id:
		await _build_world(origin.district,{},"start",origin.leader,origin.period,origin.outfit)
		world.roam.past = origin.id
		world.yaw = origin.yaw
		world.crew.reset_position(world.zone.safe_point(origin.at))
		if origin.vehicle:
			world.rides.call_ride(origin.vehicle)
		world.notice("委托完成  ·  已回到"+world.zone.NAMES[origin.district],2.3)
		return
	match pick:
		"city":
			travel(district)
		"home":
			travel("club")
		"studio":
			_discard_stage()
			music("home")
			_display("studio")
		_:
			_discard_stage()
			_open_board("faust" if pick=="faust" else "")

func _store_result(reply: Dictionary, text: String) -> void:
	if not reply.ok:
		_idle()
		if not session.profile.pending and reply.get("code") in ["nofunds","atlimit","owned","notowned"]:
			panel.say(reply.error)
		else:
			_error(reply)
		return
	var latest := await session.refresh()
	if not latest.ok:
		_error(latest)
		return
	if world and world.zone.id=="club":
		world.zone.update_decor(session.workshop.studio.interior.displayed)
	if world and screen=="garage":
		world.rides.sync_finish()
	for scene in [world,outside]:
		if not scene: continue
		var old_max: int = scene.dev.test
		scene.dev = session.workshop.studio.development
		var amount: int = (scene.dev.test-old_max)*18
		for member in scene.crew.members:
			if member.present and amount>0:
				member.maximum += amount
				member.hp = minf(member.maximum,member.hp+amount)
	_idle()
	sfx("reward")
	if panel and panel.has_method("say"):
		panel.say(text)

func invest(track: String) -> void:
	if busy:
		return
	_working("正在申请研发经费…","store")
	var reply := await session.invest(track)
	_store_result(reply,Catalog.TRACK_NAMES[Catalog.TRACKS.find(track)]+"研发完成！被动效果已生效。")

func decorate(place: String, number: int) -> void:
	if busy:
		return
	_working("正在更新陈列位…","store")
	var reply := await session.decorate(place,number)
	_store_result(reply,"已经摆在 "+place.to_upper()+" 位。回活动室看看吧！" if number>0 else "家具已收进仓库。")

func fit_livery(vehicle: String, livery: String, purchase: bool) -> void:
	if busy:
		return
	_working("正在装配车身涂装…","store")
	var reply := await session.fit_livery(vehicle,livery,purchase)
	await _store_result(reply,"涂装已装配，此车型可免费换回。")

func collect(pin: Dictionary) -> void:
	if busy:
		return
	world.freeze(true)
	_working("正在保存黄金卡带…","collect")
	var reply := await session.find_tape(int(pin.value))
	if reply.ok:
		reply = await session.refresh()
	if not reply.ok:
		_error(reply)
		return
	world.roam.picked(pin)
	_idle()
	resume_world()

func replace_player() -> void:
	if busy or old_context!="authrequired":
		return
	if not session.profile.archive_invalid():
		_error({"code":"storage","error":"暂时无法备份原玩家证，请检查磁盘空间。"})
		return
	session.slots = []
	show_title()

func retry_sync() -> void:
	if busy:
		return
	if last_request=="title":
		show_title()
		return
	_working("正在确认上一次操作…")
	if session.profile.pending:
		var confirmed := await session.retry_pending()
		if not confirmed.ok:
			_error(confirmed)
			return
		if last_request=="finish" and world:
			_show_settlement(confirmed.value)
			return
	if last_request=="results" and settlement and world:
		_show_settlement(settlement)
		return
	if last_request=="open" or not session.save_id:
		enter_slot(last_slot)
		return
	var reloaded := await session.refresh()
	if not reloaded.ok:
		_error(reloaded)
		return
	_idle()
	_discard_stage()
	if session.board.active:
		_display("pause","restore")
	else:
		_open_board()
