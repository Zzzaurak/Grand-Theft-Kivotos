extends CharacterBody3D
const Models = preload("res://src/world/Models.gd")
const Rider = preload("res://src/world/Rider.gd")
const VehicleModel = preload("res://src/world/VehicleModel.gd")
const Sound = preload("res://src/Sound.gd")
const INFO := {
	"light":["十字军酱",17.0,265.0,2.4],
	"heavy":["虎丸",12.5,460.0,1.9],
	"van":["移动储物柜",14.0,375.0,2.08],
	"patrol":["瓦尔基里巡逻车",16.5,270.0,2.25],
	"convoy":["预算装甲车",13.2,395.0,1.97],
	"bike":["白子的单车",10.9,100.0,3.21],
	"car":["海滨敞篷车",22.6,165.0,2.53],
	"taxi":["星星无人出租车",18.1,212.0,2.61]
}
# Match the bodywork, excluding mirrors, antennas and the traversing barrel.
const HULLS := {
	"light":Vector3(2.15,1.58,3.85),
	"heavy":Vector3(2.38,1.96,3.96),
	"van":Vector3(1.81,2.25,4.09),
	"patrol":Vector3(1.88,2.19,4.09),
	"convoy":Vector3(1.88,2.25,4.21),
	"bike":Vector3(.43,.88,1.52),
	"car":Vector3(1.95,1.15,3.72),
	"taxi":Vector3(1.84,1.43,3.54)
}
static var chassis_shapes := {}
var kind := "light"
var model: VehicleModel
var rider: Rider
var hp := 0.0
var speed := 0.0
var heading := 0.0
var boost := 1.0
var delay := 0.0
var safe := 0.0
var driven := false
var drift := false
var drifting := 0.0
var age := 0.0
var automatic := false
var motor: Sound.Loop3D
var tracks: Sound.Loop3D
var rpm := 0.0
# Relative inertia. Speed limits, wheels and seat anchors still come from
# the selected vehicle. Mass affects response, recovery and corner lean.
const MASS := {"bike":.82,"car":.94,"taxi":1.02,"patrol":1.12,"van":1.26,"convoy":1.34,"light":1.42,"heavy":1.77}
var shadow: MeshInstance3D
var mass := 1.0
var impact := 0.0
var boosting := false
var surface
var bump_lock := 0.0

static func vehicle(asset: String) -> VehicleModel:
	return VehicleModel.new(asset)

# Preserve the body envelope at door and bumper height. The wheels sit
# inside it. A flat box with sharp low corners catches the seam between
# a street and its landing when the driver enters at a slight angle.
static func _chassis(style: String) -> ConvexPolygonShape3D:
	if chassis_shapes.has(style): return chassis_shapes[style]
	var half: Vector3 = HULLS[style]*.5
	var points := PackedVector3Array()
	for x in [-1.,1.]:
		for z in [-1.,1.]:
			points.append(Vector3(x*half.x,half.y,z*half.z))
			points.append(Vector3(x*half.x,-half.y+.21,z*half.z))
			points.append(Vector3(x*half.x*.84,-half.y,z*half.z*.75))
	var shape := ConvexPolygonShape3D.new()
	shape.points=points
	chassis_shapes[style]=shape
	return shape

func build(style: String, point: Vector3, yaw: float, road) -> void:
	surface = road
	kind = style
	mass = MASS[kind]
	position = point
	heading = yaw
	rotation.y = yaw+PI
	hp = INFO[kind][2]
	model = vehicle(style)
	add_child(model)
	collision_layer = 4
	collision_mask = 5
	floor_snap_length = .48
	floor_constant_speed = true
	var col := CollisionShape3D.new()
	col.position.y = HULLS[style].y*.5
	if road.bay:
		col.shape = _chassis(style)
	else:
		var shape := BoxShape3D.new()
		shape.size = HULLS[style]
		col.shape = shape
	add_child(col)
	shadow = Models.blob(self,.87 if style=="bike" else 2.45)
	align_road()

func align_road() -> void:
	var slope: Vector2 = surface.bay.incline(position,basis) if surface.bay else Vector2.ZERO
	var lift: float = surface.height(position)+.005-position.y if not slope.is_zero_approx() else 0.0
	model.settle(slope,lift)
	shadow.position.y = lift+.058
	shadow.rotation = Vector3(slope.x,0,slope.y)

func recoil(heavy: bool) -> void:
	model.recoil(heavy)
	var impulse := model.crown.global_basis.z*(.86 if heavy else .44)
	speed -= basis.z.dot(impulse)
	velocity -= impulse

