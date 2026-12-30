extends Node3D
const Bay = preload("res://src/world/Bay.gd")
const Paint = preload("res://src/world/CityPaint.gd")
const Harbor = preload("res://src/world/Harbor.gd")
const Models = preload("res://src/world/Models.gd")
const ZONES := ["sunny","millennium","abydos","gehenna","trinity","eridu"]
const NAMES := {
	"sunny":"晴空街区", "millennium":"千年科技城", "abydos":"阿拜多斯海岸", "gehenna":"格黑娜工业港",
	"trinity":"圣三一高街", "eridu":"零号废墟", "club":"PLAY! 地下活动室", "liner":"翡翠星辰号",
	"bridge":"跨海彩虹大桥","arena":"艾利都核心塔"
}
const TITLES := {"sunny":"SUNNY QUARTER","millennium":"MILLENNIUM","abydos":"ABYDOS",
	"gehenna":"GEHENNA","trinity":"TRINITY","eridu":"ERIDU","club":"PLAY!","liner":"EMERALD STAR",
	"bridge":"RAINBOW ROAD","arena":"THE CORE"}
const TAPE_POINTS := [[-33,-10],[36,25],[27,-36],[-36,22],[-26,36],[36,-22],[33,36],[-36,-16],[12,-36],[36,32]]
var id := ""
var bay: Bay
var offset := Vector3.ZERO
var details: Node3D
var fine_meshes: Array[Node3D] = []
var layout := {}
var obstacles := []
var static_body := StaticBody3D.new()
const CAMERA_LAYER := 8
const LIMIT := &"map_limit"
var extent := 46.0
var roadside := []
var city: Node3D
var train: Node3D
var scenic := false
var wheel: Node3D
var gondolas: Array[Node3D] = []
var turbines := []
var rain: CPUParticles3D
var plaza := []
var furniture := []
var scale_factor := 1.0
const GLASS := Paint.PANE
var harbor: Harbor
var breeze: Node3D
var landscape: Node3D
var origin := Vector3.ZERO

static var sets := {}

static func scenery(area: String, distant := false) -> Node3D:
	# Retain the shared sets across missions. Action stages still have
	# their own local collision, without a cut-off street in the background.
	if not sets.has(area):
		sets[area] = load("res://assets/world/"+area+".glb")
	var root: Node3D = sets[area].instantiate()
	if area=="bay" and DisplayServer.get_name()!="headless":
		for block in ["esplanade","uptown"]:
			if not sets.has(block):
				sets[block] = load("res://assets/world/"+block+".glb")
			root.add_child(sets[block].instantiate())
		var grove = preload("res://src/world/Greenbelt.gd").new()
		grove.name="CoastalGroves"
		root.add_child(grove)
		grove.grow(Bay.atlas.get("greenbelt",[]))
	if distant:
		for mesh in root.find_children("*","MeshInstance3D",true,false):
			if mesh.name not in ["City blocks","Landmarks","Paving","Archive crystal"]:
				mesh.free()
			else:
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	finish_city(root,area)
	return root

func _background() -> void:
	origin = Bay._xyz(Bay.atlas.centers[id])
	landscape = scenery("bay")
	landscape.position = -origin
	add_child(landscape)
	for area in Bay.atlas.centers:
		var delta := Bay._xyz(Bay.atlas.centers[area])-origin
		if area==id or (DisplayServer.get_name()=="headless" and delta.length()>270):
			continue
		var skyline := scenery(area,true)
		skyline.position = delta
		add_child(skyline)

static func finish_city(root: Node3D, area: String) -> void:
	# Generated sets share one material across hundreds of facade pieces.
	# Keep them batched without mutating the imported resources or previews.
	var palette := {}
	for mesh in root.find_children("*","MeshInstance3D",true,false):
		if mesh.name in ["Lettering","Power lines","Promenade"] or mesh.name.begins_with("Terrace canopy"):
			mesh.layers = 2
		if area in ZONES and mesh.name in ["Lettering","Power lines","Promenade"]:
			mesh.visibility_range_end=246.
			mesh.visibility_range_end_margin=75.
			mesh.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		if area=="bay" and mesh.name.begins_with("Office returns"):
			mesh.layers=2
		for index in mesh.mesh.get_surface_count():
			var src = mesh.get_active_material(index)
			if not src is StandardMaterial3D:
				continue
			if not palette.has(src):
				var tag: String = src.resource_name
				if area in ZONES or area=="bay":
					palette[src] = Paint.swatch(tag,src.albedo_color)
				else:
					palette[src] = _stage_material(src,tag,area)
			mesh.set_surface_override_material(index,palette[src])

