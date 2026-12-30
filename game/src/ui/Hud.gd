extends "res://src/ui/Paper.gd"
const Cartography = preload("res://src/ui/Cartography.gd")
const Ride = preload("res://src/world/Ride.gd")
const BACK := Color("10213cee")
const SHADE := Color("162749cf")
const SEA := Color("62ebfd")
# Includes the presenter tab, portrait, and padding around the subtitle.
const RADIO_SAFE := Rect2(332,565,747,112)
var w
var m
var actor
var screen := Rect2(26,80,1388,578)
var middle_point := Vector2(720,405)
var goal := Vector3.INF
var reveal := 1.0
var progress := 1.0
var expanded := true
var scene_id := 0

func _ready() -> void:
	enabled = false

func needs_controls(city) -> bool:
	if not app.options.get("dynamicHud",true) or not city.zone.bay or city.mission.active:
		return true
	if city.patrol.stars or city.patrol.upload>0 or city.rides.mounted() or city.crew.wheel>=0:
		return true
	if city.hud_time>0 or city.held or city.aiming or city.fight.charging or city.fight.cut_in>0:
		return true
	if city.crew.active.reload_time>0 or city.crew.active.hp<city.crew.active.maximum*.3:
		return true
	for foe in city.patrol.foes:
		if foe.alive() and not foe.puppet and foe.position.distance_squared_to(city.crew.body.position)<32*32:
			return true
	return false

func _process(dt: float) -> void:
	super(dt)
	if not visible or not app or not is_instance_valid(app.world):
		return
	var city = app.world
	expanded = needs_controls(city)
	if scene_id!=city.get_instance_id():
		scene_id = city.get_instance_id()
		progress = 1.0 if expanded else 0.0
	progress = move_toward(progress,1.0 if expanded else 0.0,dt*(12.5 if expanded else 2.55))
	reveal = smoothstep(0,1,progress)

func _draw() -> void:
	if not app or not is_instance_valid(app.world):
		return
	w = app.world
	m = w.mission
	actor = w.crew.active
	goal = w.destination()
	if m.bank and m.bank.opening:
		draw_rect(Rect2(0,0,1440,72),INK)
		draw_rect(Rect2(0,735,1440,75),INK)
		label("F01     /     ABYDOS     +     BLACK  MARKET",58,48,23,TEAL,-1,HORIZONTAL_ALIGNMENT_LEFT,latin)
		middle("金库开启   /   目标钱箱   ×  3",Rect2(0,735,1440,75),26,GOLD,heavy)
		return
	if m.bank and m.bank.posing:
		draw_rect(Rect2(0,0,1440,85),INK)
		draw_rect(Rect2(0,687,1440,123),INK)
		label("F01     /     ABYDOS     +     BLACK  MARKET",58,55,23,TEAL,-1,HORIZONTAL_ALIGNMENT_LEFT,latin)
		slant(Rect2(1016,21,363,44),GOLD,12)
		middle("蒙面泳装团  ·  全员到齐！",Rect2(1028,21,339,44),22,INK,heavy)
		for i in 3:
			var r := Rect2(102+i*419,704,398,65)
			slant(r,[TEAL,GOLD,PINK][i],13)
			middle(["白子  /  骑行教练","浮士德  /  被迫当上首领","芹香  /  坚决反对"][i],r,25,INK,heavy)
		return
	if m.arena.volley:
		_link_banner(m.arena.volley.elapsed)
		return
	var gameplay: bool = w.zone.id!="club"
	if w.flash>0:
		draw_rect(Rect2(0,0,1440,810),Color(PINK,w.flash*.28))
	if w.patrol.stars>0 or w.flash>0:
		var tint := PINK if sin(w.elapsed*6)>0 else SEA
		draw_rect(Rect2(0,0,1440,5),tint)
		draw_rect(Rect2(0,805,1440,5),tint)
	_objects()
	if gameplay and expanded:
		_crosshair()
	if reveal>0:
		draw_set_transform(Vector2(-498*(1-reveal),0))
		_mission()
		draw_set_transform(Vector2(0,227*(1-reveal)))
		_team()
		draw_set_transform(Vector2.ZERO)
	_zone()
	if gameplay:
		var side := lerpf(158,202,reveal)
		Cartography.paint(self,w,Rect2(30,762-side,side,side))
		if reveal>0:
			draw_set_transform(Vector2(0,62*(1-reveal)))
			label(field("{map_alt}    地图"),37,789,17,WHITE,99,HORIZONTAL_ALIGNMENT_LEFT,heavy,5)
			label(app.keys.describe(Keys.GLOBAL,"{help}    操作"),144,789,17,WHITE,108,HORIZONTAL_ALIGNMENT_LEFT,heavy,5)
			draw_set_transform(Vector2(397*(1-reveal),0))
			_action()
			draw_set_transform(Vector2.ZERO)
		if w.patrol.stars or w.patrol.upload>0:
			_alert()
		if w.fm.remaining>0:
			_trending()
	else:
		_home_actions()
	_callouts()
	if w.crew.wheel>=0:
		_wheel()
	if m.photo_time>0:
		draw_rect(Rect2(0,0,1440,810),Color(WHITE,m.photo_time*2.7))
	if w.fight.cut_in>0:
		_cut()
	if w.rides.repair>0:
		_charge(1-w.rides.repair/3.0,"工程部正在喷漆…")
	if actor.reload_time>0 and not w.rides.mounted():
		_charge(1-actor.reload_time/actor.data.reload,"补充中")
	if app.options.get("fps",false):
		label(str(Engine.get_frames_per_second())+" FPS",17,525,16,WHITE,-1,HORIZONTAL_ALIGNMENT_LEFT,latin,4)

