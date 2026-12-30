extends Node3D
const Models = preload("res://src/world/Models.gd")
# Imported glTFs face +Z. The driver, traffic and scripted vehicles all use
# the same wheel pivots. Distances are signed, in this model's forward frame.
const TREAD_REPEATS := {"light":2.32,"heavy":2.10,"sweeper":1.73,"enforcer":2.53}
const WRAP := preload("res://src/world/Livery.gdshader")
const TRUCK_LAMP := Vector3(.64,.84,2.156)
const LAMPS := {"car":Vector3(.674,.754,1.786),"taxi":Vector3(.64,.716,1.697),
	"patrol":TRUCK_LAMP,"convoy":TRUCK_LAMP,"van":TRUCK_LAMP,
	"light":Vector3(.68,.57,1.994),"heavy":Vector3(.65,.68,2.01)}
# Visuals only. Prices and ownership come from StudioService.
const FINISHES := {
	"stock":["原厂","bac9dd","f6faff",0],
	"sakura":["樱花快递","ee5187","fff2df",1],
	"lagoon":["潮汐蓝","09a8bc","baffed",2],
	"voltage":["街机闪电","5030ad","ffbb16",3],
	"midnight":["午夜拉力","112035","f5b753",4],
	"festival":["展会限定","f16725","fff9bf",3]
}
var style: String
var crown: Node3D
var turret_home := Vector3.ZERO
var muzzle: Node3D
var wheels: Array[MeshInstance3D] = []
var brushes: Array[MeshInstance3D] = []
var radii := PackedFloat32Array()
var hub_heights := PackedFloat32Array()
var suspension := Vector2.ZERO
var angular_rate := Vector2.ZERO
var grade := Vector2.ZERO
var treads: Array[StandardMaterial3D] = []
var track_centers := PackedFloat32Array()
var panels: Array[StandardMaterial3D] = []
var surfaces := []
var finish := "stock"
var beacons: Array[StandardMaterial3D] = []
var lamps: Node3D
var beam: SpotLight3D

func _init(asset: String) -> void:
	style = asset
	var scene: Node3D = load("res://assets/world/"+asset+".glb").instantiate()
	add_child(scene)
	crown = scene.find_child("Crown",true,false)
	if crown:
		turret_home = crown.position
	muzzle = scene.find_child("Muzzle",true,false)
	for obj: MeshInstance3D in scene.find_children("*","MeshInstance3D",true,false):
		if obj.name.begins_with("Tyre_"):
			wheels.append(obj)
			hub_heights.append(obj.position.y)
			radii.append(obj.get_aabb().size.y*.5)
		elif obj.name.begins_with("Brush"):
			brushes.append(obj)
		for index in obj.mesh.get_surface_count():
			var mat := obj.get_active_material(index) as StandardMaterial3D
			if not mat:
				continue
			if mat.resource_name=="Glass":
				mat.metallic_specular = .67
				mat.roughness = .21
				mat.metallic = .14
			elif mat.resource_name in ["Livery","Bodywork"]:
				mat.metallic_specular = .29
				mat.roughness = .53
			elif mat.resource_name.begins_with("Glow_"):
				mat.emission_energy_multiplier = 1.57
			# Only mutable materials belong to the instance. In particular,
			# scrolling one track must not drive another tank in the garage.
			if obj.name.begins_with("Tread"):
				treads.append(_own(obj,index,mat))
				track_centers.append(obj.get_aabb().get_center().x)
			elif mat.resource_name=="Bodywork" or (style=="bike" and obj.name=="Frame"):
				panels.append(_own(obj,index,mat))
				surfaces.append({"mesh":obj,"index":index})
			elif mat.resource_name in ["Glow_ff3558","Glow_1498ff"]:
				beacons.append(_own(obj,index,mat))

func _own(obj: MeshInstance3D, index: int, original: StandardMaterial3D) -> StandardMaterial3D:
	var copy: StandardMaterial3D = original.duplicate()
	obj.set_surface_override_material(index,copy)
	return copy

func apply_finish(id: String) -> void:
	if finish==id or not FINISHES.has(id):
		return
	finish = id
	var palette: Array = FINISHES[id]
	for i in surfaces.size():
		var target: Dictionary = surfaces[i]
		if id=="stock":
			target.mesh.set_surface_override_material(target.index,panels[i])
			continue
		var wrap := ShaderMaterial.new()
		wrap.shader = WRAP
		wrap.set_shader_parameter("enamel",Color(palette[1]))
		wrap.set_shader_parameter("stripe",Color(palette[2]))
		wrap.set_shader_parameter("pattern",palette[3])
		wrap.set_shader_parameter("density",2.3 if style=="bike" else 1.0)
		if panels[i].albedo_texture:
			wrap.set_shader_parameter("keep_texture",true)
			wrap.set_shader_parameter("original",panels[i].albedo_texture)
		target.mesh.set_surface_override_material(target.index,wrap)

