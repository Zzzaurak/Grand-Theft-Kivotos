extends "res://tests/PlayKeys.gd"

const Store = preload("res://src/api/ResumeStore.gd")

func run():
	await keypress(KEY_ENTER)
	check(app.screen=="board","a new game starts at the board")
	await app.show_title()
	await keypress(KEY_ENTER)
	check(app.screen=="play" and app.world.zone.id=="club","no local record returns home")
	await travel_to("sunny")
	var bay=app.world
	bay.crew.select(2)
	bay.crew.reset_position(Vector3(0,.06,-19))
	bay.rides.call_ride("heavy")
	bay.rides.current.hp-=51.
	bay.crew.active.magazine=2
	bay.fight.amount=3
	bay.fm.station=3
	bay.sky.set_hour(17.8)
	bay.landmark=bay.zone.point("garage")
	bay.patrol.set_level(2)
	var at: Vector3=bay.rides.current.position
	var dest_point: Vector3=bay.landmark
	var condition: float=bay.rides.current.hp
	var save: String=app.session.save_id
	await keypress(KEY_ESCAPE)
	await button("title")
	# Discard the entire UI and session so a cached World cannot pass.
	app.sound.close(app)
	app.queue_free()
	await process_frame
	app = preload("res://main.tscn").instantiate()
	root.add_child(app)
	await idle()
	await keypress(KEY_2)
	await keypress(KEY_ENTER)
	check(app.screen=="board" and app.session.save_id!=save,"new slot isolated")
	await app.show_title()
	await keypress(KEY_1)
	await keypress(KEY_ENTER)
	check(app.screen=="play" and app.session.save_id==save,"resume selected slot")
	bay=app.world
	check(bay.zone.id=="sunny" and bay.crew.selected==2 and bay.rides.mounted(),"same street, member and vehicle")
	check(bay.rides.current.position.distance_to(at)<.2 and bay.rides.current.kind=="heavy" and bay.rides.current.hp==condition,"same location and durability")
	check(bay.crew.active.magazine==2 and bay.fight.amount==3 and bay.patrol.stars==2,"inventory and wanted level")
	check(bay.landmark.distance_to(dest_point)<.01 and absf(bay.sky.get_hour()-17.8)<.08 and bay.fm.station==3,"GPS, hour and radio")
	await snap("resumed_tank")
	await travel_to("club")
	await app.show_title()
	await keypress(KEY_ENTER)
	check(app.world.zone.id=="club" and app.outside!=null,"club retains suspended bay")
	await travel_to("sunny")
	check(app.world.patrol.stars==2 and app.world.rides.current.hp==condition,"leaving club resumes chase after reload")
	var file := Store.path(app.session)
	await app.show_title()
	var corrupt := FileAccess.open(file,FileAccess.WRITE)
	corrupt.store_buffer(PackedByteArray([1,2,3]))
	corrupt.close()
	await keypress(KEY_ENTER)
	check(app.world.zone.id=="club" and app.session.save_id==save,"damaged local scene does not damage the save")
	print("PASS continue after scene restart, isolated slots, crew, vehicle, GPS, chase, club and damaged record fallback")
	await goodbye()
