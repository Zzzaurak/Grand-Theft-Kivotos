extends "res://tests/Harness.gd"

func run():
	await mount("abydos")
	for kind in ["bike","car","van"]:
		world.rides.call_ride(kind)
		world.zoom = 3.11
		for i in 5:
			world.crew.select(i)
			world.yaw = [1.57,.82,2.7,-.65,0][i]
			await snap(kind+str(i),17)
		world.rides.leave()
	await snap("walk",9)
	await mount("cycle")
	world.rides.call_ride("bike")
	await snap("rival",65)
	world.free()
	await process_frame
	print("PASS Riders")
	quit(0)
