extends "res://tests/RunCases.gd"

func run():
	await keypress(KEY_ENTER)
	if app.screen=="pause" and app.panel.subject=="restore" and app.catalog.key(app.session.board.active.choice) in app.session.board.history.cleared:
		await button("abandon")
		await button("drop")
	for i in 26:
		var id := "m%02d"%i
		if id not in app.session.board.history.cleared:
			if not await mission(id,0,"quiet" if id in app.catalog.HEISTS else "standard"):
				return
	check(app.session.board.access.postgame and "chaos" in app.session.board.history.endings,"first ending")
	print("MAIN DONE → 26 chapters and postgame")
	if app.screen=="pause":
		await button("abandon")
		await button("drop")
	await pickup_tapes()
	check(app.session.board.history.tapes.size()==10,"10 tapes")
	if app.screen!="play":
		await travel_to("eridu")
	await keypress(KEY_U)
	for i in 6:
		await keypress(KEY_O)
		check(app.world.patrol.stars==(i+1)%6,"sandbox patrol")
	await keypress(KEY_P)
	for entry in app.session.board.entries:
		if entry.key not in app.session.board.history.cleared:
			if not await mission(entry.key):
				return
	check(app.session.board.history.cleared.size()==53,"53 activities")
	print("ALL TASKS CLEARED")
	for id in ["m05","m10","m14"]:
		if not await mission(id,1,"loud"):
			return
		divert_on = 1
		if not await mission(id,0,"diverted"):
			return
		divert_on = -1
	await button("go_studio")
	for track in ["story","test","art","code","art","code"]:
		await button("buy_"+track)
	await button("go_board")
	for i in [1,2]:
		if not await mission("m25",i):
			return
	check(app.session.board.history.endings.size()==3,"all endings")
	await button("go_archive")
	var revision: int = app.session.revision
	for ending in app.catalog.ENDINGS:
		await button("watch_"+ending)
		check(app.screen=="credits" and app.panel.from_archive,"replay "+ending)
		await keypress(KEY_ENTER)
		check(app.screen=="archive" and app.session.revision==revision,"free replay")
	await play_collection()
	var career: Dictionary = await app.session.read_career()
	check(career.ok,"read completed career")
	var total: Dictionary = career.value.overall
	check(total.progress.activities.current==53 and total.progress.mainStory.current==26,"real activity coverage")
	check(total.progress.endings.current==3 and total.progress.tapes.current==10,"endings and tapes")
	check(total.runs.quiet>=3 and total.runs.loud>=3 and total.runs.diverted>=3,"heist routes")
	check(total.economy.balance==app.session.workshop.studio.cash and app.session.revision==revision,"read-only career")
	check(career.value.achievements.all(func(a):return a.unlocked or a.badge=="investor"),"earned titles")
	print("PASS Keyboard campaign → 53 activities, 10 tapes, three routes per heist, all 3 endings")
	await goodbye()
