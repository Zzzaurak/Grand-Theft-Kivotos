extends "res://src/ui/Paper.gd"
## All of this UI is outside the print and movie viewports.
const PLATE := Color("0a1d37eb")
const RULE := Color("c8e5ff38")
const Book := preload("res://src/cinema/ShotBook.gd")
const FILMSTRIP := preload("res://assets/cinema/filmstrip.png")
const ALBUM := Rect2(27,143,376,509)
const HELP := Rect2(1288,754,111,29)
const MUTED := Color("abd3de")
const RANGE := Rect2(487,695,466,46)
const TRANSPORT := Rect2(401,56,638,33)
const CHART = preload("res://assets/world/chart.png")
const INSET := Rect2(38,152,360,360)
var chart_open := false
var album_open := false
var help_open := false
var page := 0
var selected := -1
var guides := false
const HOURS := [0.,5.35,7.,12.,16.,18.25,19.43,21.,24.]
const TINTS := ["8188f7","d6acee","ffdfa2","6ce4f6","fff7c9","ff8859","fd89b3","9e90eb","8188f7"]
var studio
var dragging := false
var scrubbing := false
var buttons := []
var hover_time := -1.
var saved_freeze := false

func caption(code: int) -> String:
	var nameplate: String=studio.keys.name_for(Keys.FLIGHT,code)
	return nameplate.replace("小键盘 ","KP ").replace("Backspace","Bksp")

static func clock(hour: float) -> String:
	var minutes := posmod(roundi(hour*60),1440)
	return "%02d:%02d"%[floori(minutes/60.),minutes%60]

