extends RefCounted

const Models = preload("res://src/world/Models.gd")
var world
var damage_numbers := []
var notes := []
var chip := BoxMesh.new()
var round_mesh := SphereMesh.new()

func setup(parent: Node3D) -> void:
	world = parent
	chip.size = Vector3(.105,.105,.105)
	round_mesh.radius = .5
	round_mesh.height = 1
	round_mesh.radial_segments = 12
	round_mesh.rings = 6

func glow(node: MeshInstance3D, tint: Color, energy: float) -> void:
	var mat: StandardMaterial3D = node.material_override
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mat.emission_enabled = true
	mat.emission = tint
	mat.emission_energy_multiplier = energy

func spark(parent: Node3D, point: Vector3, diameter: float, tint: Color) -> MeshInstance3D:
	var ball := Models.shape(parent,round_mesh,point,tint)
	ball.scale = Vector3.ONE*diameter
	glow(ball,tint,2.6)
	return ball

func flash(at: Vector3, tint: Color, radius: float, life: float) -> void:
	var flare := spark(world,at,radius,tint)
	if world.high_detail:
		var light := OmniLight3D.new()
		light.light_color = tint
		light.omni_range = radius*3.4
		light.light_energy = 2.8
		flare.add_child(light)
		light.create_tween().tween_property(light,"light_energy",0.0,life)
	var anim := flare.create_tween()
	anim.tween_property(flare,"scale",Vector3.ONE*.01,life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	anim.tween_callback(flare.queue_free)

func discharge(tip: Vector3, end: Vector3, heavy: bool) -> MeshInstance3D:
	var direction := tip.direction_to(end)
	var size := 1.16 if heavy else .76
	flash(tip+direction*.32,Color("ffcf5b"),size,.098)
	burst(tip,Color("ff9934"),10 if heavy else 6,size*.69)
	var shell := spark(world,tip,.34 if heavy else .245,Color("fff5ae"))
	if direction.length_squared()>.01:
		shell.look_at(end,Vector3.UP if absf(direction.y)<.98 else Vector3.RIGHT)
	var trail := Models.shape(shell,round_mesh,Vector3(0,0,2.95),Color("ffad42"))
	trail.scale = Vector3(.62,.62,6.1)
	glow(trail,Color("ff991e"),2.4)
	return shell

func detonate(point: Vector3, heavy: bool) -> void:
	var radius := 2.6 if heavy else 1.45
	flash(point,Color("ffad46"),radius,.135)
	wave(point,radius*1.38,Color("fff6cc"),.31,true)
	for i in (8 if heavy else 5):
		var dir := Vector3(cos(i*2.4),.52+sin(i*1.2)*.8,sin(i*2.4))
		var puff := Models.shape(world,round_mesh,point+dir*.24,Color("ff873c"))
		puff.scale = Vector3.ONE*radius*.46
		var t := puff.create_tween().set_parallel()
		t.tween_property(puff,"position",point+dir*radius*.7,.39).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(puff.material_override,"albedo_color",Color("5b5269"),.23)
		t.tween_property(puff,"scale",Vector3.ONE*.01,.28).set_delay(.13)
		t.chain().tween_callback(puff.queue_free)

func exhaust(at: Vector3, phase: float) -> void:
	# Leave smoke in world space so it trails the departing airframe.
	var puff := Models.shape(world,round_mesh,at,Color("302c40"))
	puff.name = "Exhaust"
	puff.scale = Vector3.ONE*.28
	var drift := Vector3(.51*sin(phase*9),.64,.52*cos(phase*6))
	var anim := puff.create_tween().set_parallel()
	anim.tween_property(puff,"position",at+drift,.84)
	anim.tween_property(puff,"scale",Vector3.ONE*1.57,.44).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	anim.tween_property(puff.material_override,"albedo_color",Color("69647e"),.65)
	anim.chain().tween_property(puff,"scale",Vector3.ONE*.01,.21)
	anim.chain().tween_callback(puff.queue_free)

func light_sword(start: Vector3, end: Vector3, color: Color, charged: bool) -> void:
	var length := start.distance_to(end)
	if length<.05:
		return
	var direction := start.direction_to(end)
	var axis := Basis(Quaternion(Vector3.UP,direction))
	var size := 1.23 if charged else .94
	var tube := CylinderMesh.new()
	tube.height = length
	tube.top_radius = size*.43
	tube.bottom_radius = size*.23
	tube.radial_segments = 16
	var core := Models.shape(world,tube,start.lerp(end,.5),Color("d5ffff"))
	core.basis = axis
	glow(core,Color("78eafa"),2.6)
	var anim := core.create_tween()
	anim.tween_property(core,"scale",Vector3(.005,1,.005),.66).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	anim.tween_callback(core.queue_free)
	for i in (7 if world.high_detail else 3):
		var dist := minf(length,28.0)*(.045+.068*i)
		var gate := ring(world,start+direction*dist,size*(.66+i*.088),color,.055)
		gate.basis = axis
		glow(gate,color,2.4)
		var pulse := gate.create_tween().set_parallel()
		pulse.tween_property(gate,"position",start+direction*minf(length,dist+4.9),.47)
		pulse.tween_property(gate,"scale",Vector3.ONE*.02,.46).set_delay(i*.035)
		pulse.chain().tween_callback(gate.queue_free)
	flash(start,color,.72,.18)

func trace(origin: Vector3, end: Vector3, tint: Color, width := .06, duration := .15) -> void:
	var length := origin.distance_to(end)
	if length<.015:
		return
	var piece := Models.box(world,origin.lerp(end,.5),Vector3(width,width,length),tint,true)
	glow(piece,tint,1.6)
	piece.look_at(end,Vector3.UP if absf(origin.direction_to(end).y)<.99 else Vector3.RIGHT)
	var tween := piece.create_tween()
	tween.tween_property(piece,"scale",Vector3(.015,.015,1),duration).set_ease(Tween.EASE_IN)
	tween.tween_callback(piece.queue_free)

func burst(where: Vector3, color: Color, count: int, radius := 1.0) -> void:
	for i in count:
		var piece := Models.shape(world,chip,where,[color,Color.WHITE,Color("ffe16d"),color][i%4])
		var direction := Vector3(randf_range(-1,1),randf_range(-.55,1.35),randf_range(-1,1))
		piece.rotation = direction*PI
		piece.scale *= randf_range(.62,1.45)
		var dest := where+direction*radius
		var anim := piece.create_tween().set_parallel()
		anim.tween_property(piece,"position",dest,.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		anim.tween_property(piece,"rotation",direction*8,.42)
		anim.tween_property(piece,"scale",Vector3.ONE*.025,.45)
		anim.chain().tween_callback(piece.queue_free)

func wave(at: Vector3, radius: float, color: Color, life := .42, vertical := false) -> void:
	var hoop := ring(world, at, radius, color, .075)
	if vertical:
		hoop.rotation.x = PI/2
	hoop.scale = Vector3.ONE*.05
	var anim := hoop.create_tween().set_parallel()
	anim.tween_property(hoop,"scale",Vector3.ONE,life).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	anim.tween_property(hoop.material_override,"albedo_color",Color(color,0),life)
	anim.chain().tween_callback(hoop.queue_free)

func ring(parent: Node3D, at: Vector3, radius: float, tint: Color, thickness := .1) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius*(1.0-thickness)
	mesh.outer_radius = radius
	mesh.rings = 38
	mesh.ring_segments = 8
	return Models.shape(parent,mesh,at,tint)

static func landing(parent: Node3D, at: Vector3, tint: Color, radius: float) -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2.ONE*radius*2.0
	var token := MeshInstance3D.new()
	token.name = "Landing"
	token.mesh = mesh
	token.position = at+Vector3.UP*.035
	token.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://src/world/waypoint.gdshader")
	mat.set_shader_parameter("tint",tint)
	token.material_override = mat
	parent.add_child(token)
	return token

func marker(at: Vector3, color: Color, radius := 1.43) -> Node3D:
	var token := Node3D.new()
	world.add_child(token)
	token.position = at
	landing(token,Vector3.ZERO,color,radius)
	return token

func budget_case(origin: Vector3, landing: Vector3) -> Node3D:
	var box := Node3D.new()
	world.add_child(box)
	var leather := Color("214c78")
	var gold := Color("ffbd32")
	Models.box(box,Vector3.ZERO,Vector3(1.12,.69,.43),leather)
	Models.box(box,Vector3.UP*.395,Vector3(.36,.15,.09),gold)
	Models.box(box,Vector3.UP*.364,Vector3(.22,.101,.11),leather)
	for s in [-1,1]:
		Models.box(box,Vector3(s*.39,0,0),Vector3(.106,.714,.45),gold)
		Models.box(box,Vector3(s*.39,.14,.24),Vector3(.151,.15,.066),Color("fffbcc"))
		var sign := Label3D.new()
		sign.font = preload("res://assets/fonts/KivotosUI-Black.otf")
		sign.text = "¥"
		sign.font_size = 96
		sign.outline_size = 0
		sign.pixel_size = .006
		sign.modulate = gold
		sign.position = Vector3(0,.02,.229*s)
		sign.rotation.y = PI if s<0 else 0
		box.add_child(sign)
	box.position = origin
	var end := landing+Vector3.UP*.76
	var toss := box.create_tween()
	toss.tween_method(func(t: float): box.position = origin.lerp(end,t)+Vector3.UP*6.8*t*(1-t),0.0,1.0,.56)
	toss.parallel().tween_property(box,"rotation:x",TAU,.56)
	burst(origin,gold,14,1.48)
	return box

func star_target(point: Vector3, color: Color) -> Node3D:
	var node := Node3D.new()
	world.add_child(node)
	node.position = point
	ring(node,Vector3.ZERO,.625,Color("153575"),.17).rotation.x = PI/2
	ring(node,Vector3.ZERO,.568,Color("fff9e2"),.118).rotation.x = PI/2
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 10:
		mesh.surface_add_vertex(Vector3.ZERO)
		for k in [j,j+1]:
			var a: float = k*PI/5.0
			mesh.surface_add_vertex(Vector3(sin(a),cos(a),0)*(.475 if k%2==0 else .222))
	mesh.surface_end()
	var disc := Models.shape(node,mesh,Vector3.ZERO,color)
	disc.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	return node

func tape(at: Vector3) -> Node3D:
	var token := Node3D.new()
	world.add_child(token)
	token.position = at + Vector3.UP*1.12
	Models.box(token,Vector3.ZERO,Vector3(.91,.97,.22),Color("ffbb39"))
	Models.box(token,Vector3(0,.1,0),Vector3(.74,.58,.24),Color("182451"))
	Models.box(token,Vector3(0,.1,0),Vector3(.13,.41,.26),Color("6cf8e3"),true)
	Models.box(token,Vector3(0,.1,0),Vector3(.43,.13,.26),Color("6cf8e3"),true)
	for i in 6:
		Models.box(token,Vector3((i-2.5)*.11,-.39,0),Vector3(.067,.18,.23),Color("ffef86"))
	ring(token,Vector3(0,-.93,0),.82,Color("ffed74"),.05)
	token.create_tween().set_loops().tween_property(token,"rotation:y",TAU,3.8).from(0)
	return token

func popup(at: Vector3, value: String, tint: Color) -> void:
	damage_numbers.append({"at":at, "value":value, "color":tint, "ttl":.72})

func tick(dt: float) -> void:
	for digit in damage_numbers:
		digit.ttl -= dt
		digit.at += Vector3.UP*dt*1.74
	damage_numbers = damage_numbers.filter(func(d): return d.ttl>0)
