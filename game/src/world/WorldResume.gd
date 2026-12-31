extends RefCounted
## Rebuild dynamic nodes against the original atlas anchor. Restoring an
## absolute position against the *current* district would shift the entire
## scene after a bridge crossing. No backend-owned inventory is stored here.
const Fields = preload("res://src/play/ResumeFields.gd")
const Stage = preload("res://src/play/StageResume.gd")
const District = preload("res://src/world/District.gd")
const Ride = preload("res://src/world/Ride.gd")
const VIEW := ["yaw","pitch","zoom","distance","elapsed","landmark","visited","highlights","hud_time","banner_time"]
const MEMBER := ["hp","stunned","magazine","reload_time","charge","cooldown","delay","quiet","safe","crouch"]
const CAR := ["kind","position","heading","hp","delay","safe","boost","drifting","age"]
const BUS := ["kind","mid","phase","limit","speed","wait"]
const WALKER := ["dist","panic","stun","hp","speed","stride","sprint"]
const FIGHT := ["amount","chosen","cooldown","combo","link_time","artist","chain","streak"]
const PATROL := ["stars","minimum","upload","cooldown","lost","aviation","sequence","delay","knockouts",
	"last_point","quiet","hostile","assists"]
const FOE := ["position","rotation","hp","shoot","age","recovery","flank","sidestep","frozen","puppet",
	"dazed","burn","burn_tick","slam","spawn","air_slot","air_velocity","seed_angle"]

static func capture(w) -> Dictionary:
	var here: Vector3=w.crew.body.position
	var data := {"origin":w.zone.bay.origin if w.zone.bay else w.zone.id,"district":w.zone.id,
		"at":here,"facing":w.crew.body.rotation.y,"leader":w.crew.selected,"previous":w.crew.previous,
		"dress":w.crew.dress,"hour":w.sky.get_hour(),"wind":w.sky.wind,"station":w.fm.station,
		"view":Fields.capture(w,VIEW),"members":w.crew.members.map(func(a):return Fields.capture(a,MEMBER)),
		"fight":Fields.capture(w.fight,FIGHT),"patrol":Fields.capture(w.patrol,PATROL),
		"broken":w.street_props.broken.duplicate(),"foes":[],"warnings":[],"cars":[],"buses":[],"repair":w.rides.repair}
	if w.mission.active:
		data.stage=Stage.capture(w.mission)
	else:
		data.roam=Fields.capture(w.roam,["past","event_clock","selection"])
		if w.roam.event:
			data.event=[w.roam.event.value,w.roam.event.at]
	for car in w.rides.parked:
		if car.automatic or car.is_queued_for_deletion(): continue
		var vehicle := Fields.capture(car,CAR)
		vehicle.finish=car.model.finish
		vehicle.driven=car==w.rides.current
		vehicle.ordered=car==w.mission.course.ordered
		data.cars.append(vehicle)
	var traffic=w.rides.traffic
	data.vacancies=traffic.vacancies.duplicate(true)
	for bus in traffic.fleet:
		var line := Fields.capture(bus,BUS)
		if is_instance_valid(bus.node) and bus.node.automatic:
			data.buses.append(line)
		else:
			line.wait=12.
			data.vacancies.append(line)
	var crossing: Dictionary=traffic.crossing
	if crossing and is_instance_valid(crossing.node) and crossing.node.automatic:
		data.crossing=Fields.capture(crossing,["route","index","speed","wait"])
		data.crossing.car=Fields.capture(crossing.node,CAR)
	data.walkers=[]
	for walker in w.crowd.walkers:
		var person := Fields.capture(walker,WALKER)
		person.scale=walker.node.scale
		person.frame=walker.ap.current_animation_position
		data.walkers.append(person)
	for foe in w.patrol.foes:
		if not foe.alive(): continue
		var enemy := Fields.capture(foe,FOE)
		enemy.kind=foe.kind
		enemy.maximum=foe.maximum
		enemy.tracked=foe.tracked
		enemy.elite=foe.elite
		enemy.boss=foe==w.mission.arena.boss
		data.foes.append(enemy)
	for warning in w.patrol.blasts:
		data.warnings.append(Fields.capture(warning,["at","radius","amount","life","time"]))
	if w.fight.fog>0: data.smoke=[w.fight.smoke.position,w.fight.fog]
	if w.fight.buff>0: data.support=[w.fight.support.position,w.fight.buff]
	return data

static func valid(data: Dictionary, app, plan: Dictionary) -> bool:
	if not data.get("at") is Vector3 or not data.at.is_finite() or data.at.length()>2500.: return false
	if not data.get("leader") in range(5) or data.get("members",[]).size()!=5: return false
	if not data.get("station") in range(7) or not data.get("fight",{}).get("chosen") in range(4): return false
	if not data.get("view") is Dictionary or not data.get("patrol") is Dictionary: return false
	if plan:
		var key: String=app.catalog.key(plan)
		if data.get("origin")!=app.catalog.zone(key) or data.get("stage",{}).get("key")!=key: return false
	else:
		if data.has("stage") or not data.has("roam"): return false
		if data.get("origin")!="club" and data.get("origin") not in app.session.board.access.districts: return false
		if data.get("district")!="club" and data.get("district") not in app.session.board.access.districts: return false
	if data.has("crossing") and data.crossing.car.kind not in Ride.INFO: return false
	for car in data.cars+data.buses+data.vacancies:
		if not car.kind in Ride.INFO: return false
	for enemy in data.foes:
		if enemy.kind not in ["heli","convoy","patrol","heavy","light","mech"] and enemy.kind not in app.catalog.names:
			return false
	return true