static func _stage_material(src: StandardMaterial3D, tag: String, area: String) -> Material:
	var mat := src.duplicate() as StandardMaterial3D
	var color := tag.get_slice("_",1)
	var surface := Paint.Surfaces.finish(color,mat.albedo_color)
	if surface and not tag.begins_with("Glow_"):
		return surface
	if tag.begins_with("Glow_") or tag in ["Ink_ffefba","Ink_e1fbff","Ink_fff7df"]:
		mat.emission_enabled = true
		mat.emission = mat.albedo_color
		mat.emission_energy_multiplier = 2.18 if area in ["arena","liner"] else 1.28
		mat.roughness = .42
		mat.metallic_specular = .31
	elif color in GLASS:
		mat.roughness = .24
		mat.metallic = .17
		mat.metallic_specular = .62
		mat.clearcoat_enabled = true
		mat.clearcoat = .29
	elif area=="arena":
		mat.roughness = .45
		mat.metallic_specular = .36
	else:
		mat.roughness = .87
		mat.metallic_specular = .16
	return mat

func build(zone: String, displayed := [], unlocked := [], tile := false) -> void:
	add_child(static_body)
	if zone in ZONES and not unlocked.is_empty():
		bay = Bay.new()
		bay.build(self,zone,unlocked)
		select_area(zone)
		_water()
		return
	id = zone
	layout = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/"+id+".json"))
	extent = maxf(absf(layout.bounds[0]),absf(layout.bounds[1]))
	if not layout.lanes.is_empty():
		scale_factor = layout.lanes[2]/36.0
	if id in ZONES:
		city = scenery(id)
		if not tile:
			_background()
	else:
		city = load("res://assets/world/"+id+".glb").instantiate()
		finish_city(city,id)
	add_child(city)
	if not tile:
		for ground in layout.ground:
			_block(ground)
		# Only the outer walls end the playable map. Hitting a shop, a car
		# or a lamp post inside the level must never trigger the travel hint.
		var limit := StaticBody3D.new()
		limit.name = "MapLimit"
		limit.set_meta(LIMIT,true)
		add_child(limit)
		var b: Array = layout.bounds
		for side in [b[0],b[1]]:
			_block([side,3,(b[2]+b[3])*.5,.34,6,b[3]-b[2]+1],limit)
		for side in [b[2],b[3]]:
			_block([(b[0]+b[1])*.5,3,side,b[1]-b[0]+1,6,.34],limit)
	if layout.has("camera"):
		# Keep canopies and narrow poles out of the chase camera. This layer
		# must not alter navigation, gun sightlines or character collision.
		var blockers := StaticBody3D.new()
		blockers.collision_layer = CAMERA_LAYER
		blockers.collision_mask = 0
		add_child(blockers)
		for item in layout.camera:
			_block(item,blockers)
	for obstacle in layout.collision:
		_block(obstacle)
		obstacles.append(Rect2(obstacle[0]-obstacle[3]*.5,obstacle[2]-obstacle[5]*.5,obstacle[3],obstacle[5]))
	if not tile and (id in ZONES or id in ["bridge","liner","arena"]):
		_water()
	if id == "club":
		_club(displayed)
	if id == "millennium":
		_train()
	if id in ZONES:
		details = Node3D.new()
		details.name = "Sidewalk"
		add_child(details)
		if not scenic:
			_kiosks()
		_street_furniture()
		for mesh in city.find_children("*","MeshInstance3D",true,false):
			if mesh.name in ["Promenade","Canopy","Power lines","Lettering"]:
				fine_meshes.append(mesh)

