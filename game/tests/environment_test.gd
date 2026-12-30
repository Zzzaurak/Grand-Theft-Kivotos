extends "res://tests/Harness.gd"

const SkyRig = preload("res://src/world/Sky.gd")
const Surfaces = preload("res://src/world/Surfaces.gd")
var failures := 0
var profiles := {}

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",message)

func inspect(city: Node3D) -> void:
	for mesh in city.find_children("*","MeshInstance3D",true,false):
		check(not "skyline" in mesh.name.to_lower(),"old skyline in "+str(mesh.name))
		for index in mesh.mesh.get_surface_count():
			var mat: Material = mesh.get_active_material(index)
			if mat is ShaderMaterial and mat.shader==Surfaces.SHADER:
				var kind := mat.resource_name.trim_prefix("Surface_")
				if profiles.has(kind):
					continue
				profiles[kind] = true
				check(mat.get_shader_parameter("cloud_deck")==SkyRig.CLOUDS,"cloud lighting on "+kind)
				for layer in ["albedo","normal","roughness"]:
					var tex: Texture2D = mat.get_shader_parameter(layer+"_map")
					check(tex and tex.get_width()==1024 and tex.get_height()==1024 and
							tex.resource_path.ends_with("/"+kind+"/"+layer+".jpg"),kind+" "+layer)
					if not headless:
						check(tex.get_image().has_mipmaps(),"mipmaps "+tex.resource_path)

func check_cycle(sky) -> void:
	var mat: ShaderMaterial = sky.env.sky.sky_material
	for name in ["cumulus","weather","loft","cloud_deck"]:
		var texture: Texture2D = mat.get_shader_parameter(name)
		check(texture!=null and texture.get_width()>=1024,"sky field "+name)
		if not headless:
			check(texture.get_image().has_mipmaps(),"filtered sky field "+name)
	sky.set_hour(-.25)
	check(is_equal_approx(sky.get_hour(),23.75),"wrap before midnight")
	sky.set_hour(24.25)
	check(is_equal_approx(sky.get_hour(),.25),"wrap after midnight")
	var fixed: float = sky.get_hour()
	sky.set_wind(17.)
	sky.drift(2.)
	check(is_equal_approx(sky.get_hour(),fixed) and is_equal_approx(mat.get_shader_parameter("wind"),19.),
			"moving weather with fixed hour")
	sky.advance(0.)
	sky.drift(0.)
	check(sky.wind==19. and sky.get_hour()==fixed,"pause the weather and the sun")
	sky.advance(sky.DAY_SECONDS)
	check(is_equal_approx(sky.get_hour(),fixed),"one complete day")
	var witness := []
	for hour in [5.7,12.,18.2,19.3,23.]:
		sky.set_hour(hour)
		witness.append(sky.zenith_color)
		check(sky.zenith_color!=sky.horizon_color,"coloured atmosphere "+str(hour))
		check(sky.light.light_color.is_equal_approx(sky.sun_color),"key light agrees with sky")
		check(sky.sun_dir.is_normalized() and sky.sun_dir.is_equal_approx(-sky.moon_dir),"solar orbit")
	check(witness.all(func(value):return witness.count(value)==1),"five distinct cinematic colour keys")
	sky.set_hour(19.3)
	check(sky.night>.55 and sky.night<1.0,"windows during blue hour")
	# Sample the whole cycle through midnight. Crossing panorama and lamp
	# cues must not change the direction or colours in a single hard step.
	sky.set_hour(0.)
	var east: Vector3 = sky.sun_dir
	var lamps: float = sky.night
	var haze: Color = sky.env.fog_light_color
	for minute in range(1,1441):
		sky.set_hour(float(minute)/60.)
		var tint: Color = sky.env.fog_light_color
		var delta := Vector3(haze.r-tint.r,haze.g-tint.g,haze.b-tint.b)
		check(east.distance_to(sky.sun_dir)<.01 and absf(lamps-sky.night)<.034 and delta.length()<.07,
				"light continuity at minute "+str(minute))
		east = sky.sun_dir
		lamps = sky.night
		haze = tint
	sky.set_wind(0.)
	sky.set_period(0)

