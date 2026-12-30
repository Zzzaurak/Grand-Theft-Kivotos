extends "res://tests/Harness.gd"

# Fast structural run. Warp to checkpoint centres, use public action keys and real simulation ticks.
# Puzzle presentation and end-to-end keyboard navigation are exercised separately in ui_test.
var reports := []
var stage_ids := {}
var problems := 0
var diverted := false
var previous := ""
var peak := 0.0
var last_evasion := 0
var initial := Vector3.ZERO

func run():
	options.quality = false
	var subset := OS.get_cmdline_user_args()
	var keys: Array = catalog.games.keys()+catalog.ENDINGS
	if subset:
		keys = Array(subset)
	for id in keys:
		for path in (["quiet","loud","divert"] if id in catalog.HEISTS else ["quiet"]):
			await test_stage(id,path)
	print("RUNS ",reports.size()," STEPS ",stage_ids.size()," FAILURES ",problems)
	if world:
		world.free()
	await process_frame
	quit(1 if problems else 0)

func test_stage(id: String, path: String):
	await mount(id,"quiet" if path=="divert" else path)
	var m = world.mission
	diverted = false
	previous = ""
	peak = 0
	last_evasion = 0
	for tick in 3450:
		if test_finished:
			break
		if mode:
			var response := mode
			mode = ""
			world.freeze(false)
			m.response(true,97)
			if not response in ["photo","puzzle","signal","sync","recall","patch","cabinet"]:
				failure = "unexpected overlay "+response
				break
		if m.playing:
			if not stage_ids.has(m.step):
				stage_ids[m.step] = id
			if previous!=m.step:
				previous = m.step
				initial = m.where()
			if path=="divert" and m.quiet() and m.index==1 and not diverted:
				diverted = true
				world.press(KEY_K,true)
			else:
				play(m,tick)
		else:
			world.press(KEY_J,false)
		await physics_frame
	if not test_finished and not failure:
		failure = "timeout"
	if failure or not final_report or (path=="divert" and not diverted):
		print("FAIL ",id," ",path," ",failure," ",m.step," ",m.count," / ",m.total,"  pos=",m.where()," to=",m.goal(),"  ",world.fight.focus.keys())
		problems += 1
	else:
		reports.append({"choice":m.plan,"report":final_report})
		print("PASS ",id," ",path," ",str(final_report).left(160))

func go(point: Vector3):
	if not point.is_finite():
		return
	point.y = world.zone.height(point)+.056
	if world.rides.mounted():
		world.rides.current.position = point
		world.rides.current.still()
	else:
		world.crew.body.position = point
		world.crew.body.velocity = Vector3.ZERO
	world.crew.body.position = point

func play(m,tick: int):
	world.press(KEY_J,false)
	match m.step:
		"swap":
			world.press(KEY_E,true)
		"stars","snipe","rally":
			if m.targets.required_member>=0 and m.targets.required_member!=world.crew.selected:
				world.press(KEY_1+m.targets.required_member,true)
				return
			var target: Vector3 = m.goal()
			if m.time>3.5 or not world.zone.visible_path(m.where(),target):
				var at: Vector3 = target+Vector3.BACK*3.1
				at.y = .06
				go(world.zone.safe_point(at))
			world.press(KEY_Z,true)
			world.press(KEY_J,true)
		"ride","bike":
			go(m.pins[0].at+Vector3.RIGHT*2.7)
			world.press(KEY_V,true)
		"drift":
			# Test the drift accumulator through the same simulation used by a steering input.
			world.rides.current.speed = 9
			world.rides.current.drift = true
			m.course.update(.25)
		"escort":
			go(m.course.traffic.position+Vector3.RIGHT*2.9)
		"jump":
			if not m.course.jump:
				go(m.goal())
				world.rides.current.speed = 13
		"evade":
			if m.arena.beacon is Vector3:
				go(initial+Vector3(0,0,-6.5 if m.arena.pulses%2 else 0))
		"wave","chase","convoy","defend","duel","boss","break":
			attack(m,tick)
		"finale":
			if tick%8==0 and m.count<5:
				world.press(KEY_1+m.count,true)
				world.press(KEY_Z,true)
				world.press(KEY_X,true)
		"split":
			if m.arena.lane in ["","link"]:
				go(m.goal())
				world.press(KEY_F,true)
			else:
				attack(m,tick)
		"disguise":
			world.press(KEY_L,true)
		_:
			go(m.goal())
			world.press(KEY_F,true)

func attack(m,tick: int):
	if world.patrol.count_tracked()==0:
		return
	if tick%4==0:
		world.press(KEY_Z,true)
		if tick%88==0:
			world.press(KEY_E,true)
		if tick%44==0:
			world.press(KEY_X,true)
	if m.time>5 and tick%135==0 and m.goal().is_finite():
		go(world.zone.safe_point(m.goal()+Vector3(0,0,6)))
	world.press(KEY_J,true)
