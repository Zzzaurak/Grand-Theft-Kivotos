extends "res://tests/Client.gd"

# A black-box input driver. It does not write world transforms, objective progress or server history.
var keys := {}
var tick := 0
var screenshot_names := {}
var stuck_at := Vector3.ZERO
var stuck_ticks := 0
var last_solution := ""
var last_stage := ""
var switch_delay := 0
var last_goal := Vector3.ZERO
var divert_on := -1

func press(code: int) -> void:
	emit_key(code,true)
	emit_key(code,false)
	keys.erase(code)

func keep(codes: Array) -> void:
	for code in keys.keys():
		if code not in codes:
			emit_key(code,false)
			keys.erase(code)
	for code in codes:
		if not keys.has(code):
			emit_key(code,true)
			keys[code] = true

func mouse(delta: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.relative = delta
	app._input(motion)

func unique_shot(id: String) -> void:
	if not headless and not screenshot_names.has(id):
		screenshot_names[id] = true
		await snap(id,4)

func solve() -> void:
	var p = app.panel
	keep([])
	await unique_shot("game_"+p.mode)
	var original: String = p.mode
	var frames := 0
	while app.screen=="mini" and not app.busy:
		await physics_frame
		frames += 1
		if app.screen!="mini" or app.busy:
			break
		if frames>1540:
			check(false,"puzzle time "+p.mode)
			return
		if p.state=="win":
			continue
		if p.state=="fail":
			check(false,"puzzle failure "+p.mode)
			return
		match p.mode:
			"puzzle","recall":
				if p.state=="input" and frames%7==0:
					press([KEY_A,KEY_S,KEY_D,KEY_F][p.notes[p.hits]])
			"signal","patch":
				if p.memory and frames%5==0:
					var item: int = p.memory.front()
					if p.cursor==item:
						press(KEY_SPACE)
					else:
						press(KEY_RIGHT)
			"sync":
				if absf(sin(p.angle))<.14 and p.lock<=0:
					press(KEY_SPACE)
			"photo":
				if p.lens.length()<48:
					press(KEY_F)
				else:
					mouse(-p.lens/.48)
			"cabinet":
				if p.state=="idle":
					press(KEY_SPACE)
				else:
					for item in p.river:
						if item.star and item.y>.28:
							if p.lane<item.lane:
								press(KEY_D)
							elif p.lane>item.lane:
								press(KEY_A)
							break
	print("  MINI ",original," ",frames)
	last_solution = original

func walk_toward(w, at: Vector3, fast := true) -> void:
	if not at.is_finite():
		keep([])
		return
	var here: Vector3 = w.crew.body.position
	var dest: Vector3 = w.zone.waypoint(here,at)
	var offset := dest-here
	var head := atan2(-offset.x,-offset.z)
	var delta := wrapf(head-w.yaw,-PI,PI)
	mouse(Vector2(-delta/.00285,0))
	if stuck_ticks>=62 and stuck_ticks%22==0:
		press(KEY_SPACE)
	var held := [KEY_W]
	if fast:
		held.append(KEY_SHIFT)
	keep(held)

func drive_toward(w, at: Vector3) -> void:
	var ride = w.rides.current
	var pos: Vector3 = ride.position
	var dest: Vector3 = w.zone.waypoint(pos,at,.92 if ride.kind=="bike" else 1.94)
	var diff := dest-pos
	var gap := pos.distance_to(dest)
	var goal_angle := atan2(-diff.x,-diff.z)
	var drift := wrapf(goal_angle-ride.heading,-PI,PI)
	var controls := []
	if absf(drift)>.048:
		controls.append(KEY_A if drift>0 else KEY_D)
	var top := 14.8
	if gap<11:
		top = 10.1
	if absf(drift)>.75:
		top = 1.15
	elif absf(drift)>.28:
		top = 6.7
	if ride.speed<top:
		controls.append(KEY_W)
	elif ride.speed>top+1.6:
		controls.append(KEY_S)
	if stuck_ticks>=51:
		controls = [KEY_S,KEY_A] if stuck_ticks%110<70 else [KEY_W,KEY_D]
	keep(controls)

func steer(w, at: Vector3) -> void:
	if w.rides.mounted():
		drive_toward(w,at)
	else:
		walk_toward(w,at)

func battle(w,m) -> void:
	if w.patrol.count_tracked()==0:
		keep([])
		return
	if tick%5==0:
		press(KEY_Z)
	if tick%87==0 and m.key!="m00":
		press(KEY_E)
	if w.fight.focus.has("foe") and (tick%27==1 or m.key=="m00"):
		press(KEY_X)
	if w.fight.focus.has("foe") and w.fight.focus.foe.alive():
		keep([KEY_J])
	elif tick%100>74 and m.goal().is_finite():
		steer(w,m.goal())
	else:
		keep([])

func rally(w,m) -> void:
	var member: int = m.targets.required_member
	if member>=0 and member!=w.crew.selected:
		keep([])
		press(KEY_1+member)
		switch_delay = 18
		return
	if switch_delay>0:
		keep([])
		switch_delay -= 1
		return
	var point: Vector3 = m.goal()
	if tick%4==0:
		press(KEY_Z)
	if w.fight.focus.has("pad"):
		if w.crew.active.delay<=0:
			press(KEY_J)
		keep([])
	elif point.is_finite() and m.time>.55:
		walk_toward(w,point)

func control(w,m) -> void:
	tick += 1
	if not m.playing:
		keep([])
		return
	var goal: Vector3 = m.goal()
	var pos: Vector3 = m.where()
	if last_stage!=m.step:
		keep([])
		last_stage = m.step
		evade_init()
		print("  STEP ",m.key," ",m.step," #",m.index," at ",pos)
	if pos.distance_to(stuck_at)>.71 or goal.distance_to(last_goal)>1.3:
		stuck_at = pos
		stuck_ticks = 0
	else:
		stuck_ticks += 1
	last_goal = goal
	if tick%900==0:
		print("  TICK ", tick," ",m.step," ",pos," -> ",goal, " ",m.hint, " score ",m.count)
	if m.quiet() and m.index==divert_on:
		keep([])
		press(KEY_K)
		return
	# Open chapters have real inter-district trips. Use the public garage
	# and the same steering inputs as a local race instead of warping.
	var road_trip: bool = w.zone.bay!=null and m.step in ["relay","tag","collect"] and goal.is_finite() and pos.distance_to(goal)>83
	if (m.course.driving or road_trip) and not w.rides.mounted():
		keep([])
		press(KEY_Y)
		if app.screen=="garage":
			press(KEY_ENTER)
		return
	match m.step:
		"rally","snipe","stars":
			rally(w,m)
		"ride","bike":
			if pos.distance_to(goal)<4.0:
				keep([])
				press(KEY_V)
			else:
				walk_toward(w,goal)
		"disguise": press(KEY_L)
		"swap": press(KEY_E)
		"drift":
			keep([KEY_W,KEY_D,KEY_SPACE])
		"escort":
			var truck: Vector3 = m.course.traffic.position
			if pos.distance_to(truck)>6.5:
				drive_toward(w,truck)
			else:
				keep([])
		"jump":
			keep([KEY_W,KEY_SHIFT])
		"evade":
			if m.arena.beacon is Vector3:
				if pos.distance_to(m.arena.beacon)<4.9:
					keep([KEY_W if m.arena.pulses%2 else KEY_S,KEY_SHIFT])
				else:
					keep([])
			else:
				keep([])
		"wave","chase","convoy","defend","duel","boss","break":
			battle(w,m)
		"finale":
			keep([])
			if tick%18==0 and m.count<5:
				press(KEY_1+m.count)
				press(KEY_Z)
				press(KEY_X)
		"split":
			if m.arena.lane in ["","link"]:
				if w.hint().begins_with(app.keys.name_for("field",KEY_F)):
					keep([])
					press(KEY_F)
				else:
					walk_toward(w,goal)
			else:
				battle(w,m)
		_:
			if w.hint().begins_with(app.keys.name_for("field",KEY_F)):
				keep([])
				press(KEY_F)
			elif w.rides.repair>0:
				keep([])
			elif goal.is_finite():
				steer(w,goal)

func evade_init() -> void:
	stuck_ticks = 0
	switch_delay = 0

func travel_to(id: String) -> void:
	if app.screen in ["board","play"]:
		await keypress(KEY_M)
	check(app.screen=="map","open city map")
	await button("zone_"+id)
	await button("enter")
	check(app.screen=="play" and app.world.zone.id==id,"visit "+id)

func visit_pin(action: String, data := "") -> void:
	var w = app.world
	var dest_pin: Dictionary = {}
	for pin in w.roam.pins:
		if pin.action==action and (data.is_empty() or pin.value==data):
			dest_pin = pin
			break
	check(not dest_pin.is_empty(),"pin "+action+" "+data)
	for t in 2600:
		await physics_frame
		if w.roam.near and w.roam.near==dest_pin:
			keep([])
			await keypress(KEY_F,2)
			return
		var distance: float = w.crew.body.position.distance_to(dest_pin.at)
		if t%710==709:
			print("PIN ",w.zone.id," ",w.crew.body.position," -> ",dest_pin.at)
		if t%300==299:
			press(KEY_SPACE)
		walk_toward(w,dest_pin.at,distance>3.1)
	keep([])
	check(false,"unreachable "+action+" "+data)

func pickup_tapes() -> void:
	for tape in app.catalog.contract.tapes:
		if not app.session.board.access.districts.has(tape.district) or tape.id in app.session.board.history.tapes:
			continue
		if app.screen!="play" or app.world.zone.id!=tape.district:
			await travel_to(tape.district)
		await visit_pin("tape",str(tape.id))
		check(tape.id in app.session.board.history.tapes,"collect tape "+str(tape.id))
		print("  TAPE ",tape.id," in ",tape.district)
		await unique_shot("tape_"+tape.district)

func play_until_result(limit := 5900):
	tick = 0
	last_stage = ""
	var frames := 0
	while app.screen in ["play","mini"] and frames<limit:
		await physics_frame
		if app.busy:
			keep([])
			await idle()
			continue
		if app.screen=="mini":
			await solve()
			continue
		if app.screen!="play":
			break
		frames += 1
		var m = app.world.mission
		if m and not app.world.ended:
			control(app.world,m)
	keep([])
	await idle()
	if frames>=limit or app.screen=="pause":
		var w = app.world
		print("BLOCK ",w.mission.key," ",w.mission.step," ",w.crew.body.position," -> ",w.destination()," ",w.hint()," ",app.failure)
		return false
	check(app.screen=="dialogue","closing scene")
	await keypress(KEY_ESCAPE)
	if app.screen=="dialogue":
		await keypress(KEY_ESCAPE)
	if app.screen=="credits":
		await unique_shot("credits_"+app.panel.subject)
		await keypress(KEY_ESCAPE)
	check(app.screen=="results","results")
	print("FINISHED ",app.settlement.result.outcome.key," ",app.settlement.result.outcome.route," ",app.session.revision," frame ",frames)
	return true
