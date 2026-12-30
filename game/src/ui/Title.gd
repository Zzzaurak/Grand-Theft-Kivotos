extends "res://src/ui/Paper.gd"

var slot := 1
var present := false
var ready_to_play := true

func sync_slots() -> void:
	if app:
		present = app.session.slots.any(func(row): return int(row.slot)==slot)

func _draw() -> void:
	targets.clear()
	# Screen-printed cover on the left, live street on the right.
	var right := 612.0
	for band in [[right+30,INK],[right+24,WHITE],[right+14,GOLD],[right,BLUE],[right-8,INK]]:
		draw_colored_polygon(PackedVector2Array([Vector2.ZERO,Vector2(band[0],0),Vector2(band[0]-152,810),Vector2(0,810)]),band[1])
	dots(Rect2(7,8,425,800),Color("344666"),18,1.8)
	for i in 12:
		var y := 610.0+i*22
		draw_line(Vector2(0,y),Vector2(450-i*4, y-120),Color("2a4361"),3.5,true)
	for j in 3:
		slant(Rect2(465+j*25,32,18,24),[PINK,TEAL,GOLD][j],6)
	gamepad(Vector2(69,47),1.04,TEAL,INK)
	label("GAME DEVELOPMENT DEPT.",105,55,18,TEAL,-1,HORIZONTAL_ALIGNMENT_LEFT,latin)
	draw_set_transform(Vector2(42,160),-.092)
	for i in 3:
		var shadow := Vector2(0,[10,5,0][i])
		var edge: Color = [BLUE,WHITE,INK][i]
		var stroke: int = [17,13,9][i]
		label("侠盗",shadow.x+5,shadow.y+55,104,GOLD,-1,HORIZONTAL_ALIGNMENT_LEFT,heavy,stroke,edge)
		label("基沃托斯",shadow.x-4,shadow.y+161,106,WHITE,-1,HORIZONTAL_ALIGNMENT_LEFT,heavy,stroke,edge)
	draw_string_outline(heavy,Vector2(5,55),"侠盗",HORIZONTAL_ALIGNMENT_LEFT,-1,104,4,GOLD)
	draw_string_outline(heavy,Vector2(-4,161),"基沃托斯",HORIZONTAL_ALIGNMENT_LEFT,-1,106,4,WHITE)
	star(Vector2(270,-9),40,PINK,5,.53,.2)
	star(Vector2(270,-9),30,WHITE,5,.53,.2)
	star(Vector2(311,20),15,TEAL,4,.28)
	draw_arc(Vector2(411,-3),61,.05,PI+.05,38,TEAL,5,true)
	draw_arc(Vector2(411,-3),68,PI*.13,PI*.68,32,TEAL,3,true)
	slant(Rect2(4,194,424,38),PINK,12)
	label("G R A N D   T H E F T   K I V O T O S",20,221,17,WHITE,392,HORIZONTAL_ALIGNMENT_CENTER,latin)
	draw_set_transform(Vector2.ZERO)
	var primary := Rect2(48,437,396,80)
	var hot := hit("go",primary)
	var lifted := primary
	if hot:
		lifted.position += Vector2(5,-5)
	slant(Rect2(lifted.position+Vector2(1,8),lifted.size),PINK,16)
	slant(lifted,GOLD if hot else WHITE,16)
	var center := lifted.get_center()
	arrow(Vector2(lifted.position.x+43+sin(elapsed*5)*3,center.y),12,INK)
	label("继续游戏" if present else "开始游戏",lifted.position.x+78,center.y+12,33,INK,200,HORIZONTAL_ALIGNMENT_LEFT,heavy)
	panel(Rect2(lifted.end.x-96,center.y-15,62,30),INK,6)
	middle(menu("{accept}"),Rect2(lifted.end.x-96,center.y-15,62,30),13,WHITE,latin)
	for i in 3:
		var r := Rect2(52+i*127,547,119,50)
		var is_hot := hit("slot"+str(i+1),r)
		var active := slot==i+1
		panel(r,TEAL if active else FADE,10,2 if is_hot else 0,WHITE)
		middle("存档  0"+str(i+1),r,19,INK if active else PALE)
	for i in 2:
		var r := Rect2(52+192*i,620,180,51)
		var is_hot := hit(["settings","quit"][i],r)
		panel(r,WHITE if is_hot else FADE,10)
		middle(["操作与设置","退出游戏"][i],r,19,INK if is_hot else WHITE)
	if ready_to_play and app:
		var account: Dictionary = app.session.account
		var account_rect := Rect2(52,689,214,51)
		var hot_account := hit("account",account_rect)
		panel(account_rect,WHITE if hot_account else FADE,10)
		var role := "管理员" if account.role=="admin" else "账号"
		var caption := "游客  ·  登录 / 注册" if account.role=="guest" else role+"  ·  "+str(account.name)
		label(caption,67,722,18,INK if hot_account else TEAL,160)
		arrow(Vector2(244,715),8,INK if hot_account else TEAL)
		var stats := Rect2(278,689,146,51)
		var hot_stats := hit("career",stats)
		panel(stats,GOLD if hot_stats else FADE,10)
		star(Vector2(301,714),11,INK if hot_stats else GOLD,5,.53,-.32)
		label("生涯战绩",321,722,19,INK if hot_stats else WHITE,94)
	var camera := Rect2(52,751,372,43)
	var chosen := hit("tour",camera)
	panel(camera,TEAL if chosen else FADE,10)
	keycap(menu("{tour}"),65,758,57,WHITE)
	middle("海湾摄影    /    自由飞行",Rect2(130,752,281,41),20,INK if chosen else WHITE,heavy)
	slant(Rect2(1167,33,237,45),INK,10)
	draw_circle(Vector2(1197,55),6,TEAL)
	label("D.U.   晴空街区",1219,64,21,WHITE)
	for i in 19:
		var x := 585+posmod(i*197,859)
		var y := fposmod(i*59+elapsed*(23+i%4*6),893)-30
		var point := Vector2(x+sin(i+elapsed*2)*16,y)
		if y > 172 and y < 595 and x > 590 and x < 1370:
			continue
		if i%4==0:
			star(point,9+sin(elapsed*2+i)*3,WHITE,4,.21,.18)
		else:
			draw_set_transform(point,elapsed*1.6+i)
			draw_rect(Rect2(-4,-7,8,14),[PINK,TEAL,GOLD][i%3])
			draw_set_transform(Vector2.ZERO)
	var index: int = app.backdrop.index if app and app.backdrop else 0
	panel(Rect2(790,706,344,63),INK,17)
	for i in 2:
		var r := Rect2(798+i*280,714,48,47)
		var hot_button := hit("prev" if i==0 else "next",r)
		panel(r,WHITE if hot_button else FADE,12)
		middle(menu("{prev}") if i==0 else menu("{next}"),r,19,INK if hot_button else WHITE,latin)
	middle(Models.NAMES[index],Rect2(850,706,224,42),23,WHITE,heavy)
	for i in Models.CREW.size():
		var point := Vector2(918+i*22,756)
		draw_circle(point,5 if index==i else 3,Models.PALETTE[i] if index==i else GRAY)
	if not ready_to_play:
		label("正在读取玩家证…",52,713,17,TEAL)

func shortcut(key: int) -> bool:
	if key in [KEY_Q,KEY_E]:
		accept("prev" if key==KEY_Q else "next")
		return true
	if key >= KEY_1 and key <= KEY_3:
		choose("slot"+str(key-KEY_1+1))
		return true
	return false

func accept(id: String) -> void:
	if id in ["prev","next"]:
		app.backdrop.preview(app.backdrop.index+(-1 if id=="prev" else 1))
		app.sfx("switch")
		focus = "go"
	elif id.begins_with("slot"):
		slot = int(id.right(1))
		sync_slots()
		focus = "go"
	elif id == "go":
		app.enter_slot(slot)
	elif id == "tour":
		app.view_city()
	elif id == "career":
		app.open_panel("career","title")
	elif id == "account":
		app.open_panel("account","title")
	elif id == "settings":
		app.settings()
	elif id == "quit":
		app.close_game()
