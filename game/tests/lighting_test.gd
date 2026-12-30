extends "res://tests/Harness.gd"

var failures := 0

func check(ok: bool, name: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ",name)

func run():
	if not headless:
		hud = preload("res://src/ui/Hud.gd").new()
		hud.app = self
		root.add_child(hud)
	await mount("millennium")
	var sky = world.sky
	sky.set_period(3)
	var window := false
	var neon := false
	for obj in world.zone.city.find_children("*","MeshInstance3D",true,false):
		for index in obj.mesh.get_surface_count():
			var base = obj.mesh.surface_get_material(index)
			var material = obj.get_active_material(index)
			if base.resource_name.get_slice("_",1) in District.GLASS:
				window = window or (material is ShaderMaterial and material.shader==District.Paint.WINDOW and
					material.get_shader_parameter("field")==District.Paint.FIELD)
			elif base.resource_name.begins_with("Glow_"):
				neon = neon or (material is ShaderMaterial and material.shader==District.Paint.INK and
					material.get_shader_parameter("signal_paint")==true)
	check(neon and window and sky.env.glow_enabled and sky.night>.9,"glass and neon")
	world.rides.call_ride("patrol")
	world.press(KEY_H,true)
	await snap("night",28)
	var model = world.rides.current.model
	check(model.lamps.visible and model.beam.visible,"player headlights")
	for bus in world.rides.traffic.fleet:
		check(bus.node.model.lamps.visible and not bus.node.model.beam,"traffic glow budget")
	world.high_detail = false
	sky.set_detail(false)
	await snap("night_medium",14)
	check(not sky.env.glow_enabled and not sky.light.shadow_enabled and not model.beam.visible,"medium profile")
	sky.set_period(0)
	await physics_frame
	await physics_frame
	check(not model.lamps.visible,"daylight lenses off")
	await mount("m24")
	world.crew.select(3)
	world.crew.active.charge = 2
	world.press(KEY_X,true)
	await snap("sword",14)
	check(world.fight.artist==3 and world.crew.active.charge==0,"charged EX beam")
	if hud:
		hud.free()
	world.free()
	await process_frame
	if not failures:
		print("PASS neon and glass, driver and traffic lamps, quality toggle and charged beam")
	quit(1 if failures else 0)