func check_clouds(sky) -> void:
	var deck: Texture2D = sky.sky.get_shader_parameter("cloud_deck")
	check(deck==SkyRig.CLOUDS,"sky and architecture use the same cloud deck")
	check(deck==world.zone.harbor.paint.get_shader_parameter("cloud_deck"),"water receives cloud shadows")
	check(deck==world.zone.breeze._silk.get_shader_parameter("cloud_deck"),"dirigible receives cloud shadows")
	var stamp: float = sky.wind
	sky.set_hour(12.)
	check(sky.wind==stamp,"scrubbing sunlight does not scrub cloud motion")
	if headless:
		return
	var viewport := SubViewport.new()
	viewport.size=Vector2i(256,128)
	viewport.disable_3d=true
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var chart := ColorRect.new()
	chart.size=Vector2(viewport.size)
	var ink := ShaderMaterial.new()
	ink.shader=preload("res://tests/cloud_probe.gdshader")
	ink.set_shader_parameter("noon",sky.sun_dir)
	SkyRig.bind_clouds(ink)
	chart.material=ink
	viewport.add_child(chart)
	for j in 3:
		await RenderingServer.frame_post_draw
	var pixels := viewport.get_texture().get_image()
	var changed := 0.
	var carried := 0.
	var shaft := 0.
	var midnight := 0.
	for y in 64:
		for x in 256:
			var c := pixels.get_pixel(x,y)
			changed+=absf(c.r-c.g)
			carried+=absf(c.r-c.b)
			var beam := pixels.get_pixel(x,y+64)
			if absi(x-128)<12:
				shaft=maxf(shaft,beam.r-beam.g)
			midnight=maxf(midnight,beam.b)
	changed/=16384.
	carried/=16384.
	check(changed>.025,"cloud cover travels over fixed roofs")
	check(carried<.003,"the wind carries the shadow without texture swim")
	check(shaft>.05,"the nearer wall stops the shaft before the slit")
	check(midnight<.004,"sun shafts extinguished at midnight")
	print("INFO weather / roof change %.5f / wind residual %.5f / depth contrast %.5f / night %.5f"%[
			changed,carried,shaft,midnight])
	viewport.free()

func check_airway(flock, zone) -> void:
	# The furthest rudder tip is 28.2 m from the envelope centre. A one
	# degree sampling interval leaves at most 2.2 m to the nearest sample.
	# Inflate every high-rise by 32 m, including diagonal waterfront blocks.
	var towers: Array[AABB] = []
	var rows: Array = zone.bay.atlas.parcels+zone.bay.atlas.arcades
	for row in rows:
		if row[1]+row[4]<80.:
			continue
		var width := Vector2(row[3],row[5]).length()
		var base := Vector3(row[0]-width*.5,row[1],row[2]-width*.5)
		towers.append(AABB(base,Vector3(width,row[4],width)).grow(32.))
	for key in zone.bay.tiles:
		var centre: Vector3 = zone.bay.centers[key]+zone.origin
		for row in zone.bay.tiles[key].layout.get("airspace",[]):
			if centre.y+row[1]+row[4]<80.:
				continue
			var base := centre+Vector3(row[0]-.5*row[3],row[1],row[2]-.5*row[5])
			towers.append(AABB(base,Vector3(row[3],row[4],row[5])).grow(32.))
	check(not towers.is_empty(),"tower flight clearance fixture")
	for k in 361:
		var pose: Transform3D = flock.airship_pose(k*TAU/360./flock.CRUISE_RATE)
		check(pose.origin.y>115. and pose.origin.y<141.,"dirigible altitude")
		check(is_equal_approx(pose.basis.determinant(),1.),"dirigible rigid heading")
		check(pose.origin.z>-219.,"dirigible clears the Sanctum")
		for tower in towers:
			check(not tower.has_point(pose.origin),"high-rise clearance "+str(k))

