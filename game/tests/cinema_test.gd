extends "res://tests/Harness.gd"
const Dialogue = preload("res://src/ui/Dialogue.gd")
var failures := 0
var sound := preload("res://src/Sound.gd").new()
var story_key := "m15"
var skipped := ""
var slams := 0

func sfx(id):
	if id=="door":
		slams += 1
	sound.effect(id)

func after_dialogue(phase: String) -> void:
	skipped = phase

func check(ok: bool, context: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ",context)

func run():
	root.add_child(sound)
	await interruption()
	if not headless:
		hud = preload("res://src/ui/Hud.gd").new()
		hud.app = self
		root.add_child(hud)
	await squad_finish()
	if hud:
		hud.free()
	sound.close(root)
	sound.free()
	world.free()
	await process_frame
	if not headless:
		await create_timer(.12,true,false,true).timeout
	if not failures:
		print("PASS M15 monitor pullback, door, skip and M24 temporary five-member volley, single controller and cleanup")
	quit(1 if failures else 0)

func dialogue(phase: String) -> Dialogue:
	var page := Dialogue.new()
	page.app = self
	page.configure(phase)
	root.add_child(page)
	return page

func interruption():
	var scene := dialogue("open")
	var show := scene.intro
	check(show!=null and not show.game_hud.halted,"live game on the monitor")
	var props := show.screen.find_children("Yuuka_Original_Calculator*","MeshInstance3D",true,false)
	check(props.size()==1 and props[0].material_override is ShaderMaterial,"gold in-game calculator")
	var original := show.visitor.find_children("Yuuka_Original_Calculator*","MeshInstance3D",true,false)
	check(original.size()==1 and original[0].material_override==null,"real visitor keeps original calculator")
	for i in 239:
		await physics_frame
		if not headless and i in [14,100,194,233]:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(dest+"/door_"+str(i)+".png")
		if i==105:
			check(show.game_hud.halted and show.door.rotation.y>1.27 and slams==1,"pause and door sync")
		if i==191:
			check(show.arrived and show.visitor.position.z>.65,"guest entered")
	check(not is_instance_valid(show) and scene.speaker=="Yuuka" and scene.page==0,"land on first speech")
	scene.free()
	scene = dialogue("open")
	scene.shortcut(KEY_ENTER)
	check(not scene.intro and scene.speaker=="Yuuka","skip only cut")
	scene.shortcut(KEY_ESCAPE)
	check(skipped=="open" and slams==1,"skip dialogue")
	scene.free()
	scene = dialogue("close")
	check(scene.intro==null,"opening only")
	scene.free()
	await process_frame

func squad_finish():
	await mount("m24")
	var m = world.mission
	# Fast-forward the earlier stages in this visual fixture. The campaign
	# test drives the shield and patch with player inputs.
	m.complete()
	await snap("patch_ready",47)
	m.response(true,95)
	await snap("squad_ready",47)
	check(m.step=="finale","finale entry")
	for i in 5:
		world.press(KEY_1+i,true)
		world.press(KEY_Z,true)
		world.press(KEY_X,true)
		for tick in 13:
			await physics_frame
	check(m.count==5 and m.arena.volley!=null,"all five linked")
	var show = m.arena.volley
	if not show:
		return
	var body = world.crew.body
	check(show.guests.size()==4 and show.find_children("*","CollisionObject3D",true,false).is_empty(),"four cosmetic guests")
	await snap("squad",21)
	check(world.crew.members.filter(func(a):return a.is_visible_in_tree()).size()==1,"single playable model")
	await snap("salvo",17)
	await snap("finalhit",16)
	await snap("withdraw",62)
	check(world.crew.body==body and not is_instance_valid(show),"no second controller or lingering guests")
	check(m.transcript==["break","patch","finale"] and "link" in world.highlights,"finale report")
