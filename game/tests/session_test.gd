extends SceneTree
const Session = preload("res://src/api/Session.gd")
const Wire = preload("res://src/api/Wire.gd")

func _initialize():
	call_deferred("run")

func require_reply(reply: Dictionary):
	if not reply.ok:
		push_error(str(reply))
		quit(1)
		assert(false)

func run():
	assert(OS.get_environment("KIVOTOS_PROFILE").begins_with("test_"))
	var session := Session.new()
	root.add_child(session)
	require_reply(await session.connect_guest())
	require_reply(await session.open_slot(1))
	assert(session.revision == 0 and session.board.entries.size() == 53)
	var plan := {"StarTrial":{"district":"sunny"}}
	var edition := int(Wire.read(JSON.parse_string(FileAccess.get_file_as_string("res://data/contract.json"))).version)
	require_reply(await session.start_run(plan, edition))
	var run_id: String = session.board.active.id
	var targets: Array = range(1,13).map(func(num): return {"value":num})
	var report := {"Trial":{"targets":targets}}
	session.http.base = "http://127.0.0.1:1"
	var failed: Dictionary = await session.finish(report, ["streak"])
	assert(not failed.ok and not session.profile.pending.is_empty())
	var pending: Dictionary = session.profile.pending.duplicate(true)
	session.queue_free()
	await process_frame
	session = Session.new()
	root.add_child(session)
	require_reply(await session.connect_guest())
	require_reply(await session.open_slot(1))
	assert(session.board.active == null and session.revision == 2 and session.workshop.studio.cash == 180)
	require_reply(await session.invest("code"))
	session.profile.pending = pending
	require_reply(await session.retry_pending())
	assert(session.revision == 3)
	require_reply(await session.decorate("b", 1))
	require_reply(await session.find_tape(1))
	require_reply(await session.refresh())
	assert(session.workshop.studio.cash == 75 and session.workshop.studio.development.code == 1)
	assert(session.workshop.recent.size() == 4 and session.board.history.tapes == [1])
	require_reply(await session.start_run(plan, edition))
	assert(session.board.active.id != run_id)
	require_reply(await session.abandon())
	require_reply(await session.refresh())
	assert(session.revision == 7 and session.board.active == null)
	assert(session.workshop.garage.is_empty() and session.workshop.liveries.size()==5)
	var denied := await session.fit_livery("heavy","sakura",true)
	assert(not denied.ok and denied.code=="nofunds" and session.revision==7)
	require_reply(await session.start_run({"Standard":{"mission":"m00"}}, edition))
	require_reply(await session.finish({"Stages":{"steps":["rally","drive","boss"]}}, []))
	session.http.base = "http://127.0.0.1:1"
	var pending_paint := await session.fit_livery("heavy","sakura",true)
	assert(not pending_paint.ok and session.profile.pending.path=="/api/StudioService/fitlivery")
	session.queue_free()
	await process_frame
	session = Session.new()
	root.add_child(session)
	require_reply(await session.connect_guest())
	require_reply(await session.open_slot(1))
	assert(session.workshop.studio.cash==155 and session.revision==10)
	assert(session.workshop.garage==[{"vehicle":"heavy","livery":"sakura","fitted":true}])
	require_reply(await session.fit_livery("heavy","stock",false))
	require_reply(await session.fit_livery("heavy","sakura",false))
	require_reply(await session.refresh())
	assert(session.workshop.studio.cash==155 and session.workshop.recent[0].reason=="livery")
	print("PASS Godot → Scala → PostgreSQL, guest flow, pending finish/livery recovery, stale replay, research, prop, tape")
	session.queue_free()
	await process_frame
	quit(0)