func _meter(r: Rect2, portion: float, color: Color, track := FADE) -> void:
	panel(r,track,mini(5,int(r.size.y*.48)))
	if portion>.005:
		panel(Rect2(r.position,Vector2(maxf(3,r.size.x*clampf(portion,0,1)),r.size.y)),color,mini(5,int(r.size.y*.48)))

func _face(index: int, pos: Vector2, width: float, chosen := true) -> void:
	var a = w.crew.members[index]
	var col: Color = Models.PALETTE[index]
	var size := Vector2.ONE*width
	var r := Rect2(pos-size*.5,size)
	panel(r.grow(3 if chosen else 1),WHITE if chosen else BACK,13)
	panel(r,col if a.present else FADE,11)
	if a.present:
		var id: String = a.data.id+(" (Maid)" if a.outfit else "")
		photo(id,r)
	else:
		middle("?",r,28,GRAY,latin)
	if not a.present or a.stunned>0:
		panel(r,Color(INK,.78),10)
		middle(str(ceili(a.stunned)) if a.present else "离线",r,16,PALE)
	elif a.cooldown>0:
		panel(Rect2(r.end-Vector2(29,25),Vector2(31,24)),INK,5)
		middle(str(ceili(a.cooldown)),Rect2(r.end-Vector2(29,25),Vector2(31,24)),15,GOLD,latin)

func _team() -> void:
	var selected: int = w.crew.selected
	for i in 5:
		var chosen := i==selected
		var point := Vector2(548+i*86,737-(9 if chosen else 0))
		var size := 67 if chosen else 56
		var color: Color = Models.PALETTE[i]
		var crew = w.crew.members[i]
		if chosen:
			slant(Rect2(point.x-46,point.y-43,92,94),INK,9)
			slant(Rect2(point.x-42,point.y-39,84,86),color,7)
		_face(i,point,size,chosen)
		var shortcut_name: String = app.keys.name_for(Keys.FIELD,KEY_1+i)
		keycap(shortcut_name,point.x-37,point.y-36,clampi(9+shortcut_name.length()*11,22,69),WHITE if chosen else PALE,21)
		if crew.present:
			panel(Rect2(point.x-32,point.y+32,64,10),INK,4)
			_meter(Rect2(point.x-30,point.y+34,60,6),crew.hp/crew.maximum,TEAL if crew.hp>crew.maximum*.3 else PINK)
		if m.step=="finale" and m.arena.finale.has(i):
			star(point+Vector2(29,-31),15,INK)
			star(point+Vector2(29,-31),11,GOLD)

