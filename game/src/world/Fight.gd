extends RefCounted

const Models = preload("res://src/world/Models.gd")
const SignalField = preload("res://src/world/SignalField.gd")
const FLAVORS := ["星屑礼花","绵绵彩烟","蓝屏汽水","草莓甜甜圈"]
const COLORS := [Color("ffb336"),Color("e2d9ff"),Color("3efbff"),Color("ff81bf")]
var world
var focus := {}
var focus_point := Vector3.ZERO
var hit_time := 0.0
var shot_time := 0.0
var kick := 0.0
var hit_stop := 0.0
var shells := []
var streak := 0
var chain := 0.0
var chosen := 0
var amount := 6
var cooldown := 0.0
var charging := false
var hold_time := 0.0
var marks := []
var gifts := []
var support: SignalField
var smoke: Node3D
var buff := 0.0
var fog := 0.0
var cut_in := 0.0
var artist := 0
var link_time := 0.0
var combo := 0
var next_cast := false
var tap := false
var height := 1.0

func setup(parent: Node3D) -> void:
	world = parent

func accent(seconds: float, impulse: float) -> void:
	hit_stop = maxf(hit_stop,seconds)
	kick = maxf(kick,impulse)

func streak_gain() -> void:
	hit_time = .24
	streak += 1
	chain = 5.2
	if streak>=3:
		world.highlight("streak")

func _acquire() -> void:
	var start: Vector3 = world.camera.position
	var direction: Vector3 = -world.camera.global_basis.z
	var finish: Vector3 = start+direction*70.0
	var wall: Dictionary = world.zone.wall(start,finish)
	focus_point = wall.get("position",finish)
	focus = {}
	var assisted: bool = world.app.options.get("assist",true)
	var factor := (.155 if not world.aiming else .081) if assisted else .002
	var best := INF
	var source := origin()
	var choices: Array = world.mission.focus_items()
	for foe in world.patrol.foes:
		if foe.alive() and not foe.puppet:
			choices.append({"foe":foe,"at":foe.center(),"r":foe.radius,"priority":foe.tracked})
	for target in choices:
		var offset: Vector3 = target.at-start
		var distance := direction.dot(offset)
		if distance<.15 or distance>70:
			continue
		var miss := (offset-direction*distance).length()
		var threshold := float(target.r)+minf(distance*factor,5.25)
		var weight: float = miss/threshold+distance*.006-(.13 if target.get("priority",true) else 0)
		if miss<=threshold and weight<best and world.zone.wall(start,target.at).is_empty() and world.zone.wall(source,target.at).is_empty():
			focus = target
			focus_point = target.at
			best = weight
	if focus.is_empty():
		var pedestrian: Dictionary = world.crowd.trace(start,focus_point)
		if pedestrian and world.zone.wall(source,pedestrian.at).is_empty():
			focus=pedestrian
			focus_point=pedestrian.at

func is_boosted(at: Vector3) -> bool:
	return buff>0 and support.position.distance_to(at)<9

func obscured(at: Vector3) -> bool:
	return fog>0 and smoke.position.distance_to(at)<7.5

func clear_fog() -> void:
	fog = 0.0
	if is_instance_valid(smoke):
		smoke.queue_free()
	smoke = null

func origin() -> Vector3:
	var h := 1.08 if not world.crew.active.crouch else .78
	if world.rides.mounted():
		h = 1.61 if world.rides.current.kind!="bike" else .86
	return world.crew.body.position+Vector3.UP*h+world.camera.basis.x*.21

func _deal(target: Dictionary, power: float, start: Vector3, pierce := false) -> bool:
	if target.is_empty() or not pierce and not world.zone.wall(start,target.at).is_empty():
		return false
	if target.has("foe"):
		if not is_instance_valid(target.foe) or not target.foe.alive():
			return false
		world.patrol.hit(target.foe,power*(1.55 if is_boosted(start) else 1),start)
	elif target.has("walker"):
		if not world.crowd.hit(target.walker,power): return false
	else:
		world.mission.pop_target(target)
	hit_time = .18
	return true

func _splash(at: Vector3, radius: float, power: float, skip=null, fireworks := false) -> void:
	if not fireworks and world.street_props.blast(at,radius)>0:
		kick = maxf(kick,.11)
		hit_stop = maxf(hit_stop,.028)
	world.crowd.splash(at,radius,power,not fireworks)
	world.effects.wave(at,radius,Color("ffe07b"),.4)
	world.effects.burst(at,Color("ff946f"),14,radius*.48)
	for foe in world.patrol.foes:
		if foe.alive() and foe!=skip and at.distance_to(foe.center())<=radius+foe.radius:
			world.patrol.hit(foe,power,at)

