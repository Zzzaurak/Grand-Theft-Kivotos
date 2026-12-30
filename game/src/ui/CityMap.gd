extends "res://src/ui/Page.gd"
const REGIONS := ["sunny","abydos","gehenna","trinity","millennium","eridu","club"]
const AFTER := {"abydos":"M02","gehenna":"M03","trinity":"M05","millennium":"M10","eridu":"M15"}
const LOCAL := Rect2(55,144,554,554)
const MAGNIFICATION := [1.,2.,4.,8.]
var zoom := 0
var view := []
var closures := []
var indoor := false
var index := 0
var mobile := false
var outing := false
var pick := ""
var last_pin: Dictionary = {}

func configure(_value: String) -> void:
	mobile = not city.mission.active
	outing = not mobile and city.zone.bay!=null
	zoom=0
	view=city.zone.bay.bounds if city.zone.bay else []
	indoor=false
	_shade()
	index = maxi(0,REGIONS.find(city.zone.id))
	pick = city.zone.id
	focus = "enter" if mobile else "back"

func _shade() -> void:
	var bay = city.zone.bay
	if bay:
		closures=MAP.closures(view,bay.anchor,bay.access,LOCAL.grow(-27))
	elif city.zone.id=="club":
		closures=MAP.closures(District.Bay.Waterfront.chart(),Vector3.ZERO,board.access.districts,LOCAL.grow(-27))

func _draw() -> void:
	var outside: bool = city.zone.id=="club" and mobile and not indoor
	head("城市地图","SUMMER BAY    /    "+District.TITLES[city.zone.id] if outside or city.zone.bay else "KIVOTOS    /    "+District.TITLES[city.zone.id])
	if outside:
		MAP.club(self,city,LOCAL,pick)
	else:
		MAP.paint(self,city,LOCAL,true,view,pick if mobile else "")
	if city.zone.bay:
		var text := "全图" if zoom else "放大"
		chip("scale",text,Rect2(89,625,73,41),zoom>0,TEAL,16)
		if zoom and zoom<MAGNIFICATION.size()-1:
			chip("closer","＋",Rect2(168,625,41,41),false,TEAL,21)
	hit("location",LOCAL)
	if mobile:
		_travel()
		var help := "点击街区选择目的地    ·    {tab} 关闭" if outside else "点击地图设导航点    ·    {tab} 关闭"
		if city.zone.bay: help="滚轮缩放    ·    点击设置导航    ·    {tab} 关闭"
		foot(menu(help),"map")
	elif outing:
		_explore()
		foot(menu("可步行或驾车跨区    ·    选择地点设置导航    ·    任务中暂停快速旅行    ·    {tab} 返回"))
	else:
		_guide()
		foot(menu("本次行动限定在当前场景    ·    {tab} 返回"))

func _travel() -> void:
	var free: bool = pick in board.access.districts or pick=="club"
	var title: String = District.NAMES[pick]
	for i in REGIONS.size():
		var key: String = REGIONS[i]
		var unlocked: bool = key in board.access.districts or key=="club"
		var area := Rect2(639,145+i*71,281,61)
		var here: bool = key==city.zone.id
		var text: String = ("●   " if here else "")+District.NAMES[key]
		chip("zone_"+key,text,area,index==i,TEAL if unlocked else GRAY,20)
		if not unlocked:
			draw_circle(area.position+Vector2(20,30),4,PINK)
	if city.zone.id=="club":
		if indoor:
			chip("floor","海湾全图",Rect2(639,648,134,50),false,TEAL,18)
			chip("clear","清除导航",Rect2(786,648,134,50),false,TEAL,18)
		else:
			chip("floor","活动室平面图",Rect2(639,648,281,50))
	else:
		chip("clear","清除导航点",Rect2(639,648,281,50))
	paper_box(Rect2(948,145,435,551),PAPER)
	view_photo(pick,Rect2(963,162,405,228))
	tag(District.TITLES[pick],Rect2(954,362,239,39),BLUE,WHITE)
	label(title,978,442,31,INK,372,HORIZONTAL_ALIGNMENT_LEFT,heavy)
	if last_pin:
		label("导航至   "+last_pin.name,979,479,20,BLUEGRAY,367)
	elif pick=="club":
		label("任务、研发、陈列与复古街机",979,479,19,BLUEGRAY,367)
	else:
		var list: Array = catalog.contract.tapes.filter(func(t):return t.district==pick)
		var n := list.filter(func(t):return t.id in board.history.tapes).size()
		label("黄金卡带    "+str(n)+" / "+str(list.size()),979,479,20,BLUEGRAY,367)
	if free:
		var text := "返回游戏" if pick==city.zone.id else "前往这里"
		if city.zone.bay and pick!=city.zone.id and pick!="club":
			button("guide","开车导航",Rect2(978,599,172,65),GOLD,20)
			button("enter","快速前往",Rect2(1163,599,190,65),TEAL,20)
		else:
			button("enter",text,Rect2(979,599,374,65),TEAL)
	else:
		label("通关 "+AFTER[pick]+" 后开放",979,628,22,BLUEGRAY,360)
	var stops := []
	if city.zone.bay:
		for code in city.zone.bay.sites:
			if city.zone.bay.sites[code].a==pick:
				stops.append(code)
	if not city.zone.bay or not free or pick=="club":
		var legend := "在地图上选择街区，查看开放进度。"
		if indoor: legend="点击平面图设置室内导航点。"
		if city.zone.bay: legend="蓝星为主线，菱形为滨水街区。"
		label(legend,979,546,17,BLUEGRAY,376)
	else:
		var district = city.zone.bay.waterfront
		var away: float = city.crew.body.position.distance_to(district.stops[pick])
		var title_text := "%s     %d m"%[district.NAMES[pick],roundi(away)]
		chip("shore_"+pick,title_text,Rect2(978,495,374,42),false,TEAL,18)
		MAP._pier(self,Vector2(1000,516),9.,Color("90f5ff"))
		if not stops:
			label("沿青色路标穿过骑楼，前往河岸。",979,572,17,BLUEGRAY,376)
		for i in stops.size():
			var code: String = stops[i]
			var num: int = city.zone.bay.sites.keys().find(code)+1
			var width := 374.0 if stops.size()==1 else 182.0
			var text := "%02d  %s"%[num,city.zone.bay.sites[code].title]
			chip("site_"+code,text,Rect2(978+i*192,543,width,42),city.visited.has(code),TEAL,17)

