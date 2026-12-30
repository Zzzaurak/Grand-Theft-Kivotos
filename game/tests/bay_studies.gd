extends "res://tests/Harness.gd"
## Fixed local lenses. Run the same file against both revisions. ShotBook
## edits do not move the camera, the sun or a passenger between the pairs.
const Tour = preload("res://src/cinema/CityTour.gd")
const DISTRICTS := {
	"street":[Vector3(-2.1,1.72,17),Vector3(3.5,5,-5),60,1],
	"shop":[Vector3(-2,1.7,7.8),Vector3(-14,3,21),58,0],
	"bay":[Vector3(-192,325,483),Vector3(0,2,62),55,1],
	"port":[Vector3(-84,-3.2,104),Vector3(-12,10,136),58,2],
	"trinity":[Vector3(251.2,7,12.7),Vector3(223,19,-21),58,2],
	"mid":[Vector3(58,66,122),Vector3(-6,18,-10),50,1],
}
# Position, target, vertical field of view, hour, motion clock (seconds).
# Keep absolute coordinates here. The reference revision predates the
# cloud lookout. Two plates share a sun and camera but are 30 s apart.
const CLOUDS := {
	"updraft":[Vector3(-112,106,168),Vector3(177.251,212.666,88.414),65.,7.8,28.],
	"crosswind":[Vector3(-75,192,268),Vector3(120,42,-192),52.,11.2,26.],
	"sunbreak":[Vector3(-112,106,168),Vector3(-112,313,-132),65.,12.,28.],
	"baylight":[Vector3(-55,67,270),Vector3(-116,160,-330),56.5,13.2,1.],
	"eastward":[Vector3(-55,67,270),Vector3(-116,160,-330),56.5,13.2,31.],
	"afterglow":[Vector3(-112,106,168),Vector3(-411.88,148,159.513),65.,17.8,28.]
}
const DETAILS := {
	"mint":[Vector3(-15.93,1.23,-30.94),Vector3(-15.805,.96,-26.95),39.,9.3040512,24.],
	"gardens":[Vector3(86,26,123),Vector3(73,1,27),49.,10.,32.],
	"vault":[Vector3(-21.901,-4.91,244.69),Vector3(-23.577,-4.878,239.77),38.,17.155,56.3],
	"wind":[Vector3(-78.66,-4.607,129.7),Vector3(-104.18,-1.94,124.06),43.,17.622,57.224],
	"festival":[Vector3(-381.96,-1.98,4.86),Vector3(-383.28,-2.11,10.31),44.,20.58,73.2],
	"bloom":[Vector3(-181.784,119.377,217.66),Vector3(32.264,97.055,-100.036),53.,23.61,113.18]
}

func _take(id: String, lens: Camera3D) -> void:
	for i in 9:
		await process_frame
		RenderingServer.force_draw(false,1./30.)
	var photo := root.get_texture().get_image()
	if not photo or photo.get_size()!=Vector2i(1440,810) or photo.save_png(dest+"/"+id+".png")!=OK:
		printerr("FAIL plate ",id)
		failure=id
		return
	print("PLATE ",id," ",photo.get_size()," ",lens.transform," ",lens.fov)

func run():
	if headless:
		quit(2)
		return
	await mount("sunny")
	world.set_physics_process(false)
	world.camera.far=2000
	for id in DISTRICTS:
		var data: Array=DISTRICTS[id]
		world.camera.look_at_from_position(data[0],data[1])
		world.camera.fov=data[2]
		world.sky.set_period(data[3])
		for tile in world.zone.bay.tiles.values():
			tile.visible=true
		await _take(id,world.camera)
	world.free()
	world=null
	await process_frame
	seed(68)
	var city := Tour.new()
	city.manual=true
	root.add_child(city)
	city.start_movie()
	var lenses := DETAILS.merged(CLOUDS)
	for id in lenses:
		var row: Array=lenses[id]
		if city.air.blocked(row[0]):
			printerr("FAIL occupied ",id)
			failure=id
		city._point(row[0],row[1],row[2])
		city.set_hour(row[3])
		city.elapsed=row[4]
		city.present()
		await _take(id,city.lens)
	city.free()
	await process_frame
	if failure.is_empty(): print("PASS ",DISTRICTS.size()+lenses.size()," paired lenses")
	quit(0 if failure.is_empty() else 1)