func _primary() -> void:
	var actor = world.crew.active
	if world.crew.dress or world.rides.repair>0 or charging:
		return
	var vehicle: bool = world.rides.mounted() and world.rides.current.kind not in ["bike","car","taxi"]
	var power: float = actor.data.power
	var area: bool = actor.index==2
	if vehicle:
		var ride = world.rides.current
		if ride.delay>0:
			return
		ride.delay = .68 if ride.kind=="heavy" else .29
		power = 110 if ride.kind=="heavy" else 42
		area = true
	elif not actor.use_primary():
		return
	if world.mission.noisy(focus):
		return
	var start := origin()
	var color: Color = Models.PALETTE[actor.index]
	var cannon: bool = vehicle and world.rides.current.kind in ["light","heavy"]
	if cannon:
		world.sfx("cannon")
	elif area:
		world.sfx("pop")
	elif actor.index==3:
		world.sfx("light")
	else:
		world.sfx("pulse")
	shot_time = .104
	world.patrol.incident(start)
	var wall: Dictionary = world.zone.wall(start,focus_point)
	var end: Vector3 = wall.get("position",focus_point)
	if area and focus.is_empty():
		end = world.street_props.aim(start,end)
	# The new barrels have different lengths. Leave hit tests at the usual
	# origin so a long gun cannot shoot past a wall at point-blank range.
	var tip := start
	if vehicle and world.rides.current.model.muzzle:
		var muzzle: Vector3 = world.rides.current.model.muzzle.global_position
		if start.distance_to(muzzle)<start.distance_to(end) and world.zone.wall(start,muzzle).is_empty():
			tip = muzzle
	if cannon:
		var heavy: bool = world.rides.current.kind=="heavy"
		var shell: MeshInstance3D = world.effects.discharge(tip,end,heavy)
		world.rides.current.recoil(heavy)
		kick = maxf(kick,.16 if heavy else .085)
		shells.append({"node":shell,"source":start,"target":focus,"end":end,"power":power,"heavy":heavy})
		return
	world.effects.trace(tip,end,color,.155 if area or actor.index==3 else .064)
	world.effects.burst(tip-world.camera.basis.z*(.08 if tip!=start else .36),color,3,.18)
	var connected := _deal(focus,power,start)
	if area:
		_splash(end,3.54,power*.71,focus.get("foe"))
	elif not connected:
		world.effects.burst(end,color,4,.37)
	if not focus and not area:
		streak = 0

func _fly_shells(dt: float) -> void:
	for shot in shells.duplicate():
		var shell: Node3D = shot.node
		var advance := dt*(102.0 if shot.heavy else 88.0)
		var point: Vector3 = shot.end
		var enemy = shot.target.get("foe")
		# Preserve a clean lock through the short flight. A retreat or a
		# wave change leaves the last aim point and never reassigns a hit.
		if is_instance_valid(enemy) and enemy.alive() and world.zone.wall(shell.position,enemy.center()).is_empty():
			point = enemy.center()
			shot.end = point
		shell.position = shell.position.move_toward(point,advance)
		if not shell.position.is_equal_approx(point):
			continue
		var direct := false
		if is_instance_valid(enemy) and enemy.alive() and point.distance_to(enemy.center())<=enemy.radius:
			direct = _deal({"foe":enemy,"at":point},shot.power,shot.source)
		elif shot.target.has("pad") and world.mission.focus_items().has(shot.target):
			direct = _deal(shot.target,shot.power,shot.source)
		world.effects.detonate(point,shot.heavy)
		_splash(point,4.12 if shot.heavy else 3.54,shot.power*.71,enemy if direct else null)
		world.sfx("boom")
		if direct:
			accent(.045 if shot.heavy else .021,.18 if shot.heavy else .09)
		shell.queue_free()
		shells.erase(shot)

func _lineup(origin_point: Vector3, direction: Vector3, cosine: float, through := false) -> Array:
	var result := []
	for foe in world.patrol.foes:
		if not foe.alive() or foe.puppet:
			continue
		var delta: Vector3 = foe.center()-origin_point
		if direction.dot(delta.normalized())<cosine or delta.length()>66:
			continue
		if through or world.zone.wall(origin_point,foe.center()).is_empty():
			result.append(foe)
	result.sort_custom(func(a,b):return origin_point.distance_to(a.center())<origin_point.distance_to(b.center()))
	return result