func _mission() -> void:
	var area := Rect2(31,32,456,122)
	if not m.active:
		area.size.y = 95
		area.size.x = 371
	panel(area,BACK,15)
	slant(Rect2(24,22,139,36),GOLD if m.active else TEAL,9)
	var tag := "行动中" if m.active else ("开发部" if w.zone.id=="club" else "自由漫游")
	if m.active:
		tag = app.catalog.code(m.key)+"    "+str(mini(m.index+1,m.pending.size()))+" / "+str(m.pending.size())
	middle(tag,Rect2(32,22,122,36),18,INK,heavy)
	if m.active:
		label(m.story.title,170,54,18,PALE,295)
		label(m.instruction,50,94,25,WHITE,325 if m.total>0 else 412,HORIZONTAL_ALIGNMENT_LEFT,heavy)
		if m.total>0:
			label(str(m.count)+" / "+str(m.total),389,95,24,GOLD,74,HORIZONTAL_ALIGNMENT_RIGHT,latin)
		label(field(m.detail),50,132,18,PALE,419)
		if m.step=="defend" or m.step=="escort":
			var ratio: float = m.arena.defense if m.step=="defend" else m.course.convoy_health
			_meter(Rect2(50,149,414,7),ratio*.01,TEAL if ratio>30 else PINK)
		if m.step=="stealth":
			_meter(Rect2(50,149,414,7),m.course.exposure,PINK)
		if m.quiet() or m.approach=="diverted":
			slant(Rect2(39,162,240,31),TEAL if m.quiet() else PINK,7)
			middle(field("A 智取   ·   {divert} 改走 B 线") if m.quiet() else "A → B     临场改线",Rect2(49,162,220,31),16,INK if m.quiet() else WHITE)
		if w.zone.bay:
			var stop: String = w.destination_name()
			if stop:
				var custom: bool = w.landmark.is_finite()
				slant(Rect2(39,162,295,31),SEA if custom else GOLD,7)
				var text := ("自由导航" if custom else "任务导航")+"   /   "+stop
				middle(text,Rect2(45,162,283,31),16,INK,heavy)
		var t: float = m.timer if m.timer>=0 else m.course.timer
		if t>=0:
			panel(Rect2(605,29,230,51),BACK,13)
			var value := "%02d:%02d" % [floori(t/60.0),int(t)%60]
			middle(value,Rect2(610,29,220,51),32,PINK if t<15 else WHITE,latin)
		if is_instance_valid(m.arena.boss) and m.arena.boss.alive() and m.step in ["boss","duel","break","finale"]:
			var boss = m.arena.boss
			panel(Rect2(519,26,408,68),BACK,13)
			middle(boss.title,Rect2(531,28,382,40),21,WHITE)
			_meter(Rect2(540,72,365,11),boss.hp/boss.maximum,PINK)
	else:
		label("SAVE   /   0"+str(app.session.get("slot") if app.session.get("slot") else 1),174,54,16,PALE,-1,HORIZONTAL_ALIGNMENT_LEFT,latin)
		if w.zone.id=="club":
			label(field("靠近设备按 {use}    ·    {board} 打开任务白板"),51,99,19,WHITE,331)
		else:
			var id := app.catalog.recommended(w.session.board) as String
			var txt: String = field("{board}  任务白板    ·    {studio}  工作台") if w.session.board.access.postgame else field("{board}  下一章    ")+id.to_upper()+"  "+app.catalog.title(id)
			label(txt,50,99,19,WHITE,332)