func check_breeze() -> void:
	var zone = world.zone
	var flock = zone.breeze
	var count: int = flock.FLOCK.size()
	check(flock.position.is_equal_approx(-zone.origin),"gull coordinates use the bay origin")
	check(count>=12 and flock.birds.instance_count==count and flock.birds.use_custom_data,"articulated gulls")
	check(flock.blossoms.size()==3,"blossom in Sunny, Trinity and the organ garden")
	for spray in flock.blossoms:
		var district: String = spray.name.trim_prefix("Bloom_")
		if district=="garden":
			check(spray.multimesh.instance_count==14*9,"organ garden blossom rows")
			continue
		var trees: Array = zone.bay.tiles[district].layout.blossoms
		check(trees.size()>0 and spray.multimesh.instance_count%trees.size()==0,"petals registered "+district)
	var saved: Transform3D = flock.bird_pose(0,12.75)
	world.sky.set_hour(12.7)
	flock.animate(12.75,world.sky,world.camera)
	check(not flock.lantern.visible,"sunlight extinguishes the lighthouse")
	var lens: Transform3D = flock.lantern.transform
	world.sky.set_hour(22.)
	flock.animate(12.75,world.sky,world.camera)
	check(flock.lantern.visible and lens==flock.lantern.transform,"retime light while paused")
	var movement: Color = flock._stroke(0,12.75)
	check(movement!=flock._stroke(0,12.97),"wing beat")
	flock.animate(19.22,world.sky,world.camera)
	check(not lens.is_equal_approx(flock.lantern.transform),"rotating lighthouse")
	flock.animate(12.75,world.sky,world.camera)
	check(lens.is_equal_approx(flock.lantern.transform),"lighthouse clock seek")
	var craft: Transform3D = flock.airship_pose(12.75)
	check(flock.airship.transform.is_equal_approx(craft),"dirigible clock seek")
	check(is_equal_approx(flock._silk.get_shader_parameter("flight_clock"),12.75),"engine clock seek")
	for part in [Vector3.ZERO,Vector3(0,-10,8),Vector3(10,-5,-6.84),Vector3(0,9,-23)]:
		check(flock.airship_contains(craft*part-zone.origin),"dirigible volume "+str(part))
	check(not flock.airship_contains(craft*Vector3(9.,0.,0.)-zone.origin),"free flight beside silk")
	check_airway(flock,zone)
	world.sky.set_period(0)
	check(is_equal_approx(flock._buds.get_shader_parameter("air_time"),12.75),"petal clock seek")
	if not headless:
		check(flock.birds.get_instance_transform(0).is_equal_approx(saved),"flock clock seek")
		flock.animate(12.75,world.sky,world.camera)
		check(flock.birds.get_instance_transform(0).is_equal_approx(saved),"flock pause")
	# Check two minutes of each trajectory in the boat's own moving frame.
	for step in 240:
		var seconds := step*.5
		for i in count:
			var pose: Transform3D = flock.bird_pose(i,seconds)
			var ferry := int(flock.FLOCK[i].x)
			if ferry<0:
				check(pose.origin.y>140.,"high flock cleared the rooftops")
				continue
			var point: Vector3 = pose.origin-zone.origin
			check(point.y>zone.harbor.sea+1.,"skimming above water")
			var offset: Vector3 = zone.harbor.boat_pose(ferry,seconds).inverse()*point
			var hull: Vector3 = zone.harbor.FLEET[ferry][5]
			check(absf(offset.x)>3.48*hull.x or absf(offset.z)>9.6*hull.z,"ferry clearance "+str(i))

func run():
	await mount("sunny")
	var sky = world.sky
	var forward := RenderingServer.get_current_rendering_method()=="forward_plus"
	check(sky.env.ssao_enabled==forward and sky.env.tonemap_mode==Environment.TONE_MAPPER_FILMIC,"quality high")
	sky.set_detail(false)
	check(not sky.env.ssao_enabled and not sky.env.glow_enabled,"quality medium")
	sky.set_detail(true)
	check(sky.env.ssao_enabled==forward,"restore high")
	var bay = world.zone.bay
	for tile in bay.tiles.values():
		inspect(tile.city)
		check(tile.city.find_child("Canopy",true,false)!=null,"foliage "+tile.id)
		check(tile.details.get_child_count()>=8,"furniture "+tile.id)
		for model in tile.details.get_children():
			check(model.get_child(0).scene_file_path.begins_with("res://assets/props/"),"official prop "+tile.id)
	world.set_physics_process(false)
	check_cycle(sky)
	await check_clouds(sky)
	check_breeze()
	world.camera.position = Vector3(-2.3,2.67,18)
	world.camera.look_at(Vector3(3,9,-10))
	for i in 4:
		sky.set_period(i)
		var mat: ShaderMaterial = sky.env.sky.sky_material
		check(is_equal_approx(sky.get_hour(),fposmod(6.+6.*i,24.)),"legacy period "+str(i))
		var name: String = sky.SKIES[i]
		var image: Texture2D = mat.get_shader_parameter("first_sky")
		check(image==sky.panoramas[i] and image.resource_path.ends_with("/sky_"+name+".jpg")
			and image.get_width()==2048 and image.get_height()==1024,"sky "+name)
		check(mat.get_shader_parameter("next_sky")==sky.panoramas[(i+1)%4],"next sky "+name)
		await snap("sky_"+name,8)
		sky.advance(sky.DAY_SECONDS/8.)
		check(absf(mat.get_shader_parameter("phase")-.5)<.02,"blend "+name)
	await mount("m10")
	inspect(world.zone.city)
	check(FileAccess.file_exists("res://assets/textures/LICENSE_CC0.md"),"license")
	check(profiles.has_all(Surfaces.PROFILES.keys()),"all PBR families "+str(profiles.keys()))
	world.free()
	await process_frame
	if not failures:
		print("PASS 24-hour orbit, dirigible, lighthouse, skimming gulls, blossom, weather pause, shared low cloud and relief, four panoramas + wraparound, 9 PBR triplets on real meshes, 6 prop sets, SSAO high/medium (Forward+ ",forward,")")
	quit(1 if failures else 0)
