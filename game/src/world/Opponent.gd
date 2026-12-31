extends Node3D
const Models = preload("res://src/world/Models.gd")
const Ride = preload("res://src/world/Ride.gd")
const VEHICLES := ["heli","mech","patrol","convoy","heavy","light"]
const PURSUIT_MODELS := {"light":"sweeper","heavy":"enforcer"}
const RUN := ["Move_Ing","Move01_Ing","ST_Move_Ing","Cafe_Walk","Patrol/Stride"]
const AIM := ["Normal_Attack_Start","Normal01_Attack_Start","Stand_Attack_Start","Patrol/Raise"]
const FIRE := ["Normal_Attack_Ing","Normal01_Attack_Ing","ST_Attack_Ing","Stand_Attack_Ing","Patrol/Fire"]
const READY := ["Normal_Idle","Normal01_Idle","Normal_Idle_01","Formation_Idle","Cafe_Idle"]
const WINDUP := .23
const RECOVER := .39
static var reference := {}
const LABELS := {"heli":"瓦尔基里航空队","mech":"阿旺吉尔君","patrol":"巡逻车","convoy":"预算装甲车",
	"heavy":"肃清君一号","light":"暴走扫地车","Malkuth (Raid)":"失控核心 · 玛尔库特","Shiroko Terror (Boss)":"平行时空 · 白子＊恐怖"}
var world
var kind := ""
var title := ""
var model: Node3D
var vehicle: Ride.VehicleModel
var ap: AnimationPlayer
var rotor: Node3D
var rotor_sound: Ride.Sound.Loop3D
var tail: Node3D
var lamp: Node3D
var light_pool: MeshInstance3D
var searchlight: Node3D
var air_slot := -1
var air_velocity := Vector3.ZERO
var exhaust_time := 0.0
var hp := 100.0
var maximum := 100.0
var radius := .81
var height := 1.0
var speed := 3.45
var hit_time := 0.0
var age := 0.0
var shoot := 1.5
var recovery := 0.0
var sidestep := 0.0
var flank := 1.0
var animation_mode := ""
var seed_angle := 0.0
var dazed := 0.0
var burn := 0.0
var burn_tick := 0.0
var bump := 0.0
var flee := 0.0
var tracked := false
var elite := false
var frozen := false
var spawn := Vector3.ZERO
var waypoint := Vector3.ZERO
var navigate := 0.0
var slam := 4.25
var puppet := false

func build(parent, asset: String, point: Vector3, health: int, required: bool, boss: bool) -> void:
	world = parent
	kind = asset
	title = LABELS.get(kind,world.app.catalog.names.get(kind,kind))
	maximum = health
	hp = maximum
	tracked = required
	elite = boss
	seed_angle = randf()*TAU
	shoot = randf_range(1.3,2.4)
	position = point
	spawn = point
	if kind=="mech":
		model = Models.prop("my_event076_avantgardekun",5.45 if elite else 4.3)
		height = 2.15
		radius = 1.98
		speed = 3.4
	elif kind in VEHICLES:
		vehicle = Ride.vehicle(PURSUIT_MODELS.get(kind,kind))
		model = vehicle
		radius = 1.68
		speed = 7.6
		if kind=="heli":
			position.y = world.zone.height(position)+7.1
			if not (tracked and world.mission.key=="m00"):
				air_slot = _free_air_slot()
				position = _station(world.crew.body.position)
			height = 1.32
			radius = 1.86
			rotor = model.find_child("Fan",true,false)
			tail = model.find_child("TailFan",true,false)
			searchlight = model.find_child("Searchlight",true,false)
			lamp = _light_cone()
			if world.audio:
				rotor_sound = world.audio.loop_at(self,"rotor",48.0)
	else:
		var scale_factor := 1.57 if not elite else 1.93
		if asset=="Malkuth (Raid)":
			scale_factor = 6.7
			height = 5.2
			radius = 3.96
		elif elite:
			height = 1.27
			radius = .94
		model = Models.character(asset,scale_factor)
		ap = Models.idle(model,READY)
		if ap:
			_fill_clips()
			ap.seek(randf(),true)
	add_child(model)
	if kind!="heli":
		Models.blob(self,radius*.84)
	var to: Vector3 = world.crew.body.position-position
	rotation.y = atan2(to.x,to.z)
	if lamp:
		_track_light()

