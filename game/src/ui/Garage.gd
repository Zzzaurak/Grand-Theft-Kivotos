extends "res://src/ui/Page.gd"
const Ride = preload("res://src/world/Ride.gd")
const Showcase = preload("res://src/ui/Showcase.gd")
const FINISHES := Ride.VehicleModel.FINISHES
const CARS := ["light","heavy","van","patrol","car","bike"]
const INFO := ["佩洛洛主题车，轻巧灵活。","工程部的移动城堡。","脱离视线后更快摆脱低星追逐。","按 {horn} 拉响巡逻警笛。","贴地飞行的海岸常客。","轻便省油，骑行课的指定搭档。"]
var selected := 0
var preview := 0
var confirming := false
var display := Showcase.new()
var vehicle: String:
	get: return CARS[selected]
var fitted: String:
	get: return Ride.fitted(store.garage,vehicle)
var offer: Dictionary:
	get: return store.liveries[preview]

func configure(_value: String) -> void:
	add_child(display)
	var current: int = CARS.find(city.rides.current.kind) if city.rides.mounted() else -1
	if current>=0 and city.mission.allowed_vehicle(CARS[current]):
		_select(current)
		return
	for i in CARS.size():
		if city.mission.allowed_vehicle(CARS[i]):
			_select(i)
			return

func _select(index: int) -> void:
	selected = posmod(index,CARS.size())
	preview = 0
	for i in store.liveries.size():
		if store.liveries[i].livery==fitted:
			preview = i
	confirming = false
	focus = "drive"
	showing = 0
	if is_node_ready():
		_present()

func _ready() -> void:
	_present()

func _present() -> void:
	display.exhibit(vehicle,"ride")
	display.product.apply_finish(offer.livery)

func _preview(index: int) -> void:
	preview = posmod(index,store.liveries.size())
	confirming = false
	focus = "drive" if offer.livery==fitted else "fit"
	showing = 0
	app.sfx("tick")
	_present()

func _owned(style: String) -> bool:
	return style=="stock" or store.garage.any(func(row): return row.vehicle==vehicle and row.livery==style)

func _draw() -> void:
	head("工程部车库","MOTOR POOL    /    06",GOLD)
	for i in CARS.size():
		var kind: String = CARS[i]
		var permitted: bool = city.mission.allowed_vehicle(kind)
		var r := Rect2(56,143+i*94,389,81)
		var over := hit("select"+str(i),r)
		panel(r,GOLD if selected==i else DEEP,15,3 if over else 0,TEAL)
		label("%02d"%(i+1),80,r.position.y+50,21,INK if selected==i else GRAY,-1,HORIZONTAL_ALIGNMENT_LEFT,latin)
		label(Ride.INFO[kind][0],133,r.position.y+50,24,INK if selected==i else (WHITE if permitted else GRAY),224)
		if permitted:
			arrow(Vector2(403,r.position.y+41),8,INK if selected==i else TEAL)
		else:
			label("限行",379,r.position.y+48,17,INK if selected==i else GRAY)
	paper_box(Rect2(472,142,911,551),PAPER)
	var stats: Array = Ride.INFO[vehicle]
	dots(Rect2(490,156,504,311),Color("d0e0f6"),19,2.1)
	draw_circle(Vector2(753,307),154,WHITE)
	draw_texture_rect(display.get_texture(),Rect2(507,131,492,351),false)
	tag("ENGINEERING   /   0"+str(selected+1),Rect2(486,154,210,35),INK,WHITE)
	label(stats[0],1018,213,30,INK,327,HORIZONTAL_ALIGNMENT_LEFT,heavy)
	label(field(INFO[selected]),1019,250,17,BLUEGRAY,319)
	for i in 3:
		var ratio: float = stats[i+1]/[23.,460.,3.21][i]
		label(["速度","护盾","转向"][i],1020,301+i*38,17,BLUEGRAY)
		fill(Rect2(1075,289+i*38,248,11),ratio,BLUE,PALE)
	var installed: bool = offer.livery==fitted
	var owned := _owned(offer.livery)
	tag(("已装配    " if installed else "试色中    ")+FINISHES[offer.livery][0],Rect2(1014,403,319,38),TEAL if installed else GOLD)
	for i in store.liveries.size():
		_swatch(i)
	var caption := "已装配" if installed else ("免费换装" if owned else "购买并装配")
	if confirming:
		caption = "确认扣款  ¥ "+str(offer.price)
	var line := "当前装配    "+str(FINISHES[fitted][0])
	if confirming:
		line = "购买后剩余   ¥ "+str(studio.cash-offer.price)
	elif not owned and studio.cash<offer.price:
		line = "还差   ¥ "+str(offer.price-studio.cash)
	label(line,509,639,19,INK,282,HORIZONTAL_ALIGNMENT_LEFT,heavy)
	if installed or (not owned and studio.cash<offer.price):
		var disabled := Rect2(808,599,254,61)
		panel(disabled,PALE,13)
		middle("已装配" if installed else "经费不足",disabled,20,BLUEGRAY,heavy)
	else:
		button("fit",caption,Rect2(808,599,254,61),GOLD if confirming else TEAL,20)
	var drive := "马上出发" if installed else "沿用当前涂装出发"
	button("drive",drive if city.mission.allowed_vehicle(vehicle) else "限行中",Rect2(1083,599,263,61),GOLD)
	foot(menu("{w} / {s} 选车     {a} / {d} 试色     {accept} 确认     {space} 直接出发     {cancel} 取消或返回"))

