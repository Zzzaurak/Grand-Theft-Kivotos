extends RefCounted
## World-space stops for the open chapters. All positions are resolved against
## authored addresses, never the district the player happens to be visiting.
const Models := preload("res://src/world/Models.gd")

static func place(m) -> bool:
	var bay = m.world.zone.bay
	if not bay:
		return false
	var sites: Dictionary = bay.sites
	match [m.key,m.step]:
		["m16","reach"]:
			m.show_task("抵达零号机房","沿废墟北路下坡，驶入应急灯下的广场")
			m.pin(sites.vault.at,"零号机房",m.TEAL,2.5)
		["m17","collect"]:
			m.show_task("沿北路找回分镜","收集三张画稿，顺序自由。可按 {garage} 叫车",3)
			var pages := [m.point([0,-16]),m.point([-3,-36]),sites.vault.at+Vector3.BACK*8]
			for i in pages.size():
				_card(m,pages[i],"分镜 0"+str(i+1),[0,1,3][i])
		["m18","relay"]:
			m.show_task("把频道接回晴空","按序接通三站  ·  {garage} 叫车  {map_alt} 查看路线",3)
			_station(m,sites.relay.at,"潮汐中继塔",1)
			_station(m,sites.orbit.at,"星轨天文台",2)
			_station(m,bay.address("sunny",[0,1]),"晴空十字街",3)
		["m21","collect"]:
			m.show_task("找回五张姓名贴","废墟三张、圣三一两张。可自由选择顺序",5)
			var spots := [m.point([-3,4]),m.point([0,20]),m.point([-3,36]),
				bay.address("trinity",[1,-24]),bay.address("trinity",[22,0])]
			for i in spots.size():
				_card(m,spots[i],Models.NAMES[i]+"的姓名贴",i)
		["m21","relay"]:
			m.show_task("确认三线坐标","依次到各站按 {use}  ·  {map_alt} 查看路线",3)
			_station(m,sites.garden.at,"前线 · 风琴花园",1)
			_station(m,bay.address("eridu",[0,24]),"高台 · 废墟南街",2)
			_station(m,sites.vault.at,"机房 · 归队",3)
		["b02","tag"]:
			m.show_task("画下三种夕阳","在三处标记按 {use} 作画。路线自由，按 {garage} 叫车",3)
			for stop in [[sites.garden.at,"花园的薄荷绿","70efbd"],[bay.address("sunny",[0,-2]),"街角的青柠绿","bded52"],
					[sites.dunes.at,"沙洲的海水绿","51e0db"]]:
				m.pin(stop[0],stop[1],Color(stop[2]),1.72)
		_:
			return false
	return true

static func _station(m, at: Vector3, title: String, order: int) -> void:
	var pin: Dictionary = m.pin(at,str(order)+"  "+title,m.TEAL,1.95)
	# Put the receiver to the side of the pad so drivers can stop on it.
	var bay = m.world.zone.bay
	var code: String = bay.site_at(at)
	var station := Node3D.new()
	pin.node.add_child(station)
	if code:
		var direction: Vector3 = bay.sites[code].axis
		station.rotation.y = atan2(-direction.x,-direction.z)
	station.position = station.basis.x*(3.25 if code else 4.08)
	var receiver := Models.prop("my_gamedevdept_01_monitor_02",1.89,false)
	station.add_child(receiver)
	receiver.position.y = .46
	receiver.rotation.y = PI*.5
	Models.box(station,Vector3.UP*.21,Vector3(2.3,.42,1.55),Color("273951"))
	Models.box(station,Vector3.UP*.43,Vector3(2.34,.06,1.57),m.TEAL,true)
	Models.box(station,Vector3(0,2.76,-.12),Vector3(2.46,.77,.19),Color("172c50"))
	var badge := Label3D.new()
	badge.font = preload("res://assets/fonts/KivotosUI-Black.otf")
	badge.font_size = 58
	badge.pixel_size = .007
	badge.text = "LINK  0"+str(order)
	badge.modulate = m.TEAL
	badge.position = Vector3(-.3,2.76,0)
	station.add_child(badge)
	for i in 3:
		var bar := Models.box(station,Vector3(.6+i*.16,2.61+i*.076,0),Vector3(.091,.16+i*.15,.076),m.TEAL,true)
		var lights := bar.create_tween().set_loops()
		lights.tween_interval(.12*i+.16)
		lights.tween_property(bar,"scale:y",.28,.38)
		lights.tween_property(bar,"scale:y",1.0,.38)

static func _card(m, pos: Vector3, label: String, hero: int) -> void:
	var pin: Dictionary = m.pin(pos,label,Models.PALETTE[hero],1.52)
	var sheet := Node3D.new()
	pin.node.add_child(sheet)
	sheet.position.y = 1.16
	var art := Sprite3D.new()
	art.texture = load("res://assets/portraits/"+Models.CREW[hero]+".png")
	art.pixel_size = .93/float(art.texture.get_width())
	art.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	art.shaded = false
	sheet.add_child(art)
	var badge := Label3D.new()
	badge.font = preload("res://assets/fonts/KivotosUI-Black.otf")
	badge.text = label
	badge.font_size = 42
	badge.pixel_size = .005
	badge.outline_size = 13
	badge.outline_modulate = Color("12284d")
	badge.modulate = Models.PALETTE[hero].lightened(.35)
	badge.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	badge.position.y = -.61
	sheet.add_child(badge)
	var bob := sheet.create_tween().set_loops()
	bob.tween_property(sheet,"position:y",1.32,.78).set_trans(Tween.TRANS_SINE)
	bob.tween_property(sheet,"position:y",1.16,.78).set_trans(Tween.TRANS_SINE)

static func paint(world, pin: Dictionary) -> void:
	# A small, signed pixel mural stays at each completed B02 stop while
	# the player explores the other districts. No physics or save mutation.
	var rows := [
		"...#........#...", "...##......##...", "...#+######+#...",
		"..#++++++++++#..", ".#++@@@@@@@@++#.", ".#+@@##@@##@@+#.",
		".#+@@##@@##@@+#.", ".#+@**@@@@**@+#.", "..#+@@@##@@@+#..",
		"...#++++++++#...", "....########....", "...........#.#..", "...........#.#.."
	]
	var colors := {"#":Color("1a2b53"),"+":pin.color,"@":Color("fffce1"),"*":Color("ff7f99")}
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in rows.size():
		for x in rows[y].length():
			var key: String = rows[y][x]
			if key==".":
				continue
			mesh.surface_set_color(colors[key])
			for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
				var p: Vector2 = (Vector2(x-8,y-6)+corner)*.24
				mesh.surface_add_vertex(Vector3(p.x,-p.y,0))
	mesh.surface_end()
	# Project the mural just beyond the interaction pad so it remains
	# readable when stopping in a car as well as when standing on foot.
	var sight := Vector3.FORWARD.rotated(Vector3.UP,world.yaw)
	var mural := Models.shape(world,mesh,pin.at+sight*3.8+Vector3.UP*2.08,Color.WHITE)
	mural.rotation.y = world.yaw
	mural.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	mural.material_override.vertex_color_use_as_albedo = true
	mural.scale *= .1
	mural.create_tween().tween_property(mural,"scale",Vector3.ONE,.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
