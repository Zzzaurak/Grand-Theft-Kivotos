extends "res://src/ui/Page.gd"
var page := 0
var selection := 0
var profile: Array = []

func configure(value: String) -> void:
	focus = "shelf0"
	if value.begins_with("tape_"):
		page = 1
		focus = value
	profile = JSON.parse_string(FileAccess.get_file_as_string("res://data/crew.json"))

func _draw() -> void:
	head("游戏档案","PLAY!   /   COLLECTION",VIOLET)
	for i in 3:
		chip("shelf"+str(i),["结局手册","黄金卡带","队员资料"][i],Rect2(54+224*i,138,209,53),page==i)
	label("档位  0"+str(app.session.slot)+"    /    记录  "+str(app.session.revision),893,174,18,GRAY,474,HORIZONTAL_ALIGNMENT_RIGHT)
	match page:
		0: _endings()
		1: _tapes()
		2: _team()
	foot(menu("{tab} 切换档案      {left} {right} 选择")+(menu("      {accept} 放入卡带") if page==1 else ""),"archive")

func _endings() -> void:
	for i in 3:
		var ending: String = Catalog.ENDINGS[i]
		var unlocked: bool = ending in board.history.endings
		var ep: Dictionary = catalog.story[ending]
		var area := Rect2(55+i*449,217,431,473)
		var x := area.position.x
		var tone: Color = [Color("ff90b3"),GOLD,TEAL][i]
		paper_box(area,PAPER)
		panel(Rect2(x+13,230,405,129),tone,14)
		label(["A","B","C"][i],x+34,334,100,INK,-1,HORIZONTAL_ALIGNMENT_LEFT,latin)
		photo(ep.guest,Rect2(x+258,216,142,142))
		tag("已收录" if unlocked else "未收录",Rect2(x+130,246,113,36),INK,WHITE)
		label(ep.title,x+27,413,28,INK,378,HORIZONTAL_ALIGNMENT_LEFT,heavy)
		paragraph(ep.teaser,x+28,455,18,370,19,BLUEGRAY,27)
		var missing := []
		for row in board.premiere:
			if row.ending==ending:
				missing = row.missing
		if missing.is_empty():
			label("已满足全部条件",x+27,562,20,BLUEGRAY,369)
		else:
			var requirements: Array = missing.map(func(k):return Catalog.REQUIREMENTS[k])
			paragraph("还需  "+"、".join(requirements),x+27,527,22,374,17,Color("995079"),24)
		if unlocked:
			button("watch_"+ending,"回看片尾",Rect2(x+27,611,181,56),tone,20)
			button("ending_"+ending,"重玩验收",Rect2(x+220,611,181,56),tone,20)
		elif missing.is_empty():
			button("ending_"+ending,"去验收",Rect2(x+27,611,374,56),tone,20)
		else:
			tag("M25   /   验收之日",Rect2(x+27,610,369,57),PALE)

func _tapes() -> void:
	for i in catalog.contract.tapes.size():
		var tape: Dictionary = catalog.contract.tapes[i]
		var own: bool = tape.id in board.history.tapes
		var box := Rect2(54+i%5*269,218+floori(i/5.)*211,252,198)
		var hot := hit("tape_"+str(tape.id),box)
		panel(box,Color("284870") if hot else DEEP,14,4 if hot else 2,WHITE if hot else (GOLD if own else FADE))
		if own:
			arrow(box.position+Vector2(221,28),12,TEAL)
		var x := box.get_center().x
		var y := box.position.y
		panel(Rect2(x-39,y+15,78,78),GOLD if own else BLUEGRAY,9)
		panel(Rect2(x-31,y+22,62,47),INK,6)
		gamepad(Vector2(x,y+45),.84,TEAL if own else GRAY,INK)
		for a in 6:
			panel(Rect2(x-29+a*10,y+77,7,12),WHITE if own else GRAY,1)
		label("%02d"%(i+1),box.position.x+14,y+32,15,GRAY,-1,HORIZONTAL_ALIGNMENT_LEFT,latin)
		label(catalog.tapes[i].title if own else "未发现",x-112,y+133,21,WHITE if own else GRAY,224,HORIZONTAL_ALIGNMENT_CENTER)
		label(District.NAMES[tape.district],x-112,y+170,17,TEAL if own else GRAY,224,HORIZONTAL_ALIGNMENT_CENTER)
	label("点击卡带可听原声、读幕后对话。漫游地图上的金色标记就是卡带，集齐 10 张开放隐藏对决。",65,684,20,PALE,1269)

func _team() -> void:
	var hero: Dictionary = profile[selection]
	var available: bool = hero.id.to_lower() in board.access.party
	paper_box(Rect2(54,218,1329,466),PAPER)
	for i in 5:
		var rect := Rect2(85,242+i*85,226,73)
		chip("hero"+str(i),str(i+1)+"    "+Models.NAMES[i],rect,i==selection,Models.PALETTE[i],21)
	draw_circle(Vector2(568,449),201,Models.PALETTE[selection])
	photo(hero.id,Rect2(359,244,413,413))
	tag("在队" if available else "暂离",Rect2(823,259,135,43),TEAL if available else GRAY)
	label(hero.name,822,374,47,INK,451,HORIZONTAL_ALIGNMENT_LEFT,heavy)
	label(hero.skill,822,445,29,BLUE,492,HORIZONTAL_ALIGNMENT_LEFT,heavy)
	label(hero.note,822,494,23,INK,492)
	label("冷却 %d 秒    基础光环 %d    连发 %d 次"%[hero.cd,hero.hp,hero.max],822,561,20,BLUEGRAY,493)
	label(field("按 {skill} 使用，可切换队员接力发动。"),822,619,20,BLUEGRAY,494)

func switch_shelf(to: int) -> void:
	page = posmod(to,3)
	focus = "shelf"+str(page)
	if page==1:
		var first: int = 1 if not board.history.tapes else board.history.tapes.min()
		focus = "tape_"+str(first)

func shortcut(code: int) -> bool:
	if page==1 and code in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_A,KEY_D,KEY_W,KEY_S]:
		var move := 5 if code in [KEY_UP,KEY_DOWN,KEY_S,KEY_W] else 1
		if code in [KEY_UP,KEY_LEFT,KEY_A,KEY_W]:
			move *= -1
		var number := int(focus.trim_prefix("tape_")) if focus.begins_with("tape_") else 1
		focus = "tape_"+str(posmod(number+move-1,10)+1)
		app.sfx("tick")
		return true
	match code:
		KEY_TAB: switch_shelf(page+1)
		KEY_LEFT,KEY_RIGHT:
			var step := 1 if code==KEY_RIGHT else -1
			if page==2:
				selection = posmod(selection+step,5)
			else:
				switch_shelf(page+step)
		_: return false
	return true

func accept(item: String) -> void:
	if navigate(item):
		return
	if item.begins_with("shelf"):
		switch_shelf(int(item.right(1)))
	elif item.begins_with("tape_"):
		var number := int(item.trim_prefix("tape_"))
		if number in board.history.tapes:
			app.open_panel("tape",str(number))
		else:
			say("卡带尚未入库。在对应街区的漫游地图上寻找金色标记。")
	elif item.begins_with("hero"):
		selection = int(item.right(1))
	elif item.begins_with("watch_"):
		app.watch_credits(item.trim_prefix("watch_"))
	elif item.begins_with("ending_"):
		var ending := item.trim_prefix("ending_")
		var available: Dictionary = catalog.find_entry(board,"m25").choice.get("Available",{})
		for option in available.get("options",[]):
			if option.plan.Premiere.ending==ending:
				app.start(option.plan)
				return