func _swatch(i: int) -> void:
	var item: Dictionary = store.liveries[i]
	var palette: Array = FINISHES[item.livery]
	var r := Rect2(506+170*i,474,160,101)
	var hot := hit("wrap_"+str(i),r)
	var chosen := preview==i
	panel(r,INK if chosen else WHITE,12,3 if hot or chosen else 1,BLUE if hot or chosen else PALE)
	var x := r.position.x+12
	slant(Rect2(x,486,136,18),Color(palette[1]),6)
	for j in 2:
		slant(Rect2(x+84+j*18,486,12,18),Color(palette[2]),6)
	middle(palette[0],Rect2(x,509,136,28),18,WHITE if chosen else INK,heavy)
	var status := "已装配" if item.livery==fitted else ("免费切换" if _owned(item.livery) else "¥ "+str(item.price))
	middle(status,Rect2(x,539,136,23),16,TEAL if chosen else BLUEGRAY)

func shortcut(code: int) -> bool:
	match code:
		KEY_W,KEY_UP: _select(selected-1)
		KEY_S,KEY_DOWN: _select(selected+1)
		KEY_A,KEY_LEFT: _preview(preview-1)
		KEY_D,KEY_RIGHT: _preview(preview+1)
		KEY_Y,KEY_ESCAPE,KEY_BACKSPACE: accept("back")
		KEY_ENTER,KEY_KP_ENTER: accept("drive" if offer.livery==fitted else "fit")
		KEY_SPACE: accept("drive")
		_: return false
	return true

func accept(item: String) -> void:
	if item=="back" and (confirming or offer.livery!=fitted):
		_select(selected)
		return
	if navigate(item):
		return
	if item.begins_with("select"):
		_select(int(item.right(1)))
	elif item.begins_with("wrap_"):
		_preview(item.trim_prefix("wrap_").to_int())
	elif item=="fit":
		if offer.livery==fitted:
			say("本车已装配这款涂装。")
			return
		var buy := not _owned(offer.livery)
		if buy and studio.cash<offer.price:
			say("经费不足。完成委托或收集卡带可以赚取经费。")
			return
		if buy and not confirming:
			confirming = true
			focus = "fit"
			return
		confirming = false
		focus = "drive"
		app.fit_livery(vehicle,offer.livery,buy)
	elif item=="drive":
		if not city.mission.allowed_vehicle(vehicle):
			say("当前任务需要其他车型。")
		else:
			app.resume_world()
			city.rides.call_ride(vehicle)
