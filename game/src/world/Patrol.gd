extends RefCounted

const Opponent = preload("res://src/world/Opponent.gd")
const Models = preload("res://src/world/Models.gd")
const TEAMS := [
	[],["Kirino","Fubuki","JTF Mob"], ["Kanna","patrol","JTF Mob"],
	["Yuuka","Noa","Asuna","Karin","Akane"], ["Neru","Toki (Battle)","Miyako","Miyu","Moe","Saki"],
	["mech","Rio","heavy","mech"]
]
var world
var foes: Array[Opponent] = []
var stars := 0
var minimum := 0
var upload := 0.0
var cooldown := 0.0
var lost := 0.0
var exposure := 0.0
var aviation := 0.0
var sequence := 0
var delay := 0.0
var blasts := []
var shots := []
var knockouts := 0
var last_point := Vector3.ZERO
var quiet := false
var visible := false
var hostile := true
var assists := 0

func setup(parent: Node3D) -> void:
	world = parent

func spawn(kind: String, point: Vector3, health := 70, required := true, boss := false) -> Opponent:
	var foe := Opponent.new()
	world.add_child(foe)
	if not kind=="heli":
		point = world.zone.safe_point(point,1.52 if kind in Opponent.VEHICLES else .49)
		point.y = world.zone.height(point)+.056
	foe.build(world,kind,point,health,required,boss)
	foes.append(foe)
	if kind!="heli":
		world.effects.wave(point,1.08,Color("fd759f"))
	return foe

func count_tracked() -> int:
	var total := 0
	for foe in foes:
		if foe.tracked and foe.alive():
			total += 1
	return total

func hit(foe: Opponent, damage: float, _origin: Vector3) -> void:
	if not foe.alive() or foe.puppet:
		return
	var actual := ceili(foe.hp) if damage>0 and world.assist_enabled("oneShot") else mini(ceili(damage),ceili(foe.hp))
	foe.hit_time = .18
	foe.hp -= actual
	var at := foe.center()+Vector3(randf_range(-.32,.32),foe.radius*.5,0)
	world.effects.popup(at,str(actual),Color("fff491") if actual>45 else Color.WHITE)
	world.effects.burst(foe.center(),Color("ffcc45"),3,.64)
	if foe.hp<=0:
		if foe.tracked and foe.kind=="convoy" and world.mission.key=="m05":
			world.mission.drop_budget(foe,2 if world.mission.cargo.is_empty() else 1)
		foe.retreat()
		world.sfx("break")
		knockouts += 1
		if foe.elite:
			world.fight.accent(.092 if world.mission.step=="break" else .066,.29)
			world.highlight("showdown")
		elif foe.tracked and foe.kind in ["heli","convoy","mech"]:
			world.fight.accent(.05,.21)
		if foe.kind=="heli":
			aviation = 60
			world.notice("航空队申请返航！  ·  60 秒空域清净",2.4)
		if not world.mission.active and not foe.tracked:
			assists += 1
			if assists>=stars or foe.kind=="heli":
				assists = 0
				set_level(mini(5,stars+1))
		world.fight.streak_gain()

func volley(foe: Opponent, player: Vector3) -> void:
	var start := foe.center()
	if foe.vehicle and foe.vehicle.muzzle:
		var tip := foe.vehicle.muzzle.global_position
		if world.zone.wall(start,tip).is_empty():
			start = tip
	var duration := clampf(start.distance_to(player)/16.0,.41,1.95)
	var end := player+Vector3.UP*.83
	var mounted: bool = world.rides.mounted()
	if randf()<.31 and not foe.elite:
		end += Vector3(randf_range(-1.5,1.5),-.09,randf_range(-1.5,1.5))
	var orb := SphereMesh.new()
	orb.radius = .17
	orb.height = .34
	var node := Models.shape(world,orb,start,Color("ff6596"))
	world.effects.ring(node,Vector3.ZERO,.29,Color("fffbd3"),.17).rotation.x = PI/2
	var amount := 10 if foe.kind in Opponent.VEHICLES or foe.elite else 7
	if mounted:
		amount += 1
	shots.append({"node":node,"at":start,"end":end,"time":duration,"life":duration,"amount":amount})
	if start.distance_to(player)<16:
		world.sfx("bubble")

func warning(place: Vector3, radius: float, power: int, duration: float) -> void:
	var at := Vector3(place.x,world.zone.height(place)+.143,place.z)
	var circle := world.effects.ring(world,at,radius,Color("ff5682"),.055) as MeshInstance3D
	var disc := CylinderMesh.new()
	disc.height = .025
	disc.top_radius = radius
	disc.bottom_radius = radius
	var inner := Models.shape(circle,disc,Vector3.ZERO,Color("ff48665f"))
	blasts.append({"at":at,"zone":circle,"inner":inner,"radius":radius,"life":duration,"time":duration,"amount":power})
	world.sfx("warn")

func _damage(amount: float) -> void:
	if world.app.options.get("easy",false):
		amount *= .52
	if world.rides.mounted():
		world.rides.hurt(amount)
	else:
		world.crew.hit(amount)

