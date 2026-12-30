extends RefCounted

# One clockwise circuit per city block, with straight lanes joined by quarter circles.
const TURN := 4.52
const ROUTES := {
	"sunny":["car","patrol","taxi","van"],
	"abydos":["car","heavy","taxi","convoy"],
	"gehenna":["heavy","van","convoy","light"],
	"millennium":["convoy","light","taxi","heavy"],
	"trinity":["van","patrol","taxi","car"]
}
var fleet := []
var vacancies := []
var crossing := {}
var approach_delay := 0.0
var world
var half_width := 16.0
var straight := 23.0
var quarter := 30.0

func setup(parent: Node3D) -> void:
	world = parent
	if not ROUTES.has(world.zone.id):
		return
	var block: float = 18.0*world.zone.scale_factor
	half_width = block-2.03
	straight = (half_width-TURN)*2
	quarter = straight+TURN*PI*.5
	var steps := [3.25,.84,1.0,2.38]
	for i in steps.size():
		var midpoint: Vector3 = world.zone.offset+Vector3(block*(1 if i%2 else -1),.012,block*(1 if i>=2 else -1))
		var kind: String = ROUTES[world.zone.id][i]
		var pace := 4.55 if kind in ["heavy","convoy","light"] else 5.95
		_dispatch({"kind":kind,"mid":midpoint,"phase":steps[i]*quarter,"limit":pace+.4*i})

func _dispatch(bus: Dictionary) -> void:
	var ride = world.rides.park(bus.kind,sample(bus),angle(bus)-PI)
	ride.automatic = true
	ride.start_engine(world.audio)
	bus.node = ride
	bus.speed = 3.35
	bus.wait = 0.0
	fleet.append(bus)

func _replace(dt: float, player: Vector3) -> void:
	for bus in vacancies.duplicate():
		bus.wait -= dt
		if bus.wait>0:
			continue
		bus.wait = 1.5
		for i in 8:
			bus.phase = fposmod(bus.phase+quarter*.5,quarter*4)
			var point := sample(bus)
			if point.distance_squared_to(player)<24*24 or world.camera.is_position_in_frustum(point+Vector3.UP):
				continue
			if world.rides.parked.any(func(ride):return ride.position.distance_to(point)<5.5):
				continue
			if world.rides.parked.size()>=13 and not world.rides.recycle_distant():
				break
			vacancies.erase(bus)
			_dispatch(bus)
			break

func sample(bus: Dictionary, offset := 0.0) -> Vector3:
	var d := fposmod(bus.phase+offset,4*quarter)
	var s := fmod(d,quarter)
	var pos := Vector3(s-straight*.5,0,-half_width)
	if s>straight:
		var theta := (s-straight)/TURN
		pos = Vector3(straight*.5+TURN*sin(theta),0,-straight*.5-TURN*cos(theta))
	return bus.mid+pos.rotated(Vector3.UP,-floorf(d/quarter)*PI*.5)

func angle(bus: Dictionary) -> float:
	var dir := sample(bus,.08)-sample(bus,-.08)
	return atan2(dir.x,dir.z)

func approaching(ride) -> bool:
	return not crossing.is_empty() and is_instance_valid(crossing.node) and crossing.node==ride and ride.automatic

func _commuter(gate: Dictionary) -> void:
	var route: PackedVector3Array = gate.road.points.duplicate()
	# Enter from the far end of the player's approach. Sample the same
	# curve as the road mesh and keep three metres clear of the centre.
	if gate.here==gate.road.a:
		route.reverse()
	var lane := PackedVector3Array()
	for i in route.size():
		var heading := route[mini(i+1,route.size()-1)]-route[maxi(0,i-1)]
		lane.append(route[i]+heading.cross(Vector3.UP).normalized()*3.1)
	var tail := lane[-2].direction_to(lane[-1])
	lane.append(lane[-1]+tail*7.8)
	var dir := lane[0].direction_to(lane[1])
	var angle := atan2(-dir.x,-dir.z)
	var style := "convoy" if "eridu" in [gate.here,gate.there] else ("car" if gate.there=="abydos" else "taxi")
	if world.rides.parked.any(func(vehicle):return vehicle.position.distance_to(lane[0])<6):
		return
	var ride = world.rides.park(style,lane[0],angle)
	ride.automatic = true
	ride.start_engine(world.audio)
	crossing = {"node":ride,"route":lane,"index":1,"speed":8.4,"wait":0.0}