func mark_limits() -> void:
	if id not in ZONES or bay:
		return
	# A road still visible beyond a closed chapter gets a short row of
	# reflectors. Keep these out of the title, credits and distant shots.
	var roads := []
	for direction in [Vector3.FORWARD,Vector3.BACK,Vector3.RIGHT,Vector3.LEFT]:
		roads.append([direction,Vector3.ZERO,4.68])
	for slip in Bay.atlas.ramps:
		if slip.area!=id: continue
		var axis := Vector3(slip.axis[0],0,slip.axis[1])
		var side := Bay._xyz(slip.samples[0])-origin-axis*Bay.radius(id)
		roads.append([axis,side,slip.half-.41])
	for road in roads:
		var direction: Vector3 = road[0]
		var row := Node3D.new()
		add_child(row)
		row.position = direction*(extent-.38)+road[1]
		row.rotation.y = atan2(direction.x,direction.z)
		var ink := Color("24354b")
		var gold := Color("ffce54")
		for side in [-1,1]:
			var x: float = side*road[2]
			Models.box(row,Vector3(x,.52,0),Vector3(.26,1.04,.31),ink)
			Models.box(row,Vector3(x,1.04,0),Vector3(.28,.18,.32),gold,true)
		for i in range(-6,7):
			var spacing: float = road[2]/6.7
			var paint := Models.box(row,Vector3(i*spacing,.093,0),Vector3(spacing*.48,.025,.5),gold,true)
			paint.rotation.y = .53
		for mesh in row.get_children():
			mesh.visibility_range_end = 39.0
			mesh.visibility_range_end_margin = 4.0

func select_area(area: String) -> void:
	var tile = bay.tiles[area]
	id = area
	city = tile.city
	layout = tile.layout
	extent = bay.radius(area)
	offset = bay.centers[area]
	scale_factor = tile.scale_factor
	obstacles = tile.obstacles
	plaza = []
	for entry in tile.plaza:
		var copy: Dictionary = entry.duplicate()
		copy.at += offset
		plaza.append(copy)

func height(pos: Vector3) -> float:
	return bay.height(pos) if bay else 0.0

func _street_furniture() -> void:
	if id=="sunny":
		for x in [-18,18]:
			for z in [-18,18]:
				for s in [-1,1]:
					_display("my_gamecenter_01_p_vendingmachine_01",x+8.64*s,z+3*s,2.1,PI if s>0 else 0)
	var shop := {"sunny":"my_event058_icecreamtableset","millennium":"my_event070_cycle_stand",
		"gehenna":"my_event087_ramentable","trinity":"my_event094_sakurabench",
		"abydos":"my_event058_parasolandsunbed","eridu":"my_event23_workbench"}
	var edge := 43.45 if id=="sunny" else 55.8
	for s in [-1,1]:
		_display(shop[id],s*edge,-s*16.3,3.04 if id in ["trinity","abydos"] else 2.27,PI if s>0 else 0)
		_display("my_event074_noticeboard",s*edge,s*26.3,2.45,PI if s>0 else 0)
		_display("my_cafe_01_b_flowerpot",s*edge,s*24.3,1.19)
		_display("my_shoppingmall_01_bench_01",-s*24.35,s*edge,2.42,PI*.5*s)
		if id!="eridu":
			_display("my_event059_benchtable",s*15.3,s*edge,2.5)
			_display("my_poolparty_01_b_parasol",s*17.1,s*edge,3.0)
			_display("my_event058_lemontree",s*19.3,s*edge,2.14)

func _display(asset: String, x: float, z: float, span: float, yaw := 0.0) -> void:
	var prop := Models.prop(asset,span,false)
	details.add_child(prop)
	for piece in prop.find_children("*","MeshInstance3D",true,false):
		piece.layers = 2
		piece.visibility_range_end = 148.
		piece.visibility_range_end_margin = 39.
		piece.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	prop.position = Vector3(x,.04,z)
	prop.rotation.y = yaw

func _block(data: Array, owner_body := static_body) -> void:
	var shape := CollisionShape3D.new()
	var volume := BoxShape3D.new()
	volume.size = Vector3(data[3],data[4],data[5])
	shape.position = Vector3(data[0],data[1],data[2])
	shape.shape = volume
	owner_body.add_child(shape)