func flash_lights(age: float, sounding: bool) -> void:
	for i in beacons.size():
		var flash := sounding and int(age*7)%2==i
		beacons[i].emission_energy_multiplier = 4.15 if flash else .18

func headlights(night: float, driver: bool) -> void:
	if not LAMPS.has(style):
		return
	if night<.23:
		if lamps:
			lamps.hide()
		return
	var point: Vector3 = LAMPS[style]
	if not lamps:
		lamps = Node3D.new()
		add_child(lamps)
		var lens := SphereMesh.new()
		lens.radial_segments = 12
		lens.rings = 6
		for side in [-1,1]:
			var bulb := Models.shape(lamps,lens,Vector3(point.x*side,point.y,point.z),Color("ffefbb"),false)
			bulb.scale = Vector3(.198,.154,.106)
			bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bulb.material_override.emission_enabled = true
			bulb.material_override.emission = Color("ffe9bb")
			bulb.material_override.emission_energy_multiplier = 3.3
	lamps.show()
	# A single unshadowed road light for the driver. Traffic keeps only
	# the lenses, avoiding overlapping spotlights on busy intersections.
	if driver and not beam:
		beam = SpotLight3D.new()
		beam.position = Vector3(0,point.y+.16,point.z+.2)
		beam.rotation = Vector3(-.24,PI,0)
		beam.spot_range = 13.0
		beam.light_color = Color("fff2cc")
		beam.spot_angle = 33
		beam.spot_attenuation = .81
		lamps.add_child(beam)
	if beam:
		beam.visible = driver
		beam.light_energy = 3.4*night

func recoil(heavy: bool) -> void:
	if not crown:
		return
	var offset := crown.basis.z*(.218 if heavy else .124)
	angular_rate += Vector2(-crown.basis.z.z,crown.basis.z.x)*(1.66 if heavy else 1.12)
	crown.position = turret_home-offset
	var spring := crown.create_tween()
	spring.tween_property(crown,"position",turret_home+offset*.08,.135).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	spring.tween_property(crown,"position",turret_home,.095)

func settle(incline: Vector2, lift: float) -> void:
	suspension = Vector2.ZERO
	angular_rate = Vector2.ZERO
	grade = incline
	_pose(lift)

func damp(dt: float, incline: Vector2, lift: float, accel: float, lateral: float, mass: float) -> void:
	grade = grade.lerp(incline,1-exp(-dt*24))
	var pitch := clampf(-accel*.0033,-.065,.087)/mass
	var lean := lateral*(.136 if style=="bike" else -.068)/mass
	var target := Vector2(pitch,lean)
	# The critically damped road attitude and the softer inertial spring
	# are separate: braking downhill should still point the nose down.
	var omega := 15.0/sqrt(mass)
	angular_rate += ((target-suspension)*omega*omega-angular_rate*omega*1.41)*dt
	suspension = (suspension+angular_rate*dt).clamp(Vector2(-.112,-.27),Vector2(.13,.27))
	_pose(lift)

func _pose(lift: float) -> void:
	position.y = lift
	rotation = Vector3(grade.x+suspension.x,0,grade.y+suspension.y)
	# Let the axles move in their wheel wells while the cabin pitches.
	# Track rollers are part of a rigid belt and follow the hull together.
	if treads.is_empty():
		for i in wheels.size():
			var wheel := wheels[i]
			wheel.position.y = hub_heights[i]+wheel.position.z*sin(suspension.x)-wheel.position.x*sin(suspension.y)

func roll(travel: float, turn := 0.0) -> void:
	# Inner/outer wheels cover different distances on a bend. The lower
	# run on each tracked model has decreasing texture V toward the nose.
	for i in wheels.size():
		var wheel := wheels[i]
		var distance := travel-turn*wheel.position.x
		wheel.rotation.x = fmod(wheel.rotation.x+distance/radii[i],TAU)
	for i in treads.size():
		var distance := travel-turn*track_centers[i]
		var mat := treads[i]
		mat.uv1_offset.y = fposmod(mat.uv1_offset.y-distance*TREAD_REPEATS[style],1.0)
	for brush in brushes:
		brush.rotation.y = fmod(brush.rotation.y-signf(brush.position.x)*travel*3.0,TAU)

func follow_route(target: Vector3, distance: float, weight: float) -> void:
	var delta := target-position
	var previous := rotation.y
	rotation.y = lerp_angle(previous,atan2(delta.x,delta.z),weight)
	position = position.move_toward(target,distance)
	roll(minf(delta.length(),distance),angle_difference(previous,rotation.y))