func _viaduct(dt: float) -> void:
	var player: Vector3 = world.crew.body.position
	approach_delay -= dt
	if not crossing:
		if approach_delay>0:
			return
		approach_delay = .32
		for gate in world.zone.bay.gates:
			if gate.here==world.zone.id and gate.road.open and player.distance_squared_to(gate.node.position)<21*21:
				_commuter(gate)
				return
		return
	var ride = crossing.node
	if not is_instance_valid(ride) or ride.is_queued_for_deletion() or not ride.automatic:
		crossing = {}
		approach_delay = 9.0
		return
	var at: Vector3 = ride.position
	var delta := player-at
	if world.rides.honk>.76 and delta.length_squared()<17*17:
		crossing.wait = 4.0
	crossing.wait = maxf(0.0,crossing.wait-dt)
	var stop: bool = crossing.wait>0 or delta.length_squared()<4.25*4.25 or (
		delta.length_squared()<10*10 and delta.dot(ride.basis.z)>0 and absf(delta.dot(ride.basis.x))<2.47)
	for vehicle in world.rides.parked:
		if vehicle==ride or vehicle.driven:
			continue
		var other: Vector3 = vehicle.position-at
		if other.length_squared()<30 and other.dot(ride.basis.z)>0 and absf(other.dot(ride.basis.x))<2.43:
			stop = true
	crossing.speed = move_toward(crossing.speed,0.0 if stop else 10.2,(17.5 if stop else 4.3)*dt)
	ride.rev(dt,crossing.speed)
	ride.model.headlights(world.sky.night,false)
	var end: Vector3 = crossing.route[crossing.index]
	var next := at.move_toward(end,crossing.speed*dt)
	ride.heading = lerp_angle(ride.heading,atan2(at.x-end.x,at.z-end.z),minf(dt*12,1))
	ride.rotation.y = ride.heading+PI
	ride.position = world.zone.grounded(next,.012)
	ride.align_road()
	ride.model.roll(at.distance_to(next))
	if next.distance_squared_to(end)<.09:
		crossing.index += 1
		if crossing.index>=crossing.route.size():
			ride.stop_engine()
			ride.automatic = false
			if ride.position.distance_to(player)>35 and not world.camera.is_position_in_frustum(ride.position+Vector3.UP):
				world.rides._remove(ride)
			crossing = {}
			approach_delay = 10.0

func update(dt: float) -> void:
	if world and world.zone.bay:
		_viaduct(dt)
	if not fleet and not vacancies:
		return
	var player: Vector3 = world.crew.body.position
	_replace(dt,player)
	for bus in fleet.duplicate():
		if not is_instance_valid(bus.node) or not bus.node.automatic or bus.node.is_queued_for_deletion():
			fleet.erase(bus)
			bus.erase("node")
			bus.wait = 12.0
			vacancies.append(bus)
			continue
		var delta: Vector3 = player-bus.node.position
		var distance := delta.length()
		var front: Vector3 = bus.node.basis.z
		if world.rides.honk>.81 and distance<15.0:
			bus.wait = 4.0
		bus.wait = maxf(0,bus.wait-dt)
		var should_wait: bool = bus.wait>0 or distance<4.2
		if distance<7.7 and delta.dot(front)>0 and absf(delta.dot(bus.node.basis.x))<2.8:
			should_wait = true
		var limit: float = bus.limit
		bus.node.age += dt
		bus.node.model.headlights(world.sky.night,false)
		if bus.kind=="patrol":
			bus.node.model.flash_lights(bus.node.age,bus.wait>0)
		if fmod(bus.phase+1.6,quarter)>straight:
			limit *= .72
		bus.speed = move_toward(bus.speed,0.0 if should_wait else limit,dt*(12.0 if should_wait else 3.8))
		bus.node.rev(dt,bus.speed)
		if bus.speed<.01:
			continue
		var advance: float = dt*bus.speed
		var motion: Vector3 = sample(bus,advance)-bus.node.position
		if bus.node.test_move(bus.node.transform,motion):
			bus.speed = 0.0
			bus.wait = .51
			continue
		bus.phase = fposmod(bus.phase+advance,quarter*4)
		bus.node.position += motion
		var previous: float = bus.node.rotation.y
		bus.node.rotation.y = angle(bus)
		bus.node.heading = bus.node.rotation.y-PI
		bus.node.model.roll(advance,angle_difference(previous,bus.node.rotation.y))