func _zone() -> void:
	var studio: Dictionary = w.session.workshop.studio
	slant(Rect2(1122,30,289,46),BACK,12)
	draw_circle(Vector2(1155,53),6,TEAL)
	label(w.region_title(),1173,61,22,WHITE,209)
	if w.scenic_time>0:
		var panel_y := 167.0 if w.patrol.stars==0 and w.patrol.upload<=0 else 259.0
		var slide := 292*pow(1-clampf(minf(w.scenic_time*3,(3-w.scenic_time)*5),0,1),3)
		slant(Rect2(1144+slide,panel_y,254,37),TEAL,9)
		middle("海湾足迹   %d / %d   ·   本次探索"%[w.visited.size(),w.zone.bay.sites.size()],
			Rect2(1151+slide,panel_y,240,37),16,INK,heavy)
	if reveal<=0:
		return
	draw_set_transform(Vector2(330*(1-reveal),0))
	slant(Rect2(1138,82,261,40),BACK,9)
	label("¥",1161,110,20,GOLD,26,HORIZONTAL_ALIGNMENT_LEFT,latin)
	label(str(studio.cash),1182,110,21,WHITE,79,HORIZONTAL_ALIGNMENT_LEFT,latin)
	star(Vector2(1291,102),10,PINK,4)
	label(str(studio.clout),1307,110,21,WHITE,73,HORIZONTAL_ALIGNMENT_LEFT,latin)
	if w.zone.id!="club":
		label(w.sky.TIMES[w.sky.index],1194,148,17,WHITE,180,HORIZONTAL_ALIGNMENT_RIGHT,heavy,4)
	draw_set_transform(Vector2.ZERO)

func _home_actions() -> void:
	panel(Rect2(33,675,282,102),BACK,14)
	label("进度  ·  "+str(w.session.board.history.cleared.size())+" / "+str(w.session.board.entries.size()),55,714,22,WHITE)
	label("黄金卡带    "+str(w.session.board.history.tapes.size())+" / 10",55,751,20,GOLD)
	panel(Rect2(1115,675,292,102),BACK,14)
	keycap(field("{studio}"),1134,691,56)
	label("工作台",1204,713,20,WHITE)
	keycap(field("{pause}"),1134,729,56)
	label("菜单与设置",1204,751,20,WHITE)