func _special() -> void:
	var actor = world.crew.active
	if actor.cooldown>0 or actor.stunned>0 or world.crew.dress or charging:
		return
	if world.mission.noisy({}):
		return
	actor.reload_time = 0
	actor.cooldown = actor.data.cd
	actor.delay = .85
	actor.pose(["Exs","Normal_Callsign","Normal_Attack_Ing"],1.09)
	actor.safe = 1.38
	if link_time>0 and artist!=actor.index:
		combo += 1
		world.highlight("link")
	else:
		combo = 1
	artist = actor.index
	cut_in = 1.32
	link_time = 4.7
	world.sfx("skill")
	world.patrol.incident(world.crew.body.position,2)
	var start := origin()
	var color: Color = Models.PALETTE[actor.index]
	var direction := start.direction_to(focus_point)
	var twin: bool = artist in [0,1] and world.crew.members[1-artist].present and world.crew.members[1-artist].stunned<=0
	var boost := (1.55 if is_boosted(start) else 1.0)*(1.0+(combo-1)*.075)
	world.effects.wave(world.crew.body.position+Vector3.UP*.15,4.2,color)
	if focus.has("pad") and artist!=4:
		_deal(focus,0,start)
	match artist:
		0:
			for n in range(-5,6):
				var to := start+direction.rotated(Vector3.UP,n*.134)*26.0
				var end: Vector3=world.zone.wall(start,to).get("position",to)
				world.effects.trace(start,end,color,.132,.52)
				_deal(world.crowd.trace(start,end),103*boost,start)
			for foe in _lineup(start,direction,.70):
				world.patrol.hit(foe,103*boost,start)
				if twin:
					foe.burn = 4
		1:
			var targets := _lineup(start,direction,.28)
			if targets.is_empty() and focus.has("walker"):
				_deal(focus,51*boost,start)
			for i in 5:
				if targets.is_empty():
					world.effects.trace(start,focus_point+Vector3(randf()-.5,randf()-.5,0),color,.12,.5)
					continue
				var who = targets[i%targets.size()]
				world.effects.trace(start+Vector3.UP*(i-2)*.22,who.center(),color,.155,.62)
				world.patrol.hit(who,51*boost,start)
				if twin:
					who.burn = 4.1
		2:
			world.effects.trace(start,focus_point,color,.41,.42)
			_splash(focus_point,8.52,283*boost)
			world.sfx("boom")
		3:
			var charged: bool = actor.charge==2
			var end := start+direction*70
			if not charged:
				end = world.zone.wall(start,end).get("position",end)
			world.effects.light_sword(start+direction*minf(.72,start.distance_to(end)*.25),end,color,charged)
			world.sfx("light")
			_deal(world.crowd.trace(start,end),178*boost,start,charged)
			for foe in _lineup(start,direction,.83,charged):
				if (foe.center()-start).cross(direction).length()<=2.4+foe.radius:
					world.patrol.hit(foe,(178+actor.charge*95)*boost,start)
			actor.charge = 0
		4:
			if is_instance_valid(support):
				support.queue_free()
			support = SignalField.new()
			world.add_child(support)
			support.deploy(world,color)
			buff = 12
	hit_time = .33

func next_gift() -> void:
	if charging:
		return
	chosen = (3 if chosen==1 else 1) if _sneaking() else (chosen+1)%4
	world.notice("投掷物  ·  "+FLAVORS[chosen],1.2)
	world.sfx("tick")

func _sneaking() -> bool:
	return world.mission.key=="m10" and world.mission.step=="stealth" and world.mission.quiet()

func hold() -> void:
	if cooldown>0 or amount==0 or (world.crew.dress and not _sneaking()) or charging:
		return
	charging = true
	hold_time = 0
	for i in 12:
		marks.append(Models.box(world,origin(),Vector3.ONE*.083,Color("ffed76"),true))

func _gift_end() -> Vector3:
	var distance := clampf(8+hold_time*6.5+world.pitch*9,3.4,22)
	if focus:
		distance = minf(26,origin().distance_to(focus_point))
	var start := origin()
	var end: Vector3 = start+Vector3.FORWARD.rotated(Vector3.UP,world.yaw)*distance
	if _sneaking() and hold_time<.3 and not world.mission.pins.is_empty():
		var gate: Vector3 = world.mission.pins.front().at
		if gate.distance_to(start)<19.0:
			end = gate
			if chosen==3:
				end.x = -5.3 if gate.x>0 else 5.3
	if focus:
		end = start.lerp(focus_point,minf(1,26/maxf(.1,start.distance_to(focus_point))))
	var obstacle: Dictionary = world.zone.wall(start,end)
	end = obstacle.get("position",end)
	end.y = world.zone.height(end)+.3
	return end

