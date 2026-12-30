extends "res://tests/PlayKeys.gd"

const Profile = preload("res://src/api/LocalProfile.gd")
const Wire = preload("res://src/api/Wire.gd")

func run():
	var name := "p_"+Wire.command_id().left(8)
	var secret := Wire.command_id()
	var s = app.session
	await snap("title")
	await button("account")
	check(app.panel.editing() and app.panel.password.secret,"password mask")
	await snap("login")
	await button("register")
	app.panel.username.text = name
	await keypress(KEY_ENTER)
	check(app.panel.password.has_focus(),"enter switches fields")
	app.panel.password.text = secret
	await keypress(KEY_ENTER)
	check(app.screen=="title" and s.account.role=="player","register")
	check(not FileAccess.get_file_as_string(s.profile.path).contains(secret),"no saved password")
	await keypress(KEY_ENTER)
	check(s.slots.size()==1 and s.slots[0].saveId==s.save_id,"new slot visible immediately")
	var first: String = s.save_id
	check((await s.find_tape(1)).ok,"record tape")
	await app.show_title()
	await button("account")
	await button("logout")
	check(s.account.role=="guest" and s.slots.is_empty(),"guest is separate")
	await keypress(KEY_ENTER)
	var other: String = s.save_id
	check((await s.find_tape(2)).ok,"guest progress")
	await app.show_title()
	await button("account")
	app.panel.username.text = name
	app.panel.password.text = secret+"x"
	await button("submit")
	check(app.screen=="account" and app.panel.problem!="" and s.account.role=="guest","wrong credentials")
	app.panel.password.text = secret
	await button("submit")
	check(s.account.name==name and s.slots.size()==2 and app.panel.slot==2,"import selects moved save")
	s.profile = Profile.new()
	await app.show_title()
	check(s.account.name==name and app.panel.slot==2,"login survives restart")
	await keypress(KEY_ENTER)
	check(s.save_id==other and s.board.history.tapes==[2],"moved slot preserved")
	await app.show_title()
	await button("slot1")
	await keypress(KEY_ENTER)
	check(s.save_id==first and s.board.history.tapes==[1],"old slot untouched")
	await app.show_title()
	await button("account")
	await button("password")
	check(app.screen=="password" and app.panel.edits.all(func(e):return e.secret),"masked password fields")
	await snap("password")
	await keypress(KEY_ESCAPE)
	check(app.screen=="account","cancel change")
	await button("password")
	var old_token: String = s.profile.token
	var changed := Wire.command_id()
	var form = app.panel.edits
	form[0].text = secret
	await keypress(KEY_ENTER)
	check(form[1].has_focus(),"focus new password")
	form[1].text = changed
	await keypress(KEY_TAB)
	check(form[2].has_focus(),"focus confirmation")
	form[2].text = changed+"x"
	var requests: int = s.requests
	await keypress(KEY_ENTER)
	check(app.screen=="password" and app.panel.problem and s.requests==requests,"mismatch stays local")
	form[0].text = "wrong-current"
	form[2].text = changed
	await keypress(KEY_ENTER)
	check(app.screen=="password" and app.panel.problem and s.profile.token==old_token,"incorrect password")
	form[0].text = secret
	await button("submit")
	check(app.screen=="account" and s.profile.token!=old_token,"updated login")
	var stored := FileAccess.get_file_as_string(s.profile.path)
	check(Profile.new().token==s.profile.token and not stored.contains(secret) and not stored.contains(changed),"only new token stored")
	await button("logout")
	await button("account")
	app.panel.username.text = name
	app.panel.password.text = changed
	await button("submit")
	check(app.screen=="title" and s.account.name==name and s.slots.size()==2,"new credentials and migrated slots")
	await button("account")
	await button("logout")
	var guest: String = s.profile.token
	await button("account")
	var path := OS.get_environment("KIVOTOS_TEST_ADMIN_FILE")
	check(path.get_file()=="test-zzzaurak.txt","isolated test admin")
	app.panel.username.text = "zzzaurak"
	app.panel.password.text = FileAccess.get_file_as_string(path).strip_edges()
	await button("bring")
	await button("submit")
	check(s.account.role=="admin" and s.profile.parked_guest==guest,"separate admin login")
	await button("account")
	for action in ["invulnerable","oneShot"]:
		if not s.account[action]:
			await button(action)
	await snap("admin")
	await button("back")
	await keypress(KEY_ENTER)
	check(s.board.entries.all(func(row):return row.choice.has("Available")),"all missions")
	check(s.workshop.garage.size()==30 and s.workshop.studio.interior.owned.size()==217,"all cosmetics")
	app.travel("sunny")
	await idle()
	check(app.screen=="play","enter the district")
	var w = app.world
	var actor = w.crew.active
	var hp: float = actor.hp
	actor.safe = 0
	w.crew.hit(1200)
	check(actor.hp==hp,"invulnerable crew")
	w.rides.call_ride("heavy")
	w.rides.current.safe = 0.0
	hp = w.rides.current.hp
	w.rides.hurt(1200)
	check(w.rides.mounted() and w.rides.current.hp==hp,"invulnerable tank")
	var foe = w.patrol.spawn("mech",Vector3(0,0,-16),500)
	w.patrol.hit(foe,1,Vector3.ZERO)
	check(not foe.alive(),"one shot")
	await keypress(KEY_ESCAPE)
	await button("admin")
	await button("oneShot")
	await button("invulnerable")
	await button("back_to_pause")
	await button("resume")
	check(not s.account.oneShot and not s.account.invulnerable,"assists off")
	foe = w.patrol.spawn("mech",Vector3(0,0,-18),500)
	w.patrol.hit(foe,1,Vector3.ZERO)
	check(foe.alive(),"normal damage restored")
	var tank = w.rides.current
	tank.hp -= 23.
	var condition: float=tank.hp
	w.fight.amount=2
	w.patrol.set_level(3)
	var trip_requests: int=s.requests
	await travel_to("millennium")
	check(app.world==w and w.patrol.stars==3 and w.rides.current==tank,"fast travel retains pursuit and chassis")
	check(w.fight.amount==2 and tank.hp==condition and s.requests==trip_requests,"travel is local and gives no resupply")
	check(tank.position.distance_to(w.zone.point("start"))<1 and w.crew.body.position.distance_to(tank.position)<.25,"driver and tank arrive together")
	await travel_to("abydos")
	check(w.patrol.stars==3 and w.rides.current==tank and w.zone.id=="abydos","second hop uses the same bay")
	await app.show_title()
	await button("account")
	await button("logout")
	check(s.account.role=="guest" and Profile.new().token==guest,"parked guest restored")
	print("PASS  account screen, change password, stored login, moved guest, administrator unlocks, combat toggles and logout")
	await goodbye()
