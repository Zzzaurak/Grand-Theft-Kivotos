extends "res://src/ui/Page.gd"
const Finale = preload("res://src/ui/Finale.gd")
const SPAN := 21.0
const CAST := [["剧本与关卡","才羽小桃"],["美术与海报","才羽小绿"],["程序与调试","花冈柚子"],["首席测试员","天童爱丽丝"],["二号手柄","凯伊"]]
const SUPPORT := [["展会统筹","早濑优香"],["通关记录","生盐诺亚"],["技术支援","调月莉央"],["特别出演","便利屋 68"],["试玩队伍","基沃托斯全体学生"]]
const QUOTES := ["「第十条街了！怎么还没甩掉她！」","「明年的预算……真的翻倍了吗？」","「老师，接下来该你选角色啦！」"]
var finale := Finale.new()
var route := 0
var tint := GOLD
var from_archive := false
var done := false
var current_page := 0

func configure(value: String) -> void:
	subject = value
	route = Catalog.ENDINGS.find(subject)
	tint = [Color("ff87ac"),GOLD,TEAL][route]
	finale.ending = subject
	focus = "leave"
	add_child(finale)

func _process(dt: float) -> void:
	super(dt)
	if elapsed>=SPAN:
		accept("leave")
	elif int(elapsed/7.0)>current_page:
		current_page += 1
		app.sfx("star")

func _draw() -> void:
	targets.clear()
	panel(Rect2(0,0,1440,810),DARK)
	dots(Rect2(0,0,900,810),Color("233b5d"),18,1.3)
	slant(Rect2(-80,88,980,619),tint,155)
	slant(Rect2(-86,97,976,594),INK,155)
	draw_set_transform(Vector2(452,402),-.032)
	paper_box(Rect2(-411,-307,822,648))
	draw_texture_rect(finale.get_texture(),Rect2(-394,-290,788,539),false)
	label(QUOTES[route],-373,306,25,INK,643,HORIZONTAL_ALIGNMENT_LEFT,heavy)
	gamepad(Vector2(333,295),1.31,INK,tint)
	for side in [-1,1]:
		var p := Vector2(360*side,-278)
		draw_set_transform(Vector2(452,402)+p.rotated(-.032),.495*side)
		panel(Rect2(-73,-19,146,38),Color(tint,.9))
		for i in 4:
			slant(Rect2(-53+i*30,-18,14,36),Color(WHITE,.33),10)
	draw_set_transform(Vector2.ZERO)
	slant(Rect2(52,39,239,57),tint,11)
	middle("ENDING     "+["A","B","C"][route],Rect2(52,39,239,57),28,INK,latin)
	for i in 32:
		var y := fposmod(elapsed*(57+i%7*9)+i*109,882)-31.
		var x := 46+fposmod(i*197+sin(elapsed*1.6+i*.8)*29,826)
		if y>530 and y<762 or x<325 and y<113:
			continue
		if i%6==0:
			star(Vector2(x,y),11,tint,4,.32,.6*elapsed)
		else:
			draw_set_transform(Vector2(x,y),elapsed*2+i)
			panel(Rect2(-4,-7,8,14),[PINK,TEAL,GOLD,WHITE][i%4])
			draw_set_transform(Vector2.ZERO)
	var x0 := 930.0
	label("GRAND THEFT KIVOTOS",x0,99,19,tint,424,HORIZONTAL_ALIGNMENT_LEFT,latin)
	label(catalog.title(subject),x0,168,45,WHITE,435,HORIZONTAL_ALIGNMENT_LEFT,heavy)
	for i in 3:
		slant(Rect2(x0+21*i,196,16,6),[PINK,TEAL,GOLD][i],2)
	var time := fmod(elapsed,7.0)
	var dy := pow(1.0-minf(1,time*2.7),3)*37.0
	label(["游戏开发部","特别鸣谢","本次冒险"][current_page],x0,284+dy,30,tint,432,HORIZONTAL_ALIGNMENT_LEFT,heavy)
	var records := [["完成行动","%02d / %02d"%[board.history.cleared.size(),board.entries.size()]],["黄金卡带","%02d / 10"%board.history.tapes.size()],
		["结局手册","%02d / 03"%board.history.endings.size()],["KivoTok 热度",str(studio.clout)],["一号手柄","屏幕前的你"]]
	var rows: Array = [CAST,SUPPORT,records][current_page]
	for i in rows.size():
		var y := 351.+i*62+dy
		label(rows[i][0],x0,y,20,PALE,192)
		label(rows[i][1],x0+160,y,24,WHITE,276,HORIZONTAL_ALIGNMENT_RIGHT,heavy)
		draw_line(Vector2(x0,y+19),Vector2(x0+436,y+19),FADE,1.5)
	label("THANKS FOR PLAYING",x0,692,20,tint,222,HORIZONTAL_ALIGNMENT_LEFT,latin)
	chip("leave",menu("返回  {cancel}") if from_archive else menu("结算  {accept}"),Rect2(1181,659,187,52),false,WHITE,18)
	fill(Rect2(64,771,1310,6),elapsed/SPAN,tint)

func shortcut(code: int) -> bool:
	if code in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER,KEY_ESCAPE,KEY_BACKSPACE]:
		accept("leave")
	return true

func accept(_item: String) -> void:
	if not done:
		done = true
		app.after_credits(from_archive)
