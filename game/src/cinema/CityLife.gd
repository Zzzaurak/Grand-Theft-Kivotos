extends Node3D
## Ambient life in the stand-alone view. Road vehicles never touch a save.
## Positions are absolute functions of elapsed time, so stepping the film,
## looking about on pause and exporting it at fixed fps give the same motion.
const Models = preload("res://src/world/Models.gd")
const Traffic = preload("res://src/world/Traffic.gd")
const Vehicle = preload("res://src/world/VehicleModel.gd")
const Crowd = preload("res://src/world/Crowd.gd")
# Cross-town routes share a headway. Each local car takes an integral
# number of headways around its block. Offsets in headways were chosen by
# intersecting swept footprints in the two lanes at each junction. Their
# separation is invariant across repeated laps and backwards scrubs.
const HEADWAY := 8.51
const START := .04
const BLOCKS := {
	"sunny":[[4,1.2793],[3,.4980],[4,.2520],[4,2.5713]],
	"abydos":[[3,1.6982],[3,.2441],[3,.5635],[4,2.7803]],
	"gehenna":[[3,1.7002],[3,.1289],[3,.0947],[3,2.6045]],
	"millennium":[[3,1.2969],[3,.7617],[3,.0430],[3,2.6982]],
	"trinity":[[3,1.1982],[3,.1182],[3,.2559],[3,2.5830]]
}
const RING := ["millennium","eridu","trinity","abydos","gehenna","millennium"]
# The light Crusader is the usual runabout. Keep deliveries and taxis
# in circulation, with Toramaru more frequent on the industrial side.
const AVENUE := ["light","taxi","heavy","light","van","light","heavy","patrol","light","car"]
const LOCAL := {
	"sunny":["car","light","taxi","light"],
	"abydos":["light","heavy","taxi","light"],
	"gehenna":["heavy","van","heavy","light"],
	"millennium":["convoy","light","light","heavy"],
	"trinity":["light","patrol","taxi","light"]
}
const PAINTS := ["sakura","lagoon","stock","midnight","stock","festival","voltage"]
var vehicles := []
var pedestrians := []
var railings := []
var _lamps := false
var neighbours := preload("res://src/cinema/Neighbours.gd").new()

func _atmosphere(asset: Node3D, distance: float) -> void:
	for piece in asset.find_children("*","MeshInstance3D",true,false):
		piece.layers = 2
		piece.visibility_range_end = distance
		piece.visibility_range_end_margin = distance*.16
		piece.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF

func _car(style: String, street, stop, speed: float, phase: float) -> void:
	var car := Vehicle.new(style)
	add_child(car)
	var n := vehicles.size()
	if style=="car" or style=="van":
		car.apply_finish(PAINTS[n%PAINTS.size()])
	if DisplayServer.get_name()!="headless":
		car.headlights(1.,false)
		car.headlights(0.,false)
	_atmosphere(car,263.)
	vehicles.append({"model":car,"street":street,"stop":stop,"speed":speed,"shift":phase})

func _link(bay, a: String, b: String) -> PackedVector3Array:
	for street in bay.roads:
		if a==street.a and b==street.b: return street.points
		if b==street.a and a==street.b:
			var reverse: PackedVector3Array = street.points.duplicate()
			reverse.reverse()
			return reverse
	return PackedVector3Array()

func _boulevard(bay, route: Array, count: int, phase: float) -> void:
	var path := PackedVector3Array()
	for i in route.size()-1:
		var samples := _link(bay,route[i],route[i+1])
		var a: Vector3 = bay.centers[route[i]]
		var b: Vector3 = bay.centers[route[i+1]]
		if not i: path.append(a)
		path.append_array(samples)
		path.append(b)
	# Round turns around the island's central crossing. Real ramp heights are
	# already baked in; offsetting in XZ leaves the vehicle on the correct deck.
	var curve := Curve3D.new()
	curve.bake_interval = .58
	for i in path.size()-1:
		var p := path[i]
		var left := p.direction_to(path[i-1 if i else path.size()-2])
		var right := p.direction_to(path[i+1])
		if left.dot(right)>-.75:
			for k in 11:
				var t := k*.1
				var at := p+8.*(left*(1.-t)*(1.-t)+right*t*t)
				curve.add_point(at)
		else:
			curve.add_point(p)
	curve.add_point(curve.get_point_position(0))
	var gap := curve.get_baked_length()/count
	for i in count:
		var vehicle: String = AVENUE[vehicles.size()%AVENUE.size()]
		_car(vehicle,null,curve,gap/HEADWAY,(i+phase+START)*gap)