func _arc(a: Vector3, b: Vector3, t: float) -> Vector3:
	return a.lerp(b,t)+Vector3.UP*12*t*(1-t)

func cancel() -> void:
	charging = false
	for node in marks:
		node.queue_free()
	marks.clear()
	next_cast = false
	tap = false

func release() -> void:
	if not charging:
		return
	cancel()
	if not (_sneaking() and chosen in [1,3]) and world.mission.noisy({}):
		return
	amount -= 1
	cooldown = 3
	var member = world.crew.active
	var on_foot: bool = not world.rides.mounted()
	if on_foot:
		member.toss()
	var point: Vector3 = member.hand_position() if on_foot else origin()
	var token := world.effects.ring(world,point,.22,COLORS[chosen],.43) as Node3D
	gifts.append({"object":token,"a":point,"b":_gift_end(),"kind":chosen,"t":0.0,
		"passer":member,"windup":.28 if on_foot else 0.0,"quiet":_sneaking()})
	world.sfx("switch")

func deploy_smoke(point: Vector3) -> void:
	clear_fog()
	fog = 8.0
	smoke = Node3D.new()
	world.add_child(smoke)
	smoke.position = point
	for i in 7:
		var cloud := SphereMesh.new()
		cloud.radius = randf_range(1.7,3.75)
		cloud.height = cloud.radius*1.72
		var loc := Vector3(randf_range(-4,4),randf_range(1,2),randf_range(-4,4))
		Models.shape(smoke,cloud,loc,Color("d6ecff32") if _sneaking() else Color("d6ecff58"))

func _surprise(point: Vector3, kind: int) -> void:
	world.effects.burst(point+Vector3.UP*.5,COLORS[kind],17,1.7)
	world.effects.wave(point,6.0,COLORS[kind],.67)
	world.sfx("tick" if _sneaking() else "boom")
	if kind==3 and _sneaking():
		world.mission.course.bait(point)
		return
	if kind==0:
		# Festival fireworks disperse witnesses. They must not start and
		# immediately cancel a new upload from a pedestrian or roadblock.
		_splash(point,6.5,107,null,true)
	if kind in [0,1]:
		world.patrol.cancel_upload()
	if kind==1:
		deploy_smoke(point)
	for foe in world.patrol.foes:
		if not foe.alive() or foe.position.distance_to(point)>12:
			continue
		if kind==2:
			foe.dazed = 7.5 if foe.kind in foe.VEHICLES else 2.45
		if kind==3:
			foe.dazed = 15 if foe.kind=="Fubuki" else 3
			world.effects.popup(foe.center()+Vector3.UP,"甜甜圈！",Color("ff9aba"))

func update(dt: float) -> void:
	kick = maxf(0,kick-dt)
	if shells:
		_fly_shells(dt)
	hit_time = maxf(0,hit_time-dt)
	shot_time = maxf(0,shot_time-dt)
	cut_in = maxf(0,cut_in-dt)
	link_time = maxf(0,link_time-dt)
	chain = maxf(0,chain-dt)
	if chain<=0:
		streak = 0
	cooldown = maxf(0,cooldown-dt)
	if buff>0:
		buff = maxf(0,buff-dt)
		support.advance(dt,buff)
		if buff<=0:
			support.queue_free()
			support = null
	if fog>0:
		fog = maxf(0,fog-dt)
		if fog<=0:
			clear_fog()
	_acquire()
	if next_cast:
		_special()
		next_cast = false
	elif world.held or tap:
		_primary()
	tap = false
	if charging:
		hold_time += dt
		var end := _gift_end()
		for i in marks.size():
			marks[i].position = _arc(origin(),end,(i+1.0)/marks.size())
	for gift in gifts.duplicate():
		if gift.quiet and not _sneaking():
			gifts.erase(gift)
			gift.object.queue_free()
			continue
		if gift.windup>0 and gift.passer==world.crew.active and not world.rides.mounted():
			gift.windup -= dt
			gift.a = gift.passer.hand_position()
			gift.object.position = gift.a
			continue
		gift.t = minf(1,gift.t+dt*1.35)
		gift.object.position = _arc(gift.a,gift.b,gift.t)
		gift.object.rotation.x += dt*11
		if gift.t>=1:
			_surprise(gift.b,gift.kind)
			gifts.erase(gift)
			gift.object.queue_free()
