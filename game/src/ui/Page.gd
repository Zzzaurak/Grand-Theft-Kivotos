extends "res://src/ui/Paper.gd"

const District = preload("res://src/world/District.gd")
const Catalog = preload("res://src/Catalog.gd")
const MAP = preload("res://src/ui/Cartography.gd")
const DARK := Color("0d1931")
const DEEP := Color("172e52")
const VIOLET := Color("9186ff")
const PAPER := Color("eef3fb")
const BLUEGRAY := Color("50709a")
const TABS := ["board","map","studio","decor","archive"]
const CAPTIONS := ["任务白板","城市地图","工作台","家具店","游戏档案"]
var subject := ""
var id := ""
var place_images := {}
var showing := 0.0
var info := ""
var board: Dictionary:
	get: return app.session.board
var store: Dictionary:
	get: return app.session.workshop
var studio: Dictionary:
	get: return app.session.workshop.studio
var city:
	get: return app.world
var catalog:
	get: return app.catalog

func configure(value: String) -> void:
	subject = value

func _process(dt: float) -> void:
	super(dt)
	showing = maxf(0,showing-dt)

func say(message: String) -> void:
	info = message
	showing = 2.82

func head(title: String, subtitle: String, color := TEAL, show_wallet := true) -> void:
	targets.clear()
	panel(Rect2(0,0,1440,810),Color("0c1932ed"))
	for i in 12:
		var y := 99.0+i*24
		draw_line(Vector2(925,0),Vector2(1440,y),Color("1c3455"),3,true)
	dots(Rect2(0,115,1420,690),Color("2a4361"),20,1.35)
	slant(Rect2(-28,29,443,77),color,22)
	slant(Rect2(-27,96,358,11),PINK,4)
	gamepad(Vector2(61,67),1.25,INK,color)
	label(title,106,82,40,INK,263,HORIZONTAL_ALIGNMENT_LEFT,heavy)
	label(subtitle,431,70,20,PALE,473,HORIZONTAL_ALIGNMENT_LEFT,latin)
	for i in 3:
		slant(Rect2(428+i*21,88,16,6),[TEAL,GOLD,PINK][i],2)
	if show_wallet and app.session.slot>0:
		wallet()
	if hit("back",Rect2(1256,40,125,52)):
		panel(Rect2(1256,40,125,52),WHITE,13)
		label("返回",1322,74,19,INK)
	else:
		panel(Rect2(1256,40,125,52),FADE,13)
		label("返回",1322,74,19,WHITE)
	keycap(menu("{cancel}"),1268,52,47,PALE)

func wallet() -> void:
	panel(Rect2(927,42,307,47),DARK,17,2,FADE)
	label("¥",950,74,23,GOLD,-1,HORIZONTAL_ALIGNMENT_LEFT,latin)
	label(str(studio.cash),977,74,22,WHITE,93,HORIZONTAL_ALIGNMENT_LEFT,latin)
	star(Vector2(1096,65),12,PINK,4)
	label(str(studio.clout),1118,74,22,WHITE,94,HORIZONTAL_ALIGNMENT_LEFT,latin)

func foot(text: String, tab := "") -> void:
	panel(Rect2(0,729,1440,81),DARK)
	draw_line(Vector2(32,729),Vector2(1408,729),FADE,2)
	if tab:
		for i in TABS.size():
			var r := Rect2(54+i*156,746,144,46)
			var hot := hit("go_"+TABS[i],r)
			var active: bool = tab==TABS[i]
			if hot or active:
				slant(r,TEAL if active else WHITE,9)
			middle(CAPTIONS[i],r,19,INK if active or hot else PALE)
	label(text,856 if tab else 50,776,17,GRAY,523 if tab else 1324,HORIZONTAL_ALIGNMENT_RIGHT)
	if showing>0 and info:
		var width := minf(885,maxf(323,font.get_string_size(info,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+71))
		var r := Rect2(720-width*.5,654,width,58)
		panel(r,INK,15,3,GOLD)
		middle(info,r.grow_individual(-17,0,-17,0),20,GOLD,heavy)

func navigate(item: String) -> bool:
	if item=="back":
		app.back()
		return true
	if item.begins_with("go_"):
		app.open_panel(item.trim_prefix("go_"))
		return true
	return false

func view_photo(area: String, r: Rect2, crop := false) -> void:
	if not place_images.has(area):
		place_images[area] = load("res://assets/postcards/"+area+".png")
	var image: Texture2D = place_images[area]
	if not image:
		return
	var actual := image.get_size()
	if crop:
		var scale_factor := maxf(r.size.x/actual.x,r.size.y/actual.y)
		var clip := r.size/scale_factor
		draw_texture_rect_region(image,r,Rect2((actual-clip)*.5,clip))
	else:
		draw_texture_rect(image,r,false)

func tag(text: String, r: Rect2, color := TEAL, ink := INK) -> void:
	slant(r,color,7)
	middle(text,r.grow_individual(-9,0,-9,0),17,ink,heavy)

func fill(r: Rect2, p: float, color := TEAL, track := FADE) -> void:
	panel(r,track,5)
	if p>0:
		panel(Rect2(r.position,Vector2(maxf(3,r.size.x*minf(1,p)),r.size.y)),color,5)

func split_text(value: String, n: int) -> Array:
	var result := []
	var tail := value
	while tail.length()>n:
		var i := n
		if "，。！、？）」”’".contains(tail[n]):
			i += 1
		result.append(tail.left(i))
		tail = tail.substr(i)
	result.append(tail)
	return result

func paragraph(value: String, x: float, y: float, chars: int, width: float, size := 21, ink := INK, height := 31) -> void:
	for line in split_text(value,chars):
		label(line,x,y,size,ink,width)
		y += height

func paper_box(r: Rect2, color := WHITE) -> void:
	panel(Rect2(r.position+Vector2(0,6),r.size),DARK,22)
	panel(r,color,22)

func chip(key: String, text: String, r: Rect2, active := false, tint := TEAL, size := 18) -> void:
	var over := hit(key,r)
	panel(r,tint if active else (WHITE if over else FADE),10,2 if over else 0,GOLD)
	middle(text,r.grow_individual(-8,0,-8,0),size,INK if active or over else PALE,heavy)