func _light_cone() -> Node3D:
	var cone := CylinderMesh.new()
	cone.top_radius = .14
	cone.bottom_radius = 2.12
	cone.height = 1.0
	cone.cap_bottom = false
	cone.cap_top = false
	var light_beam := Models.shape(self,cone,Vector3.ZERO,Color(1,.96,.78,.068))
	var disc := PlaneMesh.new()
	disc.size = Vector2.ONE*5.24
	light_pool = Models.shape(self,disc,Vector3.ZERO,Color.WHITE)
	var pool := ShaderMaterial.new()
	pool.shader = preload("res://src/world/LightPool.gdshader")
	light_pool.material_override = pool
	return light_beam

func _track_light() -> void:
	# Shear a unit cone so both rims stay horizontal. A simple rotation
	# would sink half the footprint into the road at shallow angles.
	var nose := searchlight.global_position
	var player: Vector3 = world.crew.body.position
	var foot := Vector3(player.x,world.zone.height(player),player.z)
	if player.y>1.5:
		foot = world.zone.wall(player+Vector3.UP*.3,foot+Vector3.DOWN).get("position",foot)
	var axis := nose-foot
	lamp.global_transform = Transform3D(Basis(Vector3.RIGHT,axis,Vector3.BACK),(nose+foot)*.5)
	light_pool.global_position = foot+Vector3.UP*.069
	light_pool.visible = world.zone.wall(nose,foot+Vector3.UP*.12).is_empty()
	lamp.visible = light_pool.visible

func alive() -> bool:
	return hp>0

func center() -> Vector3:
	return position+Vector3.UP*height

func _fill_clips() -> void:
	# Some support students ship with only their cafe rig. Borrow the
	# matching skeleton rotations without any of the donor's prop tracks.
	if kind=="Malkuth (Raid)":
		return
	var library := AnimationLibrary.new()
	for entry in [[RUN,"Stride","Move_Ing"],[AIM,"Raise","Normal_Attack_Start"],[FIRE,"Fire","Normal_Attack_Ing"]]:
		if entry[0].any(ap.has_animation):
			continue
		var rig := model.find_child("Skeleton3D",true,false) as Skeleton3D
		if not rig or rig.find_bone("Bip001 Spine1")<0:
			continue
		if not reference.has(entry[2]):
			var donor := Models.character("Kirino")
			reference[entry[2]] = Models.animation(donor).get_animation(entry[2])
			donor.free()
		var clip := Models.retarget(rig,ap,reference[entry[2]],entry[1]=="Stride")
		if clip.get_track_count()>0:
			library.add_animation(entry[1],clip)
	if library.get_animation_list().size():
		ap.add_animation_library("Patrol",library)

func _animate(mode: String, clips: Array, loop := true, span := 0.0) -> void:
	if ap and animation_mode!=mode:
		animation_mode = mode
		var clip := Models.play(ap,clips+READY,loop,1.0,.073)
		ap.speed_scale = 1.0
		if clip and span>0:
			ap.speed_scale = clampf(ap.get_animation(clip).length/span,.62,3.8)
		elif mode=="walk" and clip=="Cafe_Walk":
			ap.speed_scale = clampf(ap.get_animation(clip).length/.87,1.0,2.6)

func retreat() -> void:
	hp = 0
	flee = 3.8 if kind in VEHICLES else 7.2
	if lamp:
		lamp.hide()
		light_pool.hide()
	_animate("ko",["Vital_Death","Vital_Death_01","Vital_Dying_ing","Vital_Panic"],false)
	world.effects.wave(position+Vector3.UP*.1,radius+1.4,Color("65ffe2"))
	world.effects.burst(center(),Color("ffce56"),15 if not elite else 28)
	world.effects.popup(center()+Vector3.UP,"撤离！" if kind in VEHICLES else "晕乎乎",Color("ffcf55"))

