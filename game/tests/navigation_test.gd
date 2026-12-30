extends "res://tests/Harness.gd"

const Hud = preload("res://src/ui/Hud.gd")
const Paper = preload("res://src/ui/Paper.gd")
const Map = preload("res://src/ui/Cartography.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ",label)

func run():
	await mount("sunny")
	hud = Hud.new()
	hud.app = self
	hud.w = world
	root.add_child(hud)
	var middle: Vector2 = hud.middle_point
	for i in 32:
		var yaw := TAU*i/32
		var ahead := Vector3.FORWARD.rotated(Vector3.UP,yaw)
		check(Hud.bearing(ahead,yaw).is_equal_approx(Vector2.UP),"forward in camera space")
		check(Hud.bearing(-ahead,yaw).is_equal_approx(Vector2.DOWN),"behind camera")
		check(Hud.bearing(Vector3.RIGHT.rotated(Vector3.UP,yaw),yaw).is_equal_approx(Vector2.RIGHT),"camera right")
		for bounds in [[-64.,64.,-64.,64.],[-31.,31.,-68.,20.],[-14.,14.,-397.,34.]]:
			var canvas := Rect2(0,0,180,180)
			var expected := Map.point(ahead,bounds,canvas)-Map.point(Vector3.ZERO,bounds,canvas)
			var angle := Map.heading_angle(yaw,bounds,canvas)
			check(Vector2.from_angle(angle).dot(expected.normalized())>.9999,"map projection")
		var dir := Vector2.from_angle(yaw)
		for radius in [7.,11.,17.]:
			var points := Paper.arrow_shape(middle,radius,yaw)
			check(points.size()>=7 and Geometry2D.triangulate_polygon(points).size()==3*(points.size()-2),"solid shaft and wings")
			check((points[0]-middle).normalized().dot(dir)>.9999,"arrow points forward")
			check(Geometry2D.is_point_in_polygon(middle-dir*radius*.83,points),"shaft visible")
			check(not Geometry2D.is_point_in_polygon(middle-dir*radius*.83+dir.orthogonal()*radius*.58,points),"slim tail")
		var with_hint: Vector2 = hud.navigation_position(dir,true)
		check(with_hint.y+54<535 and middle.direction_to(with_hint).dot(dir)>.9999,"clear interaction hint")
		for speaking in [false,true]:
			world.radio = ["Midori","右转！"] if speaking else []
			world.radio_time = 5.0 if speaking else 0.0
			var at: Vector2 = hud.navigation_position(dir)
			check(middle.direction_to(at).dot(dir)>.9999,"goal bearing survives safe area")
			check(not hud._over_radio(Rect2(at-Vector2(46,26),Vector2(92,83))),"distance label clear of dialogue")
	check(Hud.bearing(Vector3.UP,0)==Vector2.UP and Hud.bearing(Vector3.DOWN,0)==Vector2.DOWN,"vertical direction")
	if not headless:
		world.yaw = 0.0
		world.landmark = world.crew.body.position+Vector3(29,0,23)
		world.say(["Midori","路口右后方有个标记，照着箭头走！"])
		await snap("navigation",20)
		world.landmark = world.crew.body.position+Vector3.BACK*24
		await snap("navigation_south",12)
		world.landmark = world.crew.body.position+Vector3(-36,0,-22)
		world.radio_time = 0
		await snap("navigation_nw",15)
	hud.free()
	world.free()
	await process_frame
	if not failures:
		print("PASS  shaft and arrowhead at 32 angles, camera bearings, map projection, radio and distance clearance")
	quit(0 if not failures else 1)