func _tick_shots(dt: float, player: Vector3) -> void:
	for blast in blasts.duplicate():
		blast.life -= dt
		blast.inner.scale = Vector3.ONE*clampf(1-blast.life/blast.time,0,1)
		if blast.life<=0:
			blast.zone.queue_free()
			blasts.erase(blast)
			world.effects.burst(blast.at+Vector3.UP,Color("f788c0"),14,blast.radius*.8)
			world.effects.wave(blast.at,blast.radius+.6,Color("ff98e3"))
			if player.distance_to(blast.at)<blast.radius and player.y-world.zone.height(player)<.85:
				_damage(blast.amount)
			world.crowd.splash(blast.at,blast.radius,blast.amount,false)
			world.sfx("boom")
	for shot in shots.duplicate():
		shot.life -= dt
		var point: Vector3 = shot.at.lerp(shot.end,clampf(1-shot.life/shot.time,0,1))
		var struck: Dictionary=world.crowd.trace(shot.node.position,point)
		if struck:
			world.crowd.hit(struck.walker,shot.amount,false)
			shot.node.queue_free()
			shots.erase(shot)
			continue
		shot.node.position = point
		var close := point.distance_to(player+Vector3.UP*.86)<(1.59 if world.rides.mounted() else .73)
		if close:
			_damage(shot.amount)
		if close or shot.life<=0:
			shot.node.queue_free()
			shots.erase(shot)

func clear_hazards() -> void:
	for shot in shots:
		shot.node.queue_free()
	for blast in blasts:
		blast.zone.queue_free()
	shots.clear()
	blasts.clear()

func reset() -> void:
	clear_hazards()
	for foe in foes:
		foe.queue_free()
	foes.clear()
	stars = 0
	minimum = 0
	delay = 0
	upload = 0
	aviation = 0
	lost = 0
	visible = false

func set_level(level: int, forced := false) -> void:
	if forced:
		minimum = level
	var requested := clampi(level,minimum,5)
	if stars==requested:
		return
	stars = requested
	lost = 0
	delay = .35
	if stars>=1:
		world.music_stage()
		world.sfx("siren")
	if stars<=0:
		for foe in foes:
			if not foe.tracked and foe.alive():
				foe.retreat()
		world.music_stage()

func relieve(level: int) -> void:
	if stars<=level and minimum==0:
		set_level(0)
	cancel_upload()

func incident(at: Vector3, severity := 1) -> void:
	if world.mission.active or world.zone.id=="club":
		return
	if stars<=0 and upload<=0 and cooldown<=0:
		if world.app.has_pass() and severity==1:
			world.notice("吹雪的甜甜圈谢礼  ·  本次已免除一星追逐")
			cooldown = 7
			return
		last_point = at
		upload = 8.0
		world.sfx("warn")
		world.notice("同学开始拍视频！按 {horn} 鸣笛或用彩烟打断上传。",3)
	elif stars>0:
		lost = 0

func cancel_upload() -> void:
	if upload>0:
		world.sfx("tick")
		upload = 0
		cooldown = 9
		world.crowd.startled(last_point)
		world.notice("围观同学散开了，上传取消。")

func _backup(player: Vector3) -> void:
	if stars==0 or not hostile or world.mission.key=="m00":
		return
	var outside := 0
	var air := 0
	for foe in foes:
		if foe.alive() and not foe.tracked:
			if foe.kind=="heli":
				air += 1
			else:
				outside += 1
	var angle: float = world.yaw+randf_range(-.86,.86)+(.0 if sequence%2==0 else PI)
	var near := player+Vector3.FORWARD.rotated(Vector3.UP,angle)*randf_range(12,21)
	near.y = world.zone.height(near)+.06
	if air<stars-2 and aviation<=0:
		spawn("heli",near,126,false)
		delay = 2.4
	elif outside<mini(2+stars,5):
		var roster: Array = TEAMS[stars]
		if world.mission.key=="m07":
			roster = ["Tsurugi","Hasumi","Ichika"]
		var kind: String = roster[sequence%roster.size()]
		sequence += 1
		spawn(kind,near,115 if kind in Opponent.VEHICLES else 47+stars*5,false)
		delay = 2.8
	else:
		delay = 1.65

func _search(dt: float, player: Vector3) -> void:
	cooldown = maxf(0,cooldown-dt)
	aviation = maxf(0,aviation-dt)
	if upload>0:
		upload = maxf(0,upload-dt)
		if upload<=0:
			set_level(1)
			world.highlight("broadcast")
			world.notice("上热门了！  ·  瓦尔基里正在赶来")
	if stars<=0:
		return
	delay -= dt
	# Four and five stars cannot time out. Keep dispatching after a long
	# crossing even once the patrol from the previous district despawns.
	if delay<=0 and (lost<3 or minimum>0 or stars>=4):
		_backup(player)
	exposure -= dt
	if exposure<=0:
		exposure = .20
		visible = false
		for foe in foes:
			if foe.alive() and foe.dazed<=0 and foe.position.distance_to(player)<25 and world.zone.wall(foe.center(),player+Vector3.UP).is_empty():
				visible = true
				break
		visible = visible and not world.fight.obscured(player)
	if visible:
		lost = 0
	else:
		lost += dt
		if minimum==0 and stars<=3:
			if world.crew.dress and stars<=2 or world.rides.mounted() and world.rides.current.kind=="van" and lost>3 or lost>=20*stars:
				relieve(3)
				world.notice("脱离追逐！")

func update(dt: float) -> void:
	var player: Vector3 = world.crew.body.position
	_search(dt,player)
	_tick_shots(dt,player)
	for foe in foes.duplicate():
		foe.tick(dt)
		if not foe.alive() and foe.flee<=0 or not foe.tracked and foe.position.distance_to(player)>67:
			foes.erase(foe)
			foe.queue_free()
