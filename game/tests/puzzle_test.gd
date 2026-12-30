extends "res://tests/RunCases.gd"

func run():
	await keypress(KEY_ENTER)
	await button("group_3")
	await button("row_e04")
	await keypress(KEY_ENTER)
	await keypress(KEY_ESCAPE)
	for i in 480:
		await physics_frame
		if app.screen=="mini":
			break
		control(app.world,app.world.mission)
	keep([])
	check(app.screen=="mini","puzzle ready")
	var p = app.panel
	await snap("puzzle",72)
	await keypress(KEY_R)
	check(p.state=="watch","repeat")
	await wait_frames(214)
	check(p.state=="input","player input")
	var other: int = (p.notes[0]+1)%4
	await keypress(KEY_1+other)
	check(p.mistakes==1 and p.hits==0,"incorrect input")
	await keypress(KEY_ESCAPE)
	check(app.screen=="play" and app.world.mission.step=="puzzle","cancel retains goal")
	if not await play_until_result():
		check(false,"re-enter and solve puzzle")
		return
	await button("next")
	if not await mission("arcade"):
		return
	check(last_solution=="cabinet" and app.session.board.history.cleared.size()==2,"arcade")
	print("PASS Memory challenge, replay, mistake, cancel, second attempt, arcade avoided obstacles and caught ten stars")
	await goodbye()