func build(zone) -> void:
	var bay = zone.bay
	var stroll = Crowd.new()
	stroll.world = get_parent()
	var source := Models.character("Yuzu")
	var walk := Models.animation(source).get_animation("Cafe_Walk")
	for key in LOCAL:
		var block: float = bay.tiles[key].scale_factor*18.
		var traffic := Traffic.new()
		traffic.half_width = block-1.51
		traffic.straight = (traffic.half_width-traffic.TURN)*2.
		traffic.quarter = traffic.straight+traffic.TURN*PI*.5
		for i in 4:
			var center: Vector3 = bay.centers[key]+Vector3(block*(1 if i%2 else -1),.04,block*(1 if i>=2 else -1))
			var style: String = LOCAL[key][i]
			var schedule: Array=BLOCKS[key][i]
			var gap: float=traffic.quarter*4./schedule[0]
			_car(style,traffic,{"mid":center,"phase":0.},gap/HEADWAY,(START+schedule[1])*gap)
			# A second lane near the central arcade would overlap the traffic
			# on the ring, so use two pedestrian paces there instead.
			for j in 3:
				stroll.origin = bay.centers[key]
				stroll.spawn(center-stroll.origin,j+i*3,walk,key)
				var person: Dictionary = stroll.walkers.back()
				person.dist = person.radius*(.53+fposmod((i+1)*3.57+j*2.5,7.))
				person.speed = .84+.073*i+(.09 if person.dir>0 else .0)
				person.ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
				_atmosphere(person.node,105.)
	source.free()
	pedestrians=stroll.walkers
	add_child(neighbours)
	neighbours.setup()
	_boulevard(bay,RING,18,0.)
	var back := RING.duplicate()
	back.reverse()
	_boulevard(bay,back,18,.2202)
	_boulevard(bay,["sunny","millennium","eridu","trinity","sunny"],10,.1464)
	_boulevard(bay,["sunny","gehenna","abydos","sunny"],9,.1029)
	for area in bay.sites:
		var stop = bay.sites[area].lookout
		stop.detail(true)
		if stop.host:
			var ap := Models.animation(stop.host)
			if ap and ap.current_animation:
				ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
				railings.append(ap)

static func _lane(curve: Curve3D,s: float) -> Vector3:
	var p := curve.sample_baked(fposmod(s,curve.get_baked_length()),true)
	var front := curve.sample_baked(fposmod(s+.46,curve.get_baked_length()),true)
	return p+(front-p).cross(Vector3.UP).normalized()*3.971+Vector3.UP*.061

static func car_pose(bus, elapsed: float) -> Transform3D:
	var s: float=bus.shift+elapsed*bus.speed
	var p: Vector3
	var f: Vector3
	if bus.street:
		bus.stop.phase=s
		p=bus.street.sample(bus.stop)
		f=bus.street.sample(bus.stop,1.3)-bus.street.sample(bus.stop,-1.3)
	else:
		p=_lane(bus.stop,s)
		f=_lane(bus.stop,s+1.3)-_lane(bus.stop,s-1.3)
	f=f.normalized()
	var side := Vector3.UP.cross(f).normalized()
	return Transform3D(Basis(side,f.cross(side),f),p)

func animate(elapsed: float, night: float, camera: Camera3D) -> void:
	var eye := camera.global_position
	neighbours.pose(elapsed,eye)
	for actor in pedestrians:
		var s: float = actor.dist+elapsed*actor.speed*actor.dir
		var p := Crowd.sidewalk(actor,s)
		var nearby := p.distance_squared_to(eye)<125.*125.
		var figure: Node3D = actor.node
		figure.visible = nearby
		if not nearby: continue
		var path := Crowd.sidewalk(actor,s+.33*actor.dir)-Crowd.sidewalk(actor,s-.33*actor.dir)
		figure.rotation.y = atan2(path.x,path.z)
		figure.position = p
		actor.ap.seek(fposmod((elapsed*actor.speed+actor.dist)/actor.stride,1.)*actor.ap.current_animation_length,true)
		if actor.has("contact"): actor.contact.stamp()
	for ap in railings:
		ap.seek(fposmod(elapsed,ap.current_animation_length),true)
	for bus in vehicles:
		var car: Vehicle = bus.model
		car.transform=car_pose(bus,elapsed)
		# Roll from the absolute odometer, not the previous rendered frame.
		var travel: float = elapsed*bus.speed+bus.shift
		for j in car.wheels.size():
			car.wheels[j].rotation.x=fposmod(travel/car.radii[j],TAU)
		for tread in car.treads:
			tread.uv1_offset.y=fposmod(-travel*Vehicle.TREAD_REPEATS[car.style],1.)
		if car.style=="patrol": car.flash_lights(elapsed+bus.shift,true)
		if _lamps!=(night>.23): car.headlights(night,false)
	_lamps = night>.23