func _move_to(target: Vector3, dt: float, pace: float) -> void:
	navigate -= dt
	if navigate<=0 or waypoint.distance_to(position)<.8:
		navigate = .4
		waypoint = world.zone.waypoint(position,target,1.08 if kind in VEHICLES else .49)
	var v := waypoint-position
	v.y = 0
	if v.length_squared()<.001:
		return
	var future := position+v.normalized()*dt*pace
	var clearance := .95 if kind in VEHICLES else .37
	if world.zone.is_clear(future,clearance):
		position = future
	elif world.zone.is_clear(Vector3(future.x,position.y,position.z),clearance):
		position.x = future.x
	elif world.zone.is_clear(Vector3(position.x,position.y,future.z),clearance):
		position.z = future.z
	else:
		navigate = 0

func _free_air_slot() -> int:
	# Three patrol craft and two mission targets can share the same airspace.
	# Only the newcomer changes slots when an earlier aircraft leaves.
	var occupied := {}
	for other in world.patrol.foes:
		if other.alive() and other.air_slot>=0:
			occupied[other.air_slot] = true
	var slot := 0
	while occupied.has(slot):
		slot += 1
	return slot

func _station(player: Vector3) -> Vector3:
	if air_slot<0:
		return player+Vector3(1.6*sin(age),5.5+sin(age*1.63)*.8,-13.6)
	# Stagger the 7 m rotors. Sway as a group in open air, but keep
	# fixed lanes inside the cables and below the arches on the bridge.
	var middle := air_slot%3==2
	var lane := 0.0 if middle else (-6.0 if air_slot%3==0 else 6.0)
	var depth := 12.5+19*floorf(air_slot/3.)+(9.5 if middle else 0.0)
	var phase := age*.73+seed_angle
	# Banking shifts the rotor hub outward from the fuselage. Leave that
	# margin inside the cables even at the outermost point of the sway.
	var sway := .24 if world.zone.id=="bridge" else .61
	var offset := Vector3(lane+sway*sin(phase),1.0 if middle else 0.0,-depth+.6*cos(phase))
	if world.zone.id=="bridge":
		return Vector3(0,5.05+.49*sin(phase*1.8),player.z)+offset
	return player+Vector3(4*sin(world.elapsed*.28),7.45+1.3*sin(phase*1.8),2.6*cos(world.elapsed*.26))+offset

func _hover(dt: float, player: Vector3) -> void:
	var pace := 22.0 if world.zone.id=="bridge" else 14.8
	var goal := _station(player)
	# Keep the horizontal station constraints, including the bridge lanes.
	goal.y += sin(age*2.13+seed_angle)*.19
	var dest := position.move_toward(goal,dt*pace)
	if not world.zone.is_clear(dest,1.0) and world.zone.id in world.zone.ZONES:
		dest.y = move_toward(position.y,world.zone.height(player)+16,dt*9.5)
	var velocity := (dest-position)/maxf(dt,.0001)
	var longitudinal := velocity.dot(basis.z)
	var surge := (velocity-air_velocity).dot(basis.z)
	air_velocity = air_velocity.lerp(velocity,1-exp(-dt*4.8))
	var pitch := clampf(.009*longitudinal+.015*surge,-.22,.22)+.033*sin(age*1.77+seed_angle)
	var bank := clampf(.019*air_velocity.dot(basis.x),-.12,.12)+.083*sin(seed_angle+age*2)
	model.rotation.x = lerpf(model.rotation.x,pitch,1-exp(-dt*7.7))
	model.rotation.z = lerpf(model.rotation.z,bank,1-exp(-dt*5.9))
	position = dest