func _action() -> void:
	var color: Color = Models.PALETTE[actor.index]
	var ride: bool = w.rides.mounted()
	var maxhp: float = actor.maximum
	var points: float = actor.hp
	var title: String = actor.data.name
	var value := "%d / %d"%[actor.magazine,actor.data.max]
	var right := field("{reload}   补充")
	if ride:
		var v = w.rides.current
		title = Ride.INFO[v.kind][0]
		maxhp = Ride.INFO[v.kind][2]
		points = v.hp
		value = str(roundi(absf(v.speed)*3.6))+" km/h"
		color = GOLD
		right = field("{ride}   下车     {radio}   电台")
	panel(Rect2(1072,658,335,116),BACK,17)
	slant(Rect2(1066,648,156,40),color,9)
	middle(title,Rect2(1077,648,134,40),21,INK,heavy)
	label(right,1226,684,16,PALE,159,HORIZONTAL_ALIGNMENT_RIGHT)
	label("HP",1094,719,15,TEAL,30,HORIZONTAL_ALIGNMENT_LEFT,latin)
	_meter(Rect2(1127,708,183,12),points/maxhp,TEAL if points>maxhp*.27 else PINK)
	label(str(maxi(0,ceili(points))),1326,722,20,WHITE,58,HORIZONTAL_ALIGNMENT_RIGHT,latin)
	if ride:
		_meter(Rect2(1096,746,127,7),w.rides.current.boost,GOLD)
	else:
		var fraction := float(actor.magazine)/float(actor.data.max)
		_meter(Rect2(1096,746,127,7),fraction,GOLD if actor.magazine>0 else PINK)
	label(value,1222,757,23,WHITE,161,HORIZONTAL_ALIGNMENT_RIGHT,latin)
	if w.crew.dress:
		slant(Rect2(1094,591,312,43),WHITE,8)
		middle(field("{costume}   换回社团制服"),Rect2(1102,591,296,43),20,INK)
	else:
		var ready: bool = actor.cooldown<=0
		var text: String = actor.data.skill if ready else "冷却     %.1f s"%actor.cooldown
		if actor.index==3 and ready:
			text += "  "+str(actor.charge)+"/2"
		slant(Rect2(1115,590,291,46),GOLD if ready else SHADE,9)
		keycap(field("{skill}"),1130,599,55,WHITE)
		label(text,1194,621,19,INK if ready else WHITE,192,HORIZONTAL_ALIGNMENT_LEFT,heavy)
		if not ready:
			_meter(Rect2(1125,632,264,5),1-actor.cooldown/actor.data.cd,color)
	if not ride:
		slant(Rect2(1114,541,290,38),SHADE,8)
		var gift: String = w.fight.FLAVORS[w.fight.chosen]
		label(field("{throw}   ")+gift+"  × "+str(w.fight.amount),1132,566,17,WHITE,199)
		label("%.1fs"%w.fight.cooldown if w.fight.cooldown>0 else field("{gift} 切换"),1321,566,16,TEAL,63,HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		slant(Rect2(1114,541,290,38),SHADE,8)
		middle(field("{sprint}  加速     {jump}  漂移"),Rect2(1127,541,264,38),17,WHITE)
	if w.fight.buff>0:
		label("信号增幅   %.1fs"%w.fight.buff,1100,523,18,TEAL,285,HORIZONTAL_ALIGNMENT_RIGHT,heavy,4)
	if w.fight.streak>=2:
		label("%d   COMBO"%w.fight.streak,1143,316,37,GOLD,230,HORIZONTAL_ALIGNMENT_RIGHT,latin,7)
		_meter(Rect2(1230,331,138,6),w.fight.chain/5.2,GOLD)

func _trending() -> void:
	var fm = w.fm
	var slide := 345*pow(1-clampf(minf(fm.remaining,5.8-fm.remaining)*3.9,0,1),3)
	var y := 364 if w.fight.streak>=2 else 269
	panel(Rect2(1089+slide,y,318,90),BACK,13)
	slant(Rect2(1081+slide,y-4,143,35),PINK,9)
	label("KivoTok   热门",1096+slide,y+20,17,WHITE,119,HORIZONTAL_ALIGNMENT_LEFT,heavy)
	label(fm.trending,1232+slide,y+24,17,TEAL,156,HORIZONTAL_ALIGNMENT_RIGHT,heavy)
	label(fm.comment,1107+slide,y+64,18,WHITE,283)
	_meter(Rect2(1106+slide,y+80,282,3),fm.remaining/5.8,PINK)

func _alert() -> void:
	if w.patrol.upload>0:
		panel(Rect2(1132,170,262,84),BACK,12)
		label("KivoTok   ·   正在上传",1151,201,19,WHITE)
		_meter(Rect2(1151,214,155,8),1-w.patrol.upload/8,PINK)
		label("%.1fs"%w.patrol.upload,1319,228,19,GOLD)
		label(field("{horn}   鸣笛驱散"),1150,246,15,PALE)
		return
	slant(Rect2(1154,168,242,51),BACK,8)
	for i in 5:
		star(Vector2(1192+i*41,193),18,GOLD if i<w.patrol.stars else FADE)
	var msg := "视野内" if w.patrol.visible else "正在搜寻"
	if w.patrol.minimum>0:
		msg = "剧情追逐"
	elif w.patrol.stars<4 and not w.patrol.visible:
		msg += "  %02ds"%maxi(0,ceili(w.patrol.stars*20-w.patrol.lost))
	label(msg,1184,243,18,WHITE,194,HORIZONTAL_ALIGNMENT_RIGHT,heavy,4)

func _crosshair() -> void:
	if w.crew.dress or m.key in ["m17","m20"]:
		return
	var f = w.fight
	var tint := TEAL if f.focus else WHITE
	var r: float = 8+f.shot_time*57
	var angle := PI*.25 if f.hit_time>0 else 0.0
	for i in 4:
		var vec := Vector2.RIGHT.rotated(angle+i*PI*.5)
		var start := middle_point+vec*r
		var end := middle_point+vec*(r+7.5)
		draw_line(start,end,INK,5,true)
		draw_line(start,end,GOLD if f.hit_time>0 else tint,2.4,true)
	draw_circle(middle_point,3,INK)
	draw_circle(middle_point,1.9,tint)
	if f.focus:
		var pos: Vector2 = w.camera.unproject_position(f.focus_point)
		if _over_radio(Rect2(pos-Vector2.ONE*30,Vector2.ONE*60)):
			return
		for i in 4:
			draw_arc(pos,27,i*PI*.5+.29,i*PI*.5+1.24,9,TEAL,2.7,true)

func _charge(portion: float, title: String) -> void:
	label(title,609,464,16,WHITE,222,HORIZONTAL_ALIGNMENT_CENTER,heavy,5)
	_meter(Rect2(663,478,114,7),portion,GOLD)

func _over_radio(bounds: Rect2) -> bool:
	return w.radio_time>0 and not w.radio.is_empty() and bounds.intersects(RADIO_SAFE)

func _liner_sign() -> Rect2:
	var sign := Rect2()
	if w.zone.id=="liner" and not w.camera.is_position_behind(Vector3(0,5.16,-10.5)):
		sign.position = w.camera.unproject_position(Vector3(0,5.16,-10.5))
		for x in [-5.0,5.0]:
			for y in [4.5,5.8]:
				sign = sign.expand(w.camera.unproject_position(Vector3(x,y,-10.5)))
	return sign

static func bearing(delta: Vector3, yaw: float) -> Vector2:
	var flat := Vector2(delta.x,delta.z).rotated(yaw)
	if flat.is_zero_approx():
		return Vector2.UP if delta.y>=0 else Vector2.DOWN
	return flat.normalized()

func navigation_position(direction: Vector2, with_hint := false) -> Vector2:
	# Intersect the ray with an ellipse. Scaling its two coordinates
	# independently would put diagonal cues off the indicated bearing.
	var distance := 1.0/(direction/Vector2(252,144)).length()
	var offset := middle_point+direction*distance
	if direction.y>0 and (with_hint or _over_radio(Rect2(offset-Vector2(48,27),Vector2(96,85)))):
		var boundary := 535.0 if with_hint else RADIO_SAFE.position.y
		distance = minf(distance,(boundary-61.0-middle_point.y)/direction.y)
		offset = middle_point+direction*distance
	return offset

func _toast_box() -> Rect2:
	if w.toast_time<=0 or m.transition:
		return Rect2()
	var width := clampf(font.get_string_size(field(w.toast),HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+51,177,518)
	return Rect2(720-width*.5,119,width,40)

func _objects() -> void:
	var club: bool = w.zone.id=="club"
	var target_in_view := false
	var ship_name := _liner_sign()
	var toast := _toast_box()
	for item in w.points():
		if item.action=="star":
			continue
		var here: Vector3 = item.at
		var important := here.distance_squared_to(goal)<.03
		var gap: float = w.crew.body.position.distance_to(here)
		if gap>(55 if item.action=="story" else 24) and not important or w.camera.is_position_behind(here):
			continue
		var pos: Vector2 = w.camera.unproject_position(here+Vector3.UP*(2.15 if club else 3.08))
		if club and pos.y<109:
			pos.y = 109
		if not screen.has_point(pos):
			continue
		if not m.active and not club and not important and not w.zone.visible_path(w.crew.body.position,here):
			continue
		var tag: String = item.name
		if not club:
			tag = str(roundi(gap))+" m" if m.active and item.action!="chat" else tag+"   "+str(roundi(gap))+" m"
		var wide := clampf(font.get_string_size(tag,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+32,66,247)
		var box := Rect2(pos-Vector2(wide*.5,19),Vector2(wide,32))
		# Keep the leader on the host while fitting its full name on screen.
		box.position.x = clampf(box.position.x,screen.position.x,screen.end.x-wide)
		# Reserve the downward arrow as well as the text. A hidden goal
		# still gets the off-screen navigation arrow in the safe area.
		var bounds := box.grow_individual(3,3,3,23)
		if toast.has_area() and bounds.intersects(toast):
			var shift := toast.end.y+8-box.position.y
			box.position.y += shift
			bounds.position.y += shift
			pos.y += shift
		if not club and bounds.intersects(Rect2(26,556,210,238)):
			continue
		if _over_radio(bounds):
			continue
		if ship_name.has_area() and bounds.intersects(ship_name):
			var shift := ship_name.end.y+6-box.position.y
			pos.y += shift
			box.position.y += shift
			if not screen.has_point(pos) or _over_radio(box.grow_individual(3,3,3,23)):
				continue
		if box.position.y<(198 if m.active and w.zone.bay else 158) and box.position.x<488 or box.position.y<150 and box.end.x>1122:
			continue
		if w.scenic_time>0 and box.intersects(Rect2(1116,157,305,147)):
			continue
		if (w.patrol.upload>0 or w.patrol.stars>0) and box.intersects(Rect2(1116,157,305,105)):
			continue
		if not important and w.fm.remaining>0 and box.end.x>1080 and box.position.y<455 and box.end.y>261:
			continue
		if important:
			target_in_view = true
		panel(box,SHADE,8,2,item.color)
		middle(tag,box.grow_individual(-8,0,-8,0),17,WHITE)
		arrow(pos+Vector2(0,23),7.5,item.color,PI*.5,INK)
	for foe in w.patrol.foes:
		var at: Vector3 = foe.center()+Vector3.UP*(foe.radius+.68)
		if w.camera.is_position_behind(at) or w.crew.body.position.distance_to(at)>48:
			continue
		var pos: Vector2 = w.camera.unproject_position(at)
		if _over_radio(Rect2(pos-Vector2(98,34),Vector2(196,54))):
			continue
		if not screen.has_point(pos) or not w.zone.wall(w.camera.position,foe.center()).is_empty():
			continue
		if at.distance_to(goal)<foe.radius+1.0:
			target_in_view = true
		if not foe.alive() or foe.dazed>0:
			for i in 3:
				star(pos+Vector2(cos(w.elapsed*4+i*2.1)*21,sin(w.elapsed*4+i*2.1)*7),7,GOLD,5,.5,w.elapsed*3+i)
			continue
		if foe.elite:
			continue
		var rect := Rect2(pos-Vector2(35,0),Vector2(70,7))
		panel(rect.grow(2),INK,4)
		_meter(rect,foe.hp/foe.maximum,WHITE if foe.hit_time>.02 else PINK)
		if foe.tracked:
			label(foe.title,pos.x-92,pos.y-7,16,WHITE,184,HORIZONTAL_ALIGNMENT_CENTER,heavy,4)
	if goal.is_finite() and not target_in_view and w.crew.body.position.distance_to(goal)>2:
		var v: Vector3 = goal-w.crew.body.position
		var direction := bearing(v,w.yaw)
		var offset := navigation_position(direction,not w.hint().is_empty())
		var behind: bool = w.camera.is_position_behind(goal)
		if not behind and m.step in ["stars","snipe","rally"]:
			var pt: Vector2 = w.camera.unproject_position(goal)
			if screen.has_point(pt) and not _over_radio(Rect2(pt-Vector2(16,63),Vector2(32,72))):
				if m.step!="stars" or w.dev.code>0:
					arrow(pt+Vector2(0,-43),12,GOLD,PI*.5,INK)
				offset = Vector2.INF
		if offset.is_finite():
			arrow(offset,17,SEA if w.landmark.is_finite() else GOLD,direction.angle(),INK)
			var distance_tag := Rect2(offset+Vector2(-38,28),Vector2(76,26))
			panel(distance_tag,BACK,9)
			middle(str(roundi(v.length()))+" m",distance_tag,16,WHITE,latin)
	for d in w.effects.damage_numbers:
		if not w.camera.is_position_behind(d.at):
			var p: Vector2 = w.camera.unproject_position(d.at)
			if _over_radio(Rect2(p-Vector2(82,34),Vector2(164,49))):
				continue
			label(d.value,p.x-76,p.y,25,Color(d.color,minf(1,d.ttl*4.5)),152,HORIZONTAL_ALIGNMENT_CENTER,heavy,5)

func _callouts() -> void:
	var hint: String = w.hint()
	if m.transition>0:
		slant(Rect2(528,219,384,58),TEAL,12)
		middle(m.clip_text,Rect2(530,219,380,58),31,INK,heavy)
	if w.toast_time>0 and not m.transition:
		var toast := field(w.toast)
		var r := _toast_box()
		panel(r,BACK,17)
		middle(toast,r.grow_individual(-11,0,-11,0),18,GOLD)
	if hint:
		var width := clampf(font.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+47,140,598)
		var rect := Rect2(720-width*.5,535,width,47)
		panel(rect,BACK,12,2,GOLD)
		middle(hint,rect.grow_individual(-12,0,-12,0),21,WHITE)
	if w.radio_time>0 and w.radio:
		var id: String = w.radio[0]
		var line := field(w.radio[1])
		var text: String = app.catalog.names.get(id,id)+"   /   "+line
		if w.fm.presenter:
			var station: Array = w.fm.STATIONS[w.fm.station]
			slant(Rect2(414,574,244,31),TEAL,8)
			middle(station[0]+"  ·  "+station[1],Rect2(426,574,220,31),16,INK,heavy)
		panel(Rect2(362,608,704,53),BACK,14)
		panel(Rect2(345,601,66,66),TEAL,15,3,INK)
		photo(id,Rect2(347,603,62,62))
		label(text,427,642,19,WHITE,616)
	elif reveal>0 and (w.elapsed<9 or not app.options.get("dynamicHud",true) and not m.active) and m.step!="rally" and not hint and not w.rides.mounted() and w.zone.id!="club":
		var text := field("{forward} {left} {back} {right}   移动      {sprint}   跑      {jump}   跳跃      {lock}   转向目标") if m.active else field("{board}   任务     {studio}   工作台     {garage}   车库     {costume}   换装     {map_alt}   地图")
		draw_set_transform(Vector2(0,227*(1-reveal)))
		panel(Rect2(438,612,564,44),SHADE,11)
		middle(text,Rect2(461,612,518,44),17,WHITE)
		draw_set_transform(Vector2.ZERO)

func _wheel() -> void:
	draw_rect(Rect2(0,0,1440,810),Color("101c388c"))
	draw_circle(middle_point,135,BACK)
	draw_arc(middle_point,154,0,TAU,92,WHITE,4,true)
	for i in 5:
		var p := middle_point+Vector2.UP.rotated(TAU*i/5)*159
		_face(i,p,123 if i==w.crew.wheel else 87,i==w.crew.wheel)
	middle(Models.NAMES[w.crew.wheel],Rect2(626,360,188,57),32,TEAL,heavy)
	middle(field("松开 {wheel} 切换"),Rect2(626,418,188,28),16,WHITE)

func _link_banner(time: float) -> void:
	var amount := smoothstep(0.0,.32,time)*(1-smoothstep(1.56,1.93,time))
	draw_rect(Rect2(0,0,1440,52*amount),INK)
	draw_rect(Rect2(0,810-83*amount,1440,83*amount),INK)
	for i in 5:
		slant(Rect2(510+i*86,807-80*amount,83,7),Models.PALETTE[i],4)
	if amount>.8:
		middle("PRESS START    /    5  LINK",Rect2(477,746,486,49),29,GOLD if time>.64 else WHITE,latin)
		middle("游 戏 开 发 部      ×      全 员 连 携",Rect2(420,0,600,52),20,TEAL,heavy)

func _cut() -> void:
	var time: float = w.fight.cut_in
	var index: int = w.fight.artist
	var tint: Color = Models.PALETTE[index]
	var x := -.0-(1.0-minf(1.0,minf(time,1.32-time)*6.5))*490
	slant(Rect2(x-54,258,506,105),WHITE,29)
	slant(Rect2(x-56,264,498,107),INK,29)
	slant(Rect2(x-10,261,200,105),tint,25)
	for i in 5:
		draw_line(Vector2(x,268+i*21),Vector2(x+176-i*4,264+i*21),WHITE,2,true)
	photo(Models.CREW[index],Rect2(x+1,199,167,167))
	label("EX    /    "+str(w.fight.combo)+"  LINK",x+213,300,20,tint,188,HORIZONTAL_ALIGNMENT_LEFT,latin)
	label(w.crew.members[index].data.skill,x+203,343,28,WHITE,202,HORIZONTAL_ALIGNMENT_LEFT,heavy)
