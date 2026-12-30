extends "res://tests/Harness.gd"
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		printerr("FAIL ",message)
		failures += 1

func wait_ticks(count: int) -> void:
	for i in count:
		await physics_frame

func run():
	hud = preload("res://src/ui/Hud.gd").new()
	hud.app = self
	root.add_child(hud)
	await mount("sunny")
	check(hud.expanded,"show initial control guide")
	await wait_ticks(242)
	check(hud.reveal>0 and hud.reveal<1,"smooth exit")
	await snap("hud_calm",34)
	check(not hud.expanded and hud.reveal==0,"hide at peace by default")
	world.press(-MOUSE_BUTTON_RIGHT,true)
	await wait_ticks(9)
	check(hud.reveal==1,"aim restores HUD")
	world.press(-MOUSE_BUTTON_RIGHT,false)
	await wait_ticks(90)
	check(hud.reveal==1,"post-aim cooldown")
	await wait_ticks(195)
	check(hud.reveal==0,"calm again")
	for code in [KEY_B,KEY_G,KEY_R,KEY_X,KEY_J,-MOUSE_BUTTON_LEFT]:
		world.press(code,true)
		world.press(code,false)
		check(world.hud_time>=3.99 and hud.needs_controls(world),"action "+str(code))
		world.hud_time = 0
	await mount("abydos")
	world.hud_time = 0
	await wait_ticks(40)
	check(not hud.expanded,"district calm")
	world.rides.call_ride("car")
	await snap("hud_driving",12)
	check(hud.reveal==1,"ride via garage")
	world.rides.leave()
	world.patrol.set_level(1)
	await wait_ticks(12)
	check(hud.reveal==1,"wanted")
	world.patrol.set_level(0)
	await wait_ticks(41)
	check(hud.reveal==0,"safe")
	world.patrol.incident(world.crew.body.position)
	await wait_ticks(10)
	check(hud.reveal==1,"upload warning")
	world.patrol.cancel_upload()
	options.dynamicHud = false
	await snap("hud_full",47)
	check(hud.reveal==1,"opt out")
	options.dynamicHud = true
	await wait_ticks(42)
	check(hud.reveal==0,"opt back in")
	await mount("m03")
	world.hud_time = 0
	await snap("hud_mission",43)
	check(hud.reveal==1,"mission UI never hidden")
	hud.free()
	world.free()
	await process_frame
	if not failures:
		print("PASS HUD easing, quiet roam, aim, attacks, gifts, reload, EX, garage, upload, pursuit, mission and opt out")
	quit(1 if failures else 0)