func _water() -> void:
	harbor = Harbor.new()
	add_child(harbor)
	harbor.setup(self)
	if bay or landscape:
		breeze = preload("res://src/world/Breeze.gd").new()
		add_child(breeze)
		breeze.setup(self)
	if landscape:
		wheel = landscape.find_child("Ferris",true,false)
		for i in 24:
			var cabin = landscape.find_child("Gondola_%02d"%i,true,false)
			if cabin:
				gondolas.append(cabin)
		for i in Bay.atlas.get("spindles",[]).size():
			var rotor = landscape.find_child("Generator_%02d"%i,true,false)
			if rotor:
				turbines.append([rotor,rotor.basis,float(Bay.atlas.spindles[i][4])])

func present(elapsed: float, sky, camera: Camera3D) -> void:
	Paint.publish(sky,origin)
	for item in turbines:
		item[0].basis=item[1]*Basis(Vector3.BACK,elapsed*item[2])
	if wheel:
		var center := Bay._xyz(Bay.atlas.wheel)
		var rot := Basis(Vector3.BACK,elapsed*.062)
		wheel.transform = Transform3D(rot,center-rot*center)
		for i in gondolas.size():
			var rest := Vector3(cos(i*PI/12.),sin(i*PI/12.),0)*float(Bay.atlas.wheel[3])
			gondolas[i].position = rot*rest-rest
	var shuttle = bay.tiles.millennium.train if bay else train
	if shuttle:
		shuttle.animate(elapsed)

	if breeze:
		breeze.animate(elapsed,sky,camera)
	if harbor:
		harbor.animate(elapsed,sky,camera)

func _train() -> void:
	train = preload("res://src/world/Monorail.gd").new()
	add_child(train)

func _prop(file: String, at: Vector3, span: float, angle := 0.0) -> Node3D:
	var display := Models.prop(file,span)
	add_child(display)
	display.position = at
	display.rotation.y = angle
	return display

func _club(displayed: Array) -> void:
	_prop("my_event076_board",Vector3(-6,0,-6.3),3.7)
	_prop("my_gamedevdept_01_monitor_02",Vector3(0,0,-5.95),2.82,1.57)
	_prop("my_gamecenter_01_p_speedrace",Vector3(6,0,-6.1),3.6)
	_prop("my_event22_locker",Vector3(-8.33,0,4.2),2.64,1.57)
	_prop("my_gamecenter_01_p_dollcrane",Vector3(8.33,0,4.2),2.77,-1.57)
	update_decor(displayed)

func update_decor(displayed: Array) -> void:
	for node in furniture:
		node.queue_free()
	furniture.clear()
	var names: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/props.json"))
	for entry in displayed:
		var i := "abcdef".find(entry.slot)
		if i<0 or int(entry.item)>names.size():
			continue
		var point := Vector3([-6.2,-6.2,-3.6,3.6,6.2,6.2][i],.26,[-2.2,2.2,5.1,5.1,2.2,-2.2][i])
		var pivot := _prop(names[int(entry.item)-1],point,2.36,clampf(-point.x*.12,-.8,.8))
		furniture.append(pivot)

func _kiosks() -> void:
	var garage := point("garage")
	var home := point("home")
	for place in [home,garage]:
		var color := Color("58fada") if place == home else Color("ffbf43")
		preload("res://src/world/Effects.gd").landing(self,place,color,1.55)
	plaza = [{"at":home,"name":"PLAY! 据点","action":"club"}, {"at":garage,"name":"工程部车库","action":"garage"}]

func point(key: String) -> Vector3:
	var item: Array = layout.points[key]
	return offset+Vector3(item[0],.065,item[1])

func street(pair: Array) -> Vector3:
	return offset+Vector3(pair[0]*scale_factor,.06,pair[1]*scale_factor)

func is_clear(pos: Vector3, radius := .39) -> bool:
	if bay:
		return bay.valid(pos,radius)
	var bounds: Array = layout.bounds
	if pos.x<=bounds[0]+radius or pos.x>=bounds[1]-radius or pos.z<=bounds[2]+radius or pos.z>=bounds[3]-radius:
		return false
	return clear_blocks(pos,radius)

func clear_blocks(pos: Vector3, radius: float) -> bool:
	var at := Vector2(pos.x,pos.z)
	for rect in obstacles:
		if rect.grow(radius).has_point(at):
			return false
	return true

