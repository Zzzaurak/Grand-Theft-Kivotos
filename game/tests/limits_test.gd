extends "res://tests/Harness.gd"
## Drive the normal physics controller into closed, open and ordinary surfaces.
var failures := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		printerr("FAIL ",what)
		failures += 1

func key(code: int, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func move(code: int, frames: int) -> void:
	key(code,true)
	for i in frames:
		if not Input.is_physical_key_pressed(code):
			key(code,true)
		await physics_frame
	key(code,false)

func press_limit(car: bool) -> void:
	await mount("m01")
	world.crew.reset_position(Vector3(0,.06,-36))
	world.yaw = 0
	if car:
		world.rides.call_ride("car")
		await physics_frame
		await physics_frame
	for frame in 16:
		await physics_frame
	check(world.toast!=World.LIMIT_TEXT,"no proximity popup")
	await move(KEY_W,68 if car else 153)
	check(world.toast=="前面的路，以后再探索吧" and world.toast_time>0,"exact text on contact")
	check(world.crew.body.position.z> -46,"stop at map edge")
	await snap("limit_car" if car else "limit_walk",6)
	await move(KEY_W,196)
	check(world.toast_time<=0,"no repeat while pushing")
	await move(KEY_S,42)
	await move(KEY_W,125)
	check(world.toast==World.LIMIT_TEXT and world.toast_time>0,"can re-arm after backing away")

func run():
	if not headless:
		hud = preload("res://src/ui/Hud.gd").new()
		hud.app = self
		root.add_child(hud)
	await press_limit(false)
	await press_limit(true)
	await mount("m01")
	world.crew.reset_position(Vector3(16,.06,4))
	world.yaw = PI
	await move(KEY_W,104)
	check(world.crew.body.is_on_wall() and world.toast!=World.LIMIT_TEXT,"shop wall is not a border")
	session.board.access.districts = ["sunny"]
	await mount("sunny")
	world.crew.reset_position(Vector3(0,.06,-49))
	await move(KEY_W,117)
	check(world.toast==World.LIMIT_TEXT and world.crew.body.is_on_wall(),"locked bridge")
	await snap("limit_gate",4)
	session.board.access.districts = District.ZONES.duplicate()
	await move(KEY_W,177)
	check((world.toast!=World.LIMIT_TEXT or world.toast_time<=0) and world.crew.body.position.z< -64,"no message after unlocking")
	if hud:
		hud.free()
	world.free()
	await process_frame
	if not failures:
		print("PASS map boundary on foot and by car, suppression, re-entry, shop and locked/open bridge")
	quit(1 if failures else 0)
