extends "res://tests/PlayKeys.gd"

func mission(id: String, route := 0, expected := "") -> bool:
	if app.screen=="board":
		if app.panel.group!=app.catalog.group(id):
			await button("group_"+str(app.catalog.group(id)))
		await button("row_"+id)
		if route:
			await button("route_"+str(route))
		check(app.panel.subject==id and not app.panel.option().is_empty(),"locked or missing "+id)
		await keypress(KEY_ENTER)
	elif app.screen=="pause" and app.panel.subject=="restore":
		await button("restore")
	check(app.screen=="dialogue","opening "+id)
	check(app.story_key==id,app.story_key+" instead of "+id)
	await keypress(KEY_ESCAPE)
	check(app.screen=="play","gameplay "+id)
	if id in app.catalog.OPEN_ROAD:
		check(app.world.zone.bay!=null,"open chapter "+id)
	if id=="m18":
		var scene = app.world
		var plan: Dictionary = scene.mission.plan.duplicate(true)
		var requests: int = app.session.requests
		await keypress(KEY_M)
		check(app.screen=="map" and app.panel.outing,"bay map during run")
		await button("site_market")
		check(app.screen=="play" and scene==app.world and scene.landmark==scene.zone.bay.sites.market.at,"manual detour")
		await keypress(KEY_TAB)
		await button("clear")
		check(app.screen=="play" and not scene.landmark.is_finite(),"resume original objective")
		check(scene==app.world and scene.mission.plan==plan and app.session.requests==requests,"map does not affect run")
	if not await play_until_result(8500):
		check(false,"blocked "+id)
		return false
	check(id in app.session.board.history.cleared,"persisted "+id)
	if expected:
		check(app.settlement.result.outcome.route==expected,"route "+id)
	if id=="m03":
		await button("faust")
		check(app.screen=="board" and app.panel.subject=="faust" and app.panel.ready_to_start,"M03 invitation")
	else:
		await button("next")
	return true