func _button(code: int, rect: Rect2, title: String, selected_state := false, shutter := false) -> void:
	var hot: bool = not studio.grabbing and rect.has_point(get_local_mouse_position())
	var focus := shutter or hot or selected_state
	var color := WHITE if hot else (GOLD if shutter else TEAL)
	buttons.append([rect,code])
	if focus:
		panel(rect,color,6)
	var key := caption(code)
	var cap := clampf(heavy.get_string_size(key,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+13,28,rect.size.x*.44)
	var tile := Rect2(rect.position.x+8,rect.get_center().y-13,cap,26)
	panel(tile,INK if focus else Color("36506e"),4)
	middle(key,tile,16,GOLD if shutter else WHITE,heavy)
	middle(title,rect.grow_individual(-cap-11,0,-8,0),18,INK if focus else WHITE,heavy)

func _timebar() -> void:
	var x := RANGE.position.x
	var hour: float = studio.sky.get_hour()
	var hand := x+hour*RANGE.size.x/24.
	var point: String = TINTS[0]
	for i in HOURS.size()-1:
		var tint := Color(TINTS[i])
		var next := Color(TINTS[i+1])
		var a := lerpf(x,RANGE.end.x,HOURS[i]/24.)
		var b := lerpf(x,RANGE.end.x,HOURS[i+1]/24.)
		if hand>=a: point=TINTS[i]
		for k in 8:
			draw_line(Vector2(lerpf(a,b,k/8.),714),Vector2(lerpf(a,b,(k+1)/8.)+.45,714),tint.lerp(next,k/8.),5.)
	for i in 25:
		var px := x+RANGE.size.x*i/24.
		draw_line(Vector2(px,706),Vector2(px,699 if i%6==0 else 703),MUTED,1.)
		if i%6==0:
			middle("%02d"%i,Rect2(px-14,719,28,24),15,PALE,heavy)
	draw_circle(Vector2(hand,714),10.,INK,true,-1,true)
	draw_circle(Vector2(hand,714),8.3,WHITE,true,-1,true)
	draw_circle(Vector2(hand,714),5.3,INK,true,-1,true)
	draw_circle(Vector2(hand,714),3.5,Color(point),true,-1,true)
	if hover_time>=0 and not studio.grabbing:
		var place := Rect2(x+hover_time/24.*RANGE.size.x-38,650,76,34)
		panel(place,PLATE,7)
		middle(clock(hover_time),place,18,GOLD,heavy)

# The two ellipses are the district's overhead rings reflected in a lens.
func _mark(at: Vector2) -> void:
	draw_circle(at,21,TEAL,true,-1,true)
	draw_circle(at,16,INK,true,-1,true)
	draw_circle(at,12,Color("4581b3"),true,-1,true)
	draw_circle(at,8,INK,true,-1,true)
	var orbit := PackedVector2Array()
	for k in range(33):
		var a := .072+PI*k/32.
		orbit.append(at+Vector2(29*cos(a),6.55*sin(a)).rotated(-.3))
	draw_polyline(orbit,TEAL,2.1,true)
	star(at+Vector2(10,-13),6,GOLD,4,.31)

func _album() -> void:
	const PERIODS := ["清晨","正午","夕照","灯火"]
	var pointer := get_local_mouse_position() if not studio.grabbing else Vector2(-200,-200)
	panel(ALBUM,Color("0f2039f5"),10)
	for j in Book.PAGES:
		var tab := _tab_box(j)
		var hot := tab.has_point(pointer)
		if page==j or hot:
			panel(tab,TEAL if page==j else FADE,5)
		middle(PERIODS[j],tab,18,INK if page==j else (WHITE if hot else PALE),heavy)
	for j in Book.COUNT:
		var index := page*Book.COUNT+j
		var box := _slot_box(j)
		var hot := box.has_point(pointer)
		var chosen := selected==index
		if chosen or hot:
			panel(box,Color("244865") if chosen else FADE,6)
			draw_rect(Rect2(box.position.x-2,box.position.y+8,4,box.size.y-16),GOLD if hot else TEAL)
		elif j>0:
			draw_line(box.position,Vector2(box.end.x,box.position.y),RULE)
		var photo := Rect2(box.position+Vector2(7,7),Vector2(120,67.5))
		draw_texture_rect_region(FILMSTRIP,photo,Rect2(Book.corner(index),Book.CELL))
		var px := photo.end.x+14
		var top := box.position.y
		var id: int=Book.STILLS[index][1]
		label("%02d"%[index+1],px,top+29,15,GOLD if hot else TEAL,36,HORIZONTAL_ALIGNMENT_LEFT,heavy)
		draw_line(Vector2(px+26,top+19),Vector2(px+26,top+29),MUTED,1.2)
		label(clock(Book.still_hour(index)),px+37,top+29,15,PALE,80,HORIZONTAL_ALIGNMENT_LEFT,heavy)
		label(Book.SHOTS[id][0],px,top+59,20,WHITE,174,HORIZONTAL_ALIGNMENT_LEFT,heavy)
		if hot or chosen:
			arrow(Vector2(box.end.x-17,box.get_center().y),8.,GOLD if hot else TEAL)
	var browse := caption(KEY_UP)+" "+caption(KEY_DOWN)+" 预览    滚轮翻页    点击取景"
	middle(browse,Rect2(ALBUM.position.x+10,ALBUM.end.y-37,ALBUM.size.x-20,30),16,PALE,font)

static func _slot_box(index: int) -> Rect2:
	return Rect2(39,199+index*82,351,82)

static func _tab_box(index: int) -> Rect2:
	return Rect2(39+index*89,154,84,36)

func _assist() -> void:
	var b := Rect2(984,383,428,292)
	panel(b,Color("0c1e37f5"),10)
	label("取景操作",1006,418,21,TEAL,271,HORIZONTAL_ALIGNMENT_LEFT,heavy)
	var rows := [
		["{forward} {left} {back} {right}","自由飞行"],
		["{sink} / {climb}","下降 / 上升"],["{boost} / {slow}","加速 / 慢移"],
		["{bank_left} / {bank_right}","向左 / 向右侧倾"],["{level}","水平校正"],
		["{earlier}  {later}","调整时刻"],["{capture}","锁定 / 释放鼠标"],["{exit}","退出摄影"]]
	for i in rows.size():
		var y := 452+i*29
		var cap: String=studio.keys.describe(Keys.FLIGHT,rows[i][0])
		label(cap,1006,y,17,GOLD,172,HORIZONTAL_ALIGNMENT_LEFT,heavy)
		label(rows[i][1],1182,y,18,WHITE,211)

func _footer(action: int,on_film: bool,speed: String) -> void:
	panel(Rect2(27,689,1386,99),PLATE,10)
	_button(KEY_R,Rect2(34,698,154,45),"结束放映" if on_film else "放映潮汐线",on_film)
	var next: int = 0 if action>=studio.Mode.BLIMP else action+1
	_button(KEY_TAB,Rect2(194,698,144,45),studio.VIEWS[next])
	_button(KEY_SPACE,Rect2(344,698,110,45),"播放" if studio.frozen else "暂停",studio.frozen)
	for x in [464,973]:
		draw_line(Vector2(x,705),Vector2(x,737),RULE,2)
	_timebar()
	_button(KEY_T,Rect2(985,698,142,45),speed)
	_button(KEY_H,Rect2(1128,698,128,45),"隐藏面板")
	_button(KEY_F2,Rect2(1261,698,142,45),"4K 拍摄",false,true)
	draw_line(Vector2(45,750),Vector2(1397,750),RULE)
	var change := "换景"
	var drag := "拖动环视      滚轮变焦"
	match action:
		studio.Mode.FERRY,studio.Mode.DECK:
			change="换船"
			if action==studio.Mode.FERRY: drag="拖动环绕      滚轮调距"
		studio.Mode.RAILWAY,studio.Mode.BLIMP:
			change="转向"
			drag="拖动环绕      滚轮调距"
		studio.Mode.FILM:
			change="切镜"
			drag="拖动上方进度条选帧"
	if album_open: change="预览"
	var hints := [
		["{forward} {left} {back} {right}  飞行     {sink} / {climb}  升降",47,291],
		["{boost}  加速     {slow}  慢移",365,230],
		[drag,636,234],
		["{earlier} {later}  调时      {prior} {next}  "+change,900,221],
		["{exit}  返回",1156,104]]
	for group in hints:
		var text: String=studio.keys.describe(Keys.FLIGHT,group[0])
		label(text,group[1],775,16,PALE,group[2],HORIZONTAL_ALIGNMENT_CENTER,heavy)
	var hot: bool=not studio.grabbing and HELP.has_point(get_local_mouse_position())
	if hot or help_open: panel(HELP,FADE,5)
	middle("收起按键" if help_open else "全部按键",HELP,16,GOLD if hot else TEAL,heavy)
	if help_open: _assist()

static func timecode(t: float) -> String:
	var whole := floori(t)
	return "%02d:%02d"%[floori(t/60.),whole%60]

func _transport() -> void:
	var at: float = studio.reel
	var total: float = studio.Book.duration()
	var x := TRANSPORT.position.x
	var width := TRANSPORT.size.x
	panel(Rect2(x-14,25,width+28,67),PLATE,11)
	label("已暂停" if studio.frozen else "放映中",x+6,52,17,GOLD if studio.frozen else TEAL,92,HORIZONTAL_ALIGNMENT_LEFT,heavy)
	var nameplate: String = "%02d   /   %02d     "%[studio.shot+1,studio.Book.SHOTS.size()]+studio.label
	label(nameplate,x+111,52,17,WHITE,361,HORIZONTAL_ALIGNMENT_LEFT,heavy)
	label(timecode(at)+"   /   "+timecode(total),x+478,52,16,PALE,157,HORIZONTAL_ALIGNMENT_RIGHT,heavy)
	for i in studio.Book.SHOTS.size():
		var t0: float = studio.Book.start(i)
		var t1: float = t0+studio.Book.SHOTS[i][1]
		var line := Rect2(x+width*t0/total+1,69,width*(t1-t0)/total-2,5.)
		draw_rect(line,Color("97c6eb6e"))
		line.size.x*=clampf((at-t0)/(t1-t0),0.,1.)
		draw_rect(line,TEAL)
	draw_circle(Vector2(x+width*at/total,71.5),6.2,WHITE,true,-1,true)

func _scrub(x: float) -> void:
	var unit := clampf((x-TRANSPORT.position.x)/TRANSPORT.size.x,0.,1.)
	studio.seek(unit*(studio.Book.duration()-.001))

func _sun(p: Vector2,time: float) -> void:
	var night: float=studio.sky.night
	if night>.77:
		draw_circle(p,12,Color("96c3ff"),true,-1,true)
		draw_circle(p+Vector2(5,-4),10,Color("203451"),true,-1,true)
		star(p+Vector2(8,6),4,WHITE,4,.32)
	else:
		var tint := GOLD.lerp(Color("ff847a"),night)
		draw_circle(p,7.7,tint,true,-1,true)
		for k in 8:
			var dir := Vector2.from_angle(PI*k*.25+time*PI/12.)
			draw_line(p+dir*10,p+dir*14,tint,1.8,true)

func _grid() -> void:
	for i in [1.,2.]:
		draw_line(Vector2(480*i,0),Vector2(480*i,810),Color("ffffff91"),1.,true)
		draw_line(Vector2(0,270*i),Vector2(1440,270*i),Color("ffffff91"),1.,true)
	for side in [-1.,1.]:
		for end in [-1.,1.]:
			var eye := Vector2(720+24*side,405+15*end)
			draw_line(eye,eye-Vector2(11*side,0),WHITE,2.,true)
			draw_line(eye,eye-Vector2(0,8*end),WHITE,2.,true)

static func _map_point(position: Vector3) -> Vector2:
	return INSET.position+INSET.size*(Vector2(position.x,position.z)/1200.+Vector2(.5,.5))

func _chosen(point: Vector2) -> int:
	var dist := 14.
	var chosen := -1
	for i in studio.Book.PRESETS.size():
		var mark := _map_point(studio.Book.PRESETS[i][1])
		if point.distance_to(mark)<dist:
			dist=point.distance_to(mark)
			chosen=i
	return chosen

func _chart() -> void:
	panel(INSET.grow_individual(11,11,11,48),PLATE,11)
	draw_texture_rect(CHART,INSET,false)
	var chosen := _chosen(get_local_mouse_position())
	for key in studio.zone.bay.centers:
		var center: Vector3=studio.zone.bay.centers[key]
		var radius: float=studio.zone.bay.radius(key)
		for lane in studio.zone.bay.tiles[key].layout.lanes:
			for axis in [Vector3.RIGHT,Vector3.BACK]:
				var at: Vector3=center+axis.cross(Vector3.UP)*lane
				var half: float=radius if lane==0 else radius-10.
				draw_line(_map_point(at-axis*half),_map_point(at+axis*half),Color("a1cedb98"),1.6,true)
	for lane in studio.zone.bay.corridors:
		var path := PackedVector2Array()
		for p in lane.points: path.append(_map_point(p))
		draw_polyline(path,Color("90d3ecac"),1.93,true)
	for i in studio.Book.PRESETS.size():
		var loc := _map_point(studio.Book.PRESETS[i][1])
		draw_circle(loc,7.,INK,true,-1,true)
		draw_circle(loc,5.,GOLD if chosen==i else WHITE,true,-1,true)
		if chosen==i:
			draw_arc(loc,11.,0,TAU,32,GOLD,2,true)
	var eye := _map_point(studio.lens.position)
	eye=eye.clamp(INSET.position+Vector2.ONE*7,INSET.end-Vector2.ONE*7)
	var nose: Vector3 = -studio.lens.basis.z
	var wings := Vector2(nose.x,nose.z).normalized()
	for j in [-1.,1.]:
		draw_line(eye+wings*4.,eye+wings.rotated(.54*j)*24.,Color("57faea"),2.,true)
	draw_circle(eye,6.3,INK,true,-1,true)
	draw_circle(eye,4.5,TEAL,true,-1,true)
	var hint: String=studio.Book.PRESETS[chosen][0] if chosen>=0 else "点击白点取景，点击其他位置飞往上空"
	middle(hint,Rect2(36,515,363,40),17,GOLD if chosen>=0 else PALE,heavy)

func _draw() -> void:
	if not studio: return
	buttons.clear()
	if guides: _grid()
	var action := int(studio.mode)
	var on_film: bool = action==studio.Mode.FILM
	var time: float = studio.sky.get_hour()
	var rate: float = studio.RATE[studio.speed_index]
	var speed := "日照锁定" if rate==0 else ("流速 ×%d"%roundi(rate))
	if on_film: speed="导演光线" if studio.auto_light else "日照锁定"
	panel(Rect2(27,25,326,66),PLATE,10)
	_mark(Vector2(66,58))
	label("K I V O T O S    /    "+studio.VIEWS[action],106,48,14,TEAL,208,HORIZONTAL_ALIGNMENT_LEFT,heavy)
	var title: String=studio.air.place_name(studio.lens.position,studio.zone.NAMES) if on_film else studio.label
	label(title,105,77,23,WHITE,232,HORIZONTAL_ALIGNMENT_LEFT,heavy)
	panel(Rect2(1125,25,286,66),PLATE,10)
	_sun(Vector2(1157,58),time)
	label(clock(time),1188,68,32,WHITE,98,HORIZONTAL_ALIGNMENT_LEFT,heavy)
	draw_line(Vector2(1298,40),Vector2(1298,76),RULE,2)
	label("%02d°"%roundi(studio.lens.fov),1315,52,18,GOLD,74,HORIZONTAL_ALIGNMENT_CENTER,heavy)
	label("%d m"%roundi(studio.lens.position.y-studio.zone.harbor.sea),1316,74,15,PALE,74,HORIZONTAL_ALIGNMENT_CENTER,heavy)
	panel(Rect2(27,97,326,39),PLATE,7)
	_button(KEY_M,Rect2(30,99,91,35),"航图",chart_open)
	_button(KEY_B,Rect2(125,99,116,35),"分镜册",album_open)
	_button(KEY_V,Rect2(244,99,106,35),"构图线",guides)
	if chart_open: _chart()
	if album_open: _album()
	_footer(action,on_film,speed)
	if studio.announce_time>0:
		var note := Rect2(427,108,958,38)
		panel(note,PLATE,8)
		middle(studio.announcement,note.grow_individual(-18,0,-18,0),18,TEAL,heavy)
	if on_film:
		_transport()
	elif studio.frozen:
		var badge := Rect2(643,33,154,42)
		panel(badge,PLATE,10)
		for i in [0,1]:
			draw_rect(Rect2(661+i*8,46,4,16),TEAL)
		middle("世界已暂停",badge.grow_individual(-28,0,-5,0),18,TEAL,heavy)

func pointer(event: InputEvent) -> bool:
	if not event is InputEventMouse: return false
	var point: Vector2=event.position
	if studio.mode==studio.Mode.FILM and (scrubbing or TRANSPORT.has_point(point)):
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:
				saved_freeze=studio.frozen
				scrubbing=true
				studio.frozen=true
			elif scrubbing:
				_scrub(point.x)
				studio.frozen=saved_freeze
				scrubbing=false
				return true
		if scrubbing:
			_scrub(point.x)
			return true
	hover_time = clampf((point.x-RANGE.position.x)*24./RANGE.size.x,0.,23.99) if dragging or RANGE.has_point(point) else -1.
	if event is InputEventMouseButton and event.pressed and not dragging and not scrubbing:
		if album_open and ALBUM.has_point(point):
			if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				page=posmod(page+(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1),Book.PAGES)
			if event.button_index==MOUSE_BUTTON_LEFT:
				for i in Book.PAGES:
					if _tab_box(i).has_point(point):
						page=i
						return true
				for i in Book.COUNT:
					if _slot_box(i).has_point(point):
						album_open=false
						studio.frame_print(page*Book.COUNT+i)
						return true
			return true
		if event.button_index==MOUSE_BUTTON_LEFT and HELP.has_point(point):
			help_open=not help_open
			return true
		if help_open and Rect2(984,383,428,292).has_point(point): return true
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if not event.pressed:
			var used := dragging
			dragging=false
			return used
		if chart_open and INSET.has_point(point):
			var marker := _chosen(point)
			if marker!=-1:
				studio.place(marker)
				studio.present()
			else:
				var coords := (point-INSET.get_center())/INSET.size*1200.
				studio.jump_to(coords)
			chart_open=false
			return true
		if RANGE.grow(6).has_point(point):
			hover_time=clampf((point.x-RANGE.position.x)*24./RANGE.size.x,0.,23.99)
			dragging=true
		else:
			for item in buttons:
				if item[0].has_point(point):
					studio.act(item[1])
					return true
	if dragging:
		studio.set_hour(hover_time)
		return true
	return false
