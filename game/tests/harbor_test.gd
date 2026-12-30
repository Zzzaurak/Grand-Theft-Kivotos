extends "res://tests/Harness.gd"
## Exercise the authored fairways against both the survey and the generated
## shoreline. A real renderer additionally checks the reflected camera's rays.
const Harbor := preload("res://src/world/Harbor.gd")
const SkyRig := preload("res://src/world/Sky.gd")
const Atlas := preload("res://src/world/Bay.gd")
var failures := 0
var ray_count := 0

func check(ok: bool, context: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL harbor ",context)

func fairways(sea: Harbor) -> void:
	var coast := Harbor.SHORE.get_image()
	check(coast and not coast.is_empty(),"coast distance field")
	check(Harbor.SLOPES.get_image().has_mipmaps(),"wind brush mipmaps")
	if not coast or coast.is_empty():
		return
	var roads := PackedVector3Array()
	for link in Atlas.atlas.links+Atlas.atlas.sites.values():
		for point in link.samples:
			roads.push_back(Vector3(point[0],point[5],point[2]))
	var min_shore := INF
	var min_road := INF
	var min_boat := INF
	for i in Harbor.FLEET.size():
		var row: Array = Harbor.FLEET[i]
		var radius: float = 12. if row[4]==Harbor.Solstice.TYPE else maxf(row[5].z*9.2,row[5].x*3.2)
		var period := TAU/absf(row[3])
		var start := sea.boat_pose(i,0.).origin
		var wrap := sea.boat_pose(i,period).origin
		check(Vector2(start.x,start.z).distance_to(Vector2(wrap.x,wrap.z))<.002,"closed course "+row[6])
		for sample in 180:
			var t := period*sample/180.
			var pose := sea.boat_pose(i,t)
			var current := pose.origin+sea.anchor
			var motion := sea.boat_pose(i,t+.025).origin-pose.origin
			check(pose.basis.z.dot(motion.normalized())>.98 and absf(current.y-Atlas.atlas.sea)<.068,
				"heading and waterline "+row[6])
			var xz := Vector2(current.x,current.z)
			var uv := (xz/1200.+Vector2(.5,.5))*Vector2(coast.get_size())
			min_shore = minf(min_shore,(coast.get_pixelv(Vector2i(uv)).r-.5)*48.-radius)
			for point: Vector3 in roads:
				var d := xz.distance_to(Vector2(point.x,point.z))-point.y-radius
				min_road = minf(min_road,d)
			for j in i:
				var other := sea.boat_pose(j,t).origin+sea.anchor
				var d: float = xz.distance_to(Vector2(other.x,other.z))-radius-9.2*Harbor.FLEET[j][5].z
				min_boat = minf(min_boat,d)
	check(min_shore>1. and min_road>1. and min_boat>1.,"channel clearance")
	print("INFO minimum hull clearance %.2fm from shore, %.2fm from roads, %.2fm from traffic" % [min_shore,min_road,min_boat])

func reflected_rays(sea: Harbor, eye: Camera3D) -> void:
	var reflected := sea.mirror.lens
	var screen := eye.get_viewport().get_visible_rect().size
	var buffer := Vector2(sea.mirror.viewport.size)
	check(reflected.get_viewport()==sea.mirror.viewport and eye.is_current(),"main lens untouched")
	check(reflected.cull_mask&Harbor.PlanarLens.WATER_LAYER==0,"no recursive sea")
	check(is_equal_approx(reflected.global_position.y+eye.global_position.y,2.*sea.sea),"mirrored altitude")
	check(reflected.environment.sky==eye.environment.sky,"shared weather")
	for x in [.15,.5,.85]:
		for y in [.12,.5,.8,.96]:
			var uv := Vector2(x,y)
			var ray := eye.project_ray_normal(uv*screen)
			if ray.y>=-.03:
				continue
			var origin := eye.project_ray_origin(uv*screen)
			var hit := origin+ray*((sea.sea-origin.y)/ray.y)
			var beacon := hit+ray.bounce(Vector3.UP)*42.
			var projected := reflected.unproject_position(beacon)/buffer
			var expected := Vector2(.5,.5)+(uv-Vector2(.5,.5))*Vector2(1.,-1.)/Harbor.PlanarLens.OVERSCAN
			check((projected-expected).length()<.002,"reflected ray %s vs %s"%[projected,expected])
			ray_count += 1

func lenses(scene: District, eye: Camera3D, sky: SkyRig) -> void:
	var sea := scene.harbor
	var pigment := []
	var moving := []
	var frames := []
	for i in 6:
		var hour: float = [5.65,12.3,18.18,19.45,22.7,0.][i]
		sky.set_hour(hour)
		sky.set_wind(16.)
		eye.keep_aspect = Camera3D.KEEP_WIDTH if i==4 else Camera3D.KEEP_HEIGHT
		eye.fov = [34.,54.,77.,97.,62.,43.][i]
		var height: float = [.35,3.26,37.,11.,4.,6.][i]
		eye.look_at_from_position(Vector3(125.,sea.sea+height,-127.),Vector3(68.,sea.sea+1.,-153.))
		eye.rotate_object_local(Vector3.BACK,[.0,.27,-.43,1.17,-1.24,.03][i])
		sky.set_detail(i%2==0)
		if headless:
			sea.animate(16.,sky,eye)
		else:
			scene.present(16.,sky,eye)
		pigment.append(sea.paint.get_shader_parameter("water_deep"))
		check(sea.paint.get_shader_parameter("water_clock")==16. and is_equal_approx(sea.surface.position.y,sea.sea),"frozen surface")
		check(sea.paint.get_shader_parameter("solar").is_equal_approx(sky.sun_dir),"direction of glitter")
		for j in sea.boats.size():
			check(sea.boats[j].transform.is_equal_approx(sea.boat_pose(j,16.)),"pose on pause")
		var twin := sea.boat_pose(7,16.)
		check(sea.camera_blocked(twin*Vector3(Harbor.Solstice.TRACK,.42,1.)),"catamaran float")
		check(not sea.camera_blocked(twin*Vector3(0,.45,1.)),"space between two floats")
		check(sea.follow_frame(7).y>1.,"wide ferry tracking arm")
		if headless:
			check(not sea.mirror and sea.passengers.is_empty(),"no headless viewports or characters")
			continue
		check(sea.passengers.size()==5,"pilot and passengers")
		for j in sea.passengers.size():
			var player: AnimationPlayer = sea.passengers[j][0]
			if i==0:
				moving.append(player.current_animation_position)
			check(player.current_animation_position==moving[j],"passenger pose on pause")
		check(sea.mirror!=null,"visible ocean reflection")
		if not sea.mirror:
			continue
		await process_frame
		await RenderingServer.frame_post_draw
		reflected_rays(sea,eye)
		var image := sea.mirror.viewport.get_texture().get_image()
		check(image and not image.is_empty(),"reflection render target")
		if image:
			frames.append(image.get_pixelv(image.get_size()/2))
		if i<4:
			root.get_texture().get_image().save_png(dest+"/harbor_%d.png"%i)
	check(pigment.all(func(c):return pigment.count(c)==1),"different pigments across the day")
	if not headless:
		check(ray_count>=28 and frames.size()==6 and frames.count(frames.front())<3,"moving reflected city")
		print("INFO verified ",ray_count," projected rays across 6 translated, rolled and zoomed lenses")
		await review(scene,eye,sky)
		check(sea.passengers[0][0].current_animation_position!=moving[0],"passenger playback resumes")

func review(scene: District,eye: Camera3D,sky: SkyRig) -> void:
	var sea := scene.harbor
	var viewport := sea.mirror.viewport
	var ship := sea.boat_pose(7,16.)
	eye.look_at_from_position(ship*Vector3(-17.,8.,21.),ship.origin+Vector3.UP*2.8)
	eye.fov = 49.
	for mode_row in [[true,12.4,"glass"],[false,12.4,"medium"],[false,20.5,"dusk"],[true,20.5,"lights"]]:
		sky.set_hour(mode_row[1])
		sky.set_detail(mode_row[0])
		scene.present(16.,sky,eye)
		check(viewport.render_target_update_mode==SubViewport.UPDATE_ONCE,"wake paused lens")
		check(viewport.size.x==(768 if sky.high else 416),"mirror quality switch")
		for i in 6:
			await process_frame
			scene.present(16.,sky,eye)
		check(viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"retain frozen reflection")
		check(sea.boats[7].transform.is_equal_approx(ship),"time scrub preserves ferry")
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(dest+"/solstice_"+mode_row[2]+".jpg",.984)
	# A camera move alone must refresh the reflection, even with both
	# daylight and the animation clock held fixed.
	eye.look_at_from_position(ship*Vector3(-.7,.97,16.5),ship*Vector3(0.,1.86,.0))
	scene.present(16.,sky,eye)
	check(viewport.render_target_update_mode==SubViewport.UPDATE_ONCE,"paused manual lens")
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(dest+"/solstice_bow.jpg",.984)
	scene.present(17.,sky,eye)
	check(viewport.render_target_update_mode==SubViewport.UPDATE_ONCE,"wake lens on playback")

# A GPU run uses the complete city for the reflected skyline. For environment
# and fairway assertions only the actual district origin and harbor are needed.
func basin(area: String, connected: bool, scenic := false) -> District:
	var tile := District.new()
	root.add_child(tile)
	tile.scenic = scenic
	if scenic and not headless:
		tile.build(area,[],District.ZONES)
		return tile
	tile.add_child(tile.static_body)
	tile.id = area
	if connected:
		tile.bay = Atlas.new()
		tile.bay.anchor = Atlas._xyz(Atlas.atlas.centers[area])
		tile.origin = tile.bay.anchor
	tile.harbor = Harbor.new()
	tile.add_child(tile.harbor)
	tile.harbor.setup(tile)
	return tile

func run():
	var scene := basin("sunny",true,true)
	var sea := scene.harbor
	check(sea.estuary and sea.boats.size()==8,"eight moving vessels")
	var initial := sea.boat_pose(0,17.).origin
	fairways(sea)
	for design in 5:
		var meshes := Harbor.Solstice.model() if design==Harbor.Solstice.TYPE else Harbor.Craft.costume(design)
		check(meshes.Body.get_aabb().size.z>16. and meshes.Glass.get_aabb().size.y>.64,"hull and cabin %d"%design)
	var sky := SkyRig.new()
	var eye := Camera3D.new()
	scene.add_child(eye)
	eye.current = true
	eye.far = 1420.
	sky.setup(scene,eye,1)
	sky.set_origin(scene.origin)
	await lenses(scene,eye,sky)
	scene.free()
	await process_frame
	for area in ["millennium","sunny","liner","bridge"]:
		var tile := basin(area,area=="millennium")
		var water := tile.harbor
		if area=="millennium":
			var reanchored := water.boat_pose(0,17.).origin+tile.origin
			check(initial.distance_to(reanchored)<.002,"same wake after changing district anchor")
		else:
			check(water.boats.is_empty() and water.passengers.is_empty(),"no duplicate scenic actors in "+area)
		if area in ["liner","bridge"]:
			check(not water.estuary and water.sea==(-7.5 if area=="bridge" else -1.24),area+" waterline")
		tile.free()
		await process_frame
	if failures==0:
		print("PASS harbor, five vessel designs, eight fairways, pause, waterlines and reflection rig")
	quit(1 if failures else 0)
