extends "res://tests/PlayKeys.gd"

func run():
	await keypress(KEY_ENTER)
	await travel_to("sunny")
	for attempt in 2:
		# Constrain just the random draw. The board, guest, input, mission,
		# accounting and subsequent return all use the normal play path.
		var roam = app.world.roam
		check(roam.available.has("e01"),"unlocked lunch")
		roam.available = ["e01"]
		var old_cash: int = app.session.workshop.studio.cash
		var requests: int = app.session.requests
		await wait_frames(269)
		check(roam.event.value=="e01" and app.session.requests==requests,"local preview")
		var quote: int = roam.event.offer.reward.cash
		var point: Vector3 = roam.event.at
		await visit_pin("event","e01")
		check(app.screen=="dialogue" and app.story_key=="e01","start at street")
		await keypress(KEY_ESCAPE)
		check(await play_until_result(),"deliver lunch")
		check(app.settlement.result.first==(attempt==0),"first and replay")
		check(quote==(180 if attempt==0 else 35) and app.session.workshop.studio.cash-old_cash==quote,"authoritative cash")
		check(app.panel.focus=="roam","return shortcut")
		await keypress(KEY_ENTER)
		check(app.screen=="play" and app.world.zone.id=="sunny" and not app.session.board.active,"back in town")
		check(app.world.crew.body.position.distance_to(point)<3.8 and app.street_origin.is_empty(),"original corner")
	check(app.session.board.history.cleared==["e01"],"one first clear")
	print("PASS street offer → mission → original corner, first ¥180 and replay ¥35")
	await goodbye()