func _collision(before: float) -> void:
	if bump_lock>0 or absf(before)<4.5:
		return
	var closing := 0.0
	for i in get_slide_collision_count():
		var normal := get_slide_collision(i).get_normal()
		if absf(normal.y)<.54:
			closing = maxf(closing,-basis.z.dot(normal)*before)
	if closing<4.3:
		return
	impact = clampf(closing/18,.19,1.0)
	bump_lock = .34
	model.angular_rate.x += signf(before)*impact*2.72/sqrt(mass)
	speed *= .33
	velocity *= .48

func seat(asset: String) -> void:
	if kind not in ["bike","car","van"]:
		return
	if not rider:
		rider = Rider.new()
		model.add_child(rider)
		rider.setup(kind=="bike")
	rider.show()
	rider.dress(asset)

static func fitted(garage: Array, vehicle_kind: String) -> String:
	for item in garage:
		if item.vehicle==vehicle_kind and item.fitted:
			return item.livery
	return "stock"

func repaint(livery: String) -> void:
	model.apply_finish(livery)

func start_engine(audio) -> void:
	if not audio or not audio.active or kind=="bike":
		return
	if not motor:
		motor = audio.loop_at(self,"engine",32.0)
		if kind in ["light","heavy"]:
			tracks = audio.loop_at(self,"treads",27.0)
	rev(0.0,0.0)

func stop_engine() -> void:
	rpm = 0
	for voice in [motor,tracks]:
		if voice:
			voice.stop()

func rev(dt: float, pace: float) -> void:
	if not motor:
		return
	var target := clampf(absf(pace)/float(INFO[kind][1]),0.0,1.55)
	rpm = lerpf(rpm,target,1-exp(-dt*8.5))
	var volume := .39 if automatic else 1.0
	motor.rev((.74 if tracks else .97)+rpm*.75,volume*(.28+rpm*.17))
	if tracks:
		tracks.rev(.56+rpm*1.48,volume*minf(.72,rpm*1.28))

func drive(dt: float, axes: Vector2, boost_input: bool, slide: bool, yaw: float) -> void:
	age += dt
	delay = maxf(0,delay-dt)
	safe = maxf(0,safe-dt)
	var before := speed
	impact = maxf(0.0,impact-dt*3.89)
	bump_lock = maxf(0.0,bump_lock-dt)
	var turbo := boost_input and boost>.06 and axes.y<-.01
	boosting = turbo
	boost = clampf(boost+(-.46 if turbo else .18)*dt,0,1)
	var limit: float = INFO[kind][1]*(1.55 if turbo else 1.0)
	var goal := -axes.y*limit*(.58 if axes.y>0 else 1.0)
	var acceleration := (16.0 if goal*speed>=0 else 30.0)/sqrt(mass)
	var throttle := absf(axes.y)>.05
	if throttle:
		goal *= clampf(1.0+signf(goal)*model.grade.x*.53,.87,1.13)
	speed = move_toward(speed,goal,dt*(acceleration if throttle else 10.1/sqrt(mass)))
	drift = slide and absf(speed)>4.4 and absf(axes.x)>.15
	if drift:
		drifting += dt
	var turn: float = -axes.x*INFO[kind][3]*(1.37 if drift else 1.0)*(-1 if speed<-.8 else 1)
	heading += turn*dt
	rotation.y = heading+PI
	var target := Vector3.FORWARD.rotated(Vector3.UP,heading)*speed
	var ground_speed := Vector3(velocity.x,0,velocity.z).lerp(target,1-exp(-dt*(2.25 if drift else 12.0)))
	var grounded := is_on_floor() and velocity.y<6.0
	velocity = ground_speed+Vector3.UP*(-2.0 if grounded else velocity.y-dt*21)
	move_and_slide()
	if is_on_wall():
		_collision(before)
		speed = move_toward(speed,0,dt*48)
	var grade: Vector2 = surface.bay.incline(position,basis) if surface.bay else Vector2.ZERO
	# Horizontal hulls touch the ramp at the high end. Recenter the visual
	# chassis on the surveyed deck without cancelling authored jumps.
	var lift: float = surface.height(position)+.005-position.y if surface.bay and is_on_floor() else 0.0
	var lateral := turn/float(INFO[kind][3])*clampf(speed/9,-1,1)*(1.56 if drift else 1.0)
	model.damp(dt,grade,lift,(speed-before)/dt,lateral,mass)
	shadow.position.y = lift+.058
	shadow.rotation = Vector3(grade.x,0,grade.y)
	var travel := get_position_delta().dot(basis.z)
	rev(dt,travel/dt)
	model.roll(travel,turn*dt)
	if rider:
		rider.animate(dt,travel/dt)
	if model.crown:
		model.crown.rotation.y = lerp_angle(model.crown.rotation.y,yaw-heading,1-exp(-dt*13))

func still() -> void:
	speed = 0
	velocity = Vector3.ZERO
	drift = false
	boosting = false
	impact = 0
	align_road()
	model.flash_lights(age,false)
