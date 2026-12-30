extends RefCounted
const Models = preload("res://src/world/Models.gd")
const Member = preload("res://src/world/Member.gd")

var world
# A single capsule owns position, facing, momentum and floor contact for the entire run.
var body := CharacterBody3D.new()
var shadow: MeshInstance3D
var lift := 0.0
var members: Array[Member] = []
var selected := 0
var previous := -1
var active: Member
var dress := false
var wheel := -1

func setup(parent: Node3D, roster: Array, spawn: Vector3, leader := 0) -> void:
	world = parent
	body.name = "Player"
	body.collision_layer = 2
	body.collision_mask = 5
	body.floor_snap_length = .34
	body.max_slides = 5
	body.rotation.y = PI
	world.add_child(body)
	var col := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = .34
	shape.height = 1.46
	col.shape = shape
	col.position.y = .73
	body.add_child(col)
	shadow = Models.blob(body,.49)
	var configs: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/crew.json"))
	for i in Models.CREW.size():
		var actor := Member.new()
		body.add_child(actor)
		actor.build(i,configs[i],world.dev.test,roster.has(Models.CREW[i].to_lower()))
		members.append(actor)
	selected = leader if available(leader) else next_living(-1)
	active = members[selected]
	active.set_active(true)
	reset_position(spawn)

func reset_position(point: Vector3) -> void:
	body.velocity = Vector3.ZERO
	body.position = point
	lift = 0
	shadow.position.y = .058

func available(index: int) -> bool:
	return index>=0 and index<members.size() and members[index].present and members[index].stunned<=0

func next_living(start: int, direction := 1) -> int:
	for offset in range(1,members.size()+1):
		var idx := posmod(start+direction*offset,members.size())
		if available(idx):
			return idx
	return -1

func select(index: int) -> bool:
	if not available(index):
		return false
	if index==selected:
		return true
	previous = selected
	var crouching := active.crouch
	active.set_active(false)
	selected = index
	active = members[index]
	active.crouch = crouching
	active.set_active(true)
	# End any throw in preparation. Already released projectiles continue independently.
	world.fight.cancel()
	if world.rides.mounted():
		world.rides.pose_driver(active)
	world.sfx("switch")
	world.notice("切换至  "+Models.NAMES[index],1.05)
	return true

func set_outfit(value: bool) -> void:
	dress = value
	for actor in members:
		actor.change_outfit(value)
	if world.rides.mounted():
		world.rides.pose_driver(active)

func update(dt: float, motion: Vector3, speed: float, leap: bool) -> void:
	for actor in members:
		actor.tick(dt,actor==active and world.fight.is_boosted(body.position),world.dev)
	if world.rides.mounted():
		body.position = world.rides.current.position + Vector3.UP*.1
		return
	var before := body.position.y
	active.control(body,motion,speed,dt,world.yaw,world.aiming,leap)
	# Measure the local rise, including on raised platforms and across swaps.
	lift = 0.0 if body.is_on_floor() else maxf(0,lift+body.position.y-before)
	shadow.position.y = .058-lift
	if world.zone.bay:
		var grade: Vector2 = world.zone.bay.incline(body.position,body.basis)
		shadow.rotation = Vector3(grade.x,0,grade.y)
		shadow.position.y = world.zone.height(body.position)-body.position.y+.069

func hit(points: float) -> void:
	if world.assist_enabled("invulnerable") or active.safe>0 or active.stunned>0:
		return
	world.flash = .35
	world.sfx("damage")
	if active.take_hit(points):
		world.effects.burst(body.position+Vector3.UP*1.2,Color("ffe152"),12)
		var successor := next_living(selected)
		if successor<0:
			world.failed("光环过载！全员晕乎乎地被抬回了活动室。")
		else:
			select(successor)