func safe_point(pos: Vector3, radius := .45) -> Vector3:
	if is_clear(pos,radius):
		return grounded(pos)
	for step in range(1,30):
		for i in 12:
			var candidate := pos+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/12)*step*.73
			if is_clear(candidate,radius):
				return grounded(candidate)
	return point("start")

func grounded(pos: Vector3, lift := .06) -> Vector3:
	if bay:
		pos.y = bay.height(pos)+lift
	return pos

func wall(from: Vector3, to: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from,to,1))

func visible_path(start: Vector3, goal: Vector3) -> bool:
	return wall(start+Vector3.UP*.55,goal+Vector3.UP*.55).is_empty()

func clear_route(a: Vector3, b: Vector3, margin: float) -> bool:
	var start := Vector3(a.x,height(a)+.42,a.z)
	var end := Vector3(b.x,height(b)+.42,b.z)
	for vehicle in roadside:
		# Moving traffic yields to the player. Replanning around an oncoming
		# car each frame used to send the GPS back to the previous junction.
		if not is_instance_valid(vehicle) or vehicle.driven or vehicle.automatic and bay:
			continue
		var point := Vector2(vehicle.position.x,vehicle.position.z)
		var here := Vector2(a.x,a.z)
		var closest := Geometry2D.get_closest_point_to_segment(point,here,Vector2(b.x,b.z))
		var needed := margin+(.88 if vehicle.kind=="bike" else 2.13)
		if closest.distance_squared_to(point)<needed*needed and closest.distance_to(here)>.1:
			return false
	if not wall(start,end).is_empty():
		return false
	var side := (end-start).cross(Vector3.UP).normalized()*margin
	return wall(start+side,end+side).is_empty() and wall(start-side,end-side).is_empty()

func waypoint(start: Vector3, goal: Vector3, margin := .48) -> Vector3:
	if bay and (bay.tile_at(start)!=id or bay.tile_at(goal)!=id):
		var path := bay.route(self,start,goal,margin)
		var ahead := 5.8 if margin>.8 else 2.65
		for i in range(1,path.size()-1):
			var p := path[i]
			var gap := Vector2(start.x-p.x,start.z-p.z).length()
			if gap>ahead:
				return p
			if gap>.94 and start.direction_to(p).dot(p.direction_to(path[i+1]))<.56:
				return p
		return goal
	if layout.lanes.is_empty() or clear_route(start,goal,margin):
		return goal
	# A door or host may stand closer to a planter than the half-width
	# of a truck. Stop alongside the curb instead of orbiting the junction.
	if margin>.75 and not is_clear(goal,margin):
		var approach := safe_point(goal,margin+.12)
		if approach.distance_to(goal)<2.25 and clear_route(start,approach,margin):
			return approach
	# Each pair of intersections is connected by orthogonal roads. Include both
	# ends of the route in the cost so the guide never points back to the last turn.
	var from := []
	var to := []
	for x in layout.lanes:
		for z in layout.lanes:
			var p := offset+Vector3(x,.06,z)
			if p.distance_to(start)>1.05 and clear_route(start,p,margin):
				from.append(p)
			if clear_route(p,goal,minf(margin,.62)):
				to.append(p)
	var best := goal
	var distance := INF
	for p: Vector3 in from:
		var approach := start.distance_to(p)
		for q: Vector3 in to:
			var cost := approach+(absf(p.x-q.x)+absf(p.z-q.z))*1.01+q.distance_to(goal)
			if cost<distance:
				distance = cost
				best = p
	return best

func add_rain(camera: Camera3D) -> void:
	rain = CPUParticles3D.new()
	camera.add_child(rain)
	rain.position = Vector3(0,12,-7)
	rain.amount = 1400
	rain.lifetime = .95
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(12,4,14)
	rain.direction = Vector3(.1,-1,.1)
	rain.spread = 4
	rain.gravity = Vector3(0,-17,0)
	rain.initial_velocity_min = 18
	rain.initial_velocity_max = 20
	var drop := BoxMesh.new()
	drop.size = Vector3(.009,.34,.009)
	drop.material = Models.solid_color(Color("92ddff80"),true)
	rain.mesh = drop