static func restore(w, data: Dictionary) -> bool:
	w.sky.set_hour(data.hour)
	w.sky.set_wind(data.wind)
	w.fm.station=data.station
	w.crew.reset_position(data.at)
	if w.zone.bay:
		w._crossing()
		if w.zone.id!=data.district: return false
	if w.mission.active:
		if not Stage.restore(w.mission,data.stage): return false
	else:
		Fields.restore(w.roam,["past","event_clock","selection"],data.roam)
		if w.roam.story and w.roam.selection in range(w.roam.chapter.offers.size()):
			w.roam.story.offer=w.roam.chapter.offers[w.roam.selection]
		if data.has("event") and data.event[0] in w.roam.available:
			w.roam._place_event(data.event[0],data.event[1])
	# Objective setup can mount actors, change costumes or position the
	# camera. Reapply the player's state after that setup has run.
	if w.rides.mounted(): w.rides.leave()
	w.crew.set_outfit(data.dress)
	if not w.crew.select(data.leader): return false
	w.crew.previous=data.previous
	for actor in w.crew.members:
		Fields.restore(actor,MEMBER,data.members[actor.index])
	w.crew.reset_position(data.at)
	w.crew.body.rotation.y=data.facing
	_restore_rides(w,data)
	_restore_walkers(w,data)
	_restore_patrol(w,data)
	Fields.restore(w.fight,FIGHT,data.fight)
	if data.has("smoke"):
		w.fight.deploy_smoke(data.smoke[0])
		w.fight.fog=data.smoke[1]
	if data.has("support"):
		w.fight.support=w.fight.SignalField.new()
		w.add_child(w.fight.support)
		w.fight.support.deploy(w,w.Models.PALETTE[4])
		w.fight.support.position=data.support[0]
		w.fight.buff=data.support[1]
	Fields.restore(w,VIEW,data.view)
	w.street_props.broken=data.broken
	w.street_props.smashed=data.broken.size()
	w.street_props.relocate()
	w.toast_time=0.
	w._follow(1.)
	w.gps.update(1.)
	w.zone.present(w.sky.wind,w.sky,w.camera)
	w.music_stage()
	return true

static func _restore_rides(w, data: Dictionary) -> void:
	var pool=w.rides
	var traffic=pool.traffic
	# Rebuild parked vehicles including a bike left at a mission marker.
	# Leave the throttle released until new input arrives.
	for car in pool.parked.duplicate():
		pool._remove(car)
	traffic.fleet.clear()
	traffic.vacancies=data.vacancies.duplicate(true)
	if data.has("crossing"):
		var route: Dictionary=data.crossing.duplicate()
		var shuttle: Dictionary=route.car
		route.erase("car")
		route.node=pool.park(shuttle.kind,shuttle.position,shuttle.heading)
		route.node.automatic=true
		route.node.start_engine(w.audio)
		traffic.crossing=route
	for vehicle in data.cars:
		var car=pool.park(vehicle.kind,vehicle.position,vehicle.heading)
		car.position=vehicle.position
		if vehicle.ordered: w.mission.course.ordered=car
		if vehicle.driven: pool.enter(car)
		else: car.repaint(vehicle.finish)
		Fields.restore(car,CAR,vehicle)
		car.still()
	pool.repair=data.repair
	for bus in data.buses:
		var pace: float=bus.speed
		var wait: float=bus.wait
		traffic._dispatch(bus.duplicate())
		traffic.fleet.back().speed=pace
		traffic.fleet.back().wait=wait

static func _restore_walkers(w, data: Dictionary) -> void:
	# A quality change may swap the pedestrian pool for a smaller one.
	# Keep the newly spaced routes in that case.
	var crowd=w.crowd
	if crowd.walkers.size()!=data.walkers.size() or w.zone.id=="eridu": return
	for i in crowd.walkers.size():
		var person: Dictionary=crowd.walkers[i]
		if person.has("stroll") and person.stroll.is_empty(): continue
		var saved: Dictionary=data.walkers[i]
		Fields.restore(person,WALKER,saved)
		person.node.scale=saved.scale
		crowd._place(person)
		var clip := "Street/Hurry" if person.panic>0 else "Street/Stroll"
		if person.stun>0: clip="Street/Dazed" if person.hp<=0 else "Street/Flinch"
		person.ap.play(clip,0.)
		person.ap.seek(saved.frame,true)

static func _restore_patrol(w, data: Dictionary) -> void:
	var patrol=w.patrol
	patrol.reset()
	Fields.restore(patrol,PATROL,data.patrol)
	for enemy in data.foes:
		var foe=patrol.spawn(enemy.kind,enemy.position,int(enemy.maximum),enemy.tracked,enemy.elite)
		Fields.restore(foe,FOE,enemy)
		if enemy.boss: w.mission.arena.boss=foe
	for entry in data.warnings:
		patrol.warning(entry.at,entry.radius,entry.amount,entry.time)
		patrol.blasts.back().life=entry.life