func tick(dt: float) -> void:
	age += dt
	bump = maxf(0,bump-dt)
	hit_time = maxf(0,hit_time-dt)
	if vehicle:
		vehicle.flash_lights(age,alive())
		vehicle.headlights(world.sky.night if alive() else 0.0,false)
	if rotor:
		rotor.rotation.y += dt*23.0
		tail.rotation.x += dt*25.0
		if rotor_sound:
			var throttle := 1.0 if alive() else clampf(flee/3.8,0,1)
			rotor_sound.rev(1.08+sin(age*2.4+seed_angle)*.042-.12*throttle+.005*air_velocity.length(),.54*throttle)
	if not alive():
		flee -= dt
		if kind=="heli":
			exhaust_time -= dt
			if exhaust_time<=0 and flee>.36:
				exhaust_time = .085 if world.high_detail else .15
				world.effects.exhaust(model.to_global(Vector3(0,1.59,-1.3)),age)
			position.y += dt*(7.1-flee)*1.95
			rotation.z = sin(age*5)*.25
		elif flee<5.9:
			_animate("stars",["Vital_Dying_ing","Vital_Dying_Ing","Vital_Death_01","Vital_Death"])
		if flee<.52:
			scale = Vector3.ONE*maxf(.001,flee/.52)
		return
	if burn>0:
		burn -= dt
		burn_tick -= dt
		if burn_tick<=0:
			burn_tick = .5
			world.patrol.hit(self,7.0,position)
	if not alive() or frozen or puppet:
		return
	if dazed>0:
		dazed -= dt
		_animate("panic",["Vital_Panic","Kneel_Idle","Formation_Idle","Normal_Idle"])
		return
	var player: Vector3 = world.crew.body.position
	var delta := player-position
	var range_to := delta.length()
	var visible_to_player: bool = range_to<37 and world.zone.wall(center(),player+Vector3.UP).is_empty()
	var can_fire: bool = visible_to_player and not world.fight.obscured(player)
	recovery = maxf(0.0,recovery-dt)
	shoot -= dt
	var aiming := can_fire and shoot<=WINDUP
	var stop_at := 6.4+sin(seed_angle)*2.1
	var moving := range_to>stop_at or not visible_to_player
	var previous := transform
	if kind=="heli":
		_hover(dt,player)
	elif kind=="Malkuth (Raid)":
		model.position.y = .3+sin(age*1.72)*.32
	elif ap and (aiming or recovery>0):
		# Plant both feet through the windup and recoil.
		navigate = 0
	elif ap and sidestep>0 and visible_to_player:
		sidestep -= dt
		var side := delta.cross(Vector3.UP).normalized()*flank
		var lateral := position+side*dt*2.54
		if world.zone.is_clear(lateral,.48) and world.zone.wall(lateral+Vector3.UP,player+Vector3.UP).is_empty():
			position = lateral
		else:
			sidestep = 0
		navigate = 0
	elif moving:
		var destination := player+Vector3(cos(seed_angle),0,sin(seed_angle))*2.3
		_move_to(destination,dt,speed)
	elif range_to<2.1:
		_move_to(position-delta,dt,2.6)
	if world.zone.bay and kind!="heli":
		position.y = world.zone.height(position)+.056
	if Vector2(delta.x,delta.z).length()>.01:
		rotation.y = lerp_angle(rotation.y,atan2(delta.x,delta.z),minf(dt*8,1))
	if vehicle and not rotor:
		if world.zone.bay:
			vehicle.damp(dt,world.zone.bay.incline(position,basis),-.05,0,0,1.3)
		vehicle.roll((position-previous.origin).dot(basis.z),previous.basis.z.signed_angle_to(basis.z,Vector3.UP))
	elif rotor:
		_track_light()
	if elite and kind!="heli":
		slam -= dt
		if slam<=0:
			slam = 4.6 if kind!="Malkuth (Raid)" else 2.95
			world.patrol.warning(player,3.8 if kind!="Malkuth (Raid)" else 4.9,17,1.58)
	if shoot<=0 and can_fire:
		shoot = randf_range(1.35,2.72)
		if elite:
			shoot *= .76
		world.patrol.volley(self,player)
		recovery = RECOVER
		sidestep = .42+.16*sin(seed_angle) if range_to<14.0 else 0.0
		flank = -1.0 if sin(age*.91+seed_angle)<0 else 1.0
		_animate("action",FIRE,false,RECOVER)
	elif recovery>0:
		return
	elif aiming:
		_animate("aim",AIM,false,WINDUP)
	elif kind!="Malkuth (Raid)" and position.distance_squared_to(previous.origin)>.000001:
		_animate("walk",RUN)
	else:
		_animate("idle",READY)