func _explore() -> void:
	var m = city.mission
	var bay = city.zone.bay
	paper_box(Rect2(642,144,741,553),DEEP)
	view_photo(city.zone.id,Rect2(660,161,704,146),true)
	tag(catalog.code(m.key)+"  /  跨区行动",Rect2(651,272,228,45),GOLD)
	label(m.instruction,677,360,29,WHITE,640,HORIZONTAL_ALIGNMENT_LEFT,heavy)
	label(field(m.detail),679,396,19,PALE,641)
	label("海湾足迹  ·  本次探索   %d / %d"%[city.visited.size(),bay.sites.size()],679,443,19,TEAL,365)
	var destination: String = city.destination_name()
	if destination:
		label("导航至  "+destination,1017,443,18,GOLD,328,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in bay.sites.size():
		var code: String = bay.sites.keys()[i]
		var site: Dictionary = bay.sites[code]
		var unlocked: bool = site.a in bay.access
		var text := "%02d  %s"%[i+1,site.title if unlocked else "未开放"]
		var rect := Rect2(678+(i%3)*224,459+floori(i/3.0)*57,212,48)
		chip("site_"+code,text,rect,city.visited.has(code),TEAL if unlocked else GRAY,18)
	button("clear","跟踪任务",Rect2(679,605,286,60),GOLD,21)
	button("back","返回行动",Rect2(991,605,350,60),TEAL,21)

func _guide() -> void:
	var m = city.mission
	paper_box(Rect2(643,144,741,553),DEEP)
	view_photo(city.zone.id,Rect2(662,161,702,256),true)
	tag(catalog.code(m.key)+"  /  任务中",Rect2(652,378,205,47),GOLD)
	label(m.instruction,683,482,32,WHITE,655,HORIZONTAL_ALIGNMENT_LEFT,heavy)
	paragraph(field(m.detail),683,525,28,655,22,PALE)
	button("back","返回行动",Rect2(1032,603,307,64))

func _scale(step: int, cursor: Vector2) -> void:
	if not city.zone.bay: return
	var before := zoom
	zoom=clampi(zoom+step,0,MAGNIFICATION.size()-1)
	if before==zoom: return
	var all: Array=city.zone.bay.bounds
	if zoom==0:
		view=all
		_shade()
		return
	var chart := LOCAL.grow(-27)
	var here := MAP.inverse(cursor,view,chart)
	var anchor := ((cursor-chart.position)/chart.size).clamp(Vector2.ZERO,Vector2.ONE)
	var span: float=(all[1]-all[0])/MAGNIFICATION[zoom]
	var x := clampf(here.x-span*anchor.x,all[0],all[1]-span)
	var z := clampf(here.z-span*anchor.y,all[2],all[3]-span)
	view=[x,x+span,z,z+span]
	_shade()

func wheel(key: int) -> bool:
	var mouse := get_local_mouse_position()
	if not city.zone.bay or not LOCAL.has_point(mouse): return false
	if key!=MOUSE_BUTTON_WHEEL_UP and key!=MOUSE_BUTTON_WHEEL_DOWN: return false
	_scale(1 if key==MOUSE_BUTTON_WHEEL_UP else -1,mouse)
	return true

func mark_at(pointer: Vector2) -> void:
	if (not mobile and not outing) or not LOCAL.grow(-27).has_point(pointer):
		return
	var bay = city.zone.bay
	if city.zone.id=="club" and not indoor:
		var closest := INF
		for key in District.Bay.atlas.centers:
			var center := District.Bay._xyz(District.Bay.atlas.centers[key])
			var d := MAP.point(center,District.Bay.Waterfront.chart(),LOCAL.grow(-27)).distance_to(pointer)
			if d<closest:
				closest=d
				select(REGIONS.find(key))
		return
	var bounds: Array = view if bay else city.zone.layout.bounds
	var pos := MAP.inverse(pointer,bounds,LOCAL.grow(-27))
	var range_point := 12.0 if bay else 35.0
	last_pin={}
	if mobile:
		pick=city.zone.id
		index=REGIONS.find(pick)
	if bay:
		for code in bay.sites:
			var site: Dictionary = bay.sites[code]
			if MAP.in_view(site.at,bounds) and MAP.point(site.at,bounds,LOCAL.grow(-27)).distance_to(pointer)<13:
				_visit(code)
				return
		for key in bay.waterfront.stops:
			var spot: Vector3=bay.waterfront.stops[key]
			if key in bay.access and MAP.in_view(spot,bounds) and MAP.point(spot,bounds,LOCAL.grow(-27)).distance_to(pointer)<10:
				_shore(key)
				return
	for pin in (city.mission.pins if outing else city.roam.map_pins()):
		if bay and not outing and pin.action not in ["event","story","tape"]:
			continue
		if bay and not MAP.in_view(pin.at,bounds): continue
		var dist := MAP.point(pin.at,bounds,LOCAL.grow(-27)).distance_to(pointer)
		if dist<range_point:
			last_pin = pin
			pos = pin.at
			range_point = dist
	if bay:
		if not last_pin: pos=bay.map_position(pos)
		if not pos.is_finite() or bay.region(pos) not in bay.access or not bay.tile_at(pos) and not bay.valid(pos,0):
			say("请在已开放的街道、河岸或桥面设置导航点。")
			return
	var dest: Vector3=city.zone.safe_point(pos)
	if bay and (dest.distance_to(pos)>14 or not bay.route(city.zone,city.crew.body.position,dest)):
		say("这里没有通路，请在附近的街面重新标记。")
		return
	city.landmark = dest
	city.gps.update(1)
	say(field("已标记  ·  回到街区按 {lock} 朝向导航点。"))
	focus = "back" if outing else "enter"

func _shore(key: String) -> void:
	var bay=city.zone.bay
	if not bay or key not in bay.access or key not in bay.waterfront.stops: return
	city.landmark=bay.waterfront.stops[key]
	city.gps.update(1)
	app.back()

func _visit(code: String) -> void:
	var bay = city.zone.bay
	if not bay or not bay.sites.has(code):
		return
	var site: Dictionary = bay.sites[code]
	if site.a not in bay.access:
		say("继续推进主线后即可来到这里。")
		return
	city.landmark = site.at
	app.back()

func select(i: int) -> void:
	index = posmod(i,REGIONS.size())
	pick = REGIONS[index]
	last_pin = {}
	focus = "enter"

func shortcut(code: int) -> bool:
	if outing:
		if code in [KEY_M,KEY_TAB]:
			app.back()
			return true
		return false
	match code:
		KEY_M,KEY_TAB: app.back()
		KEY_W,KEY_UP,KEY_LEFT: select(index-1)
		KEY_S,KEY_DOWN,KEY_RIGHT: select(index+1)
		KEY_ENTER,KEY_SPACE,KEY_KP_ENTER: accept("enter" if mobile else "back")
		_: return false
	return true

func accept(item: String) -> void:
	if navigate(item):
		return
	if item=="scale" or item=="closer":
		var cursor := LOCAL.get_center()
		if not zoom and city.zone.bay:
			var at: Vector3=city.zone.bay.centers.get(pick,city.crew.body.position) if pick!=city.zone.id else city.crew.body.position
			cursor=MAP.point(at,view,LOCAL.grow(-27))
		_scale(-zoom if zoom and item=="scale" else 1,cursor)
	elif item=="chapter" and mobile and city.zone.bay and city.roam.chapter:
		city.landmark=city.roam.chapter.at
		city.gps.update(1)
		app.back()
	elif item=="floor" and city.zone.id=="club":
		indoor=not indoor
		select(REGIONS.find("club"))
	elif item.begins_with("shore_") and (outing or mobile):
		_shore(item.trim_prefix("shore_"))
	elif item.begins_with("site_") and (outing or mobile):
		_visit(item.trim_prefix("site_"))
	elif item.begins_with("zone_") and mobile:
		select(REGIONS.find(item.trim_prefix("zone_")))
	elif item=="location":
		mark_at(get_local_mouse_position())
	elif item=="guide" and mobile and city.zone.bay and pick in board.access.districts:
		city.landmark = city.zone.bay.centers[pick]+city.zone.bay.tiles[pick].point("start")
		app.back()
	elif item=="clear":
		city.landmark = Vector3.INF
		city.gps.update(1)
		last_pin = {}
		if outing:
			app.back()
	elif item=="enter" and mobile:
		if pick==city.zone.id:
			app.back()
		elif pick!="club" and not pick in board.access.districts:
			say("继续推进主线后即可来到这里。")
		elif city.patrol.stars==5 and pick!="eridu":
			say("五星追逐时请先前往零号废墟。")
		else:
			app.travel(pick)
