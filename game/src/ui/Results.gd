extends "res://src/ui/Page.gd"
var data := {}
var outcome := {}
var next := ""
var first := ""
var result := {}
var hero := ""
var destination := ""

func configure(_value: String) -> void:
	data = app.settlement
	result = data.result
	outcome = result.outcome
	next = catalog.recommended(board)
	destination = catalog.title(next)
	first = "首通" if result.first else "重玩"
	hero = city.crew.active.data.id+(" (Maid)" if city.crew.active.outfit else "")
	focus = "roam" if app.street_origin else "next"

func _draw() -> void:
	targets.clear()
	view_photo(city.zone.id,Rect2(0,0,1440,810))
	panel(Rect2(0,0,1440,810),Color("101c39ad"))
	var text: String = catalog.title(outcome.key)
	var end = outcome.ending
	var title := "行动成功" if end==null else "通关纪念"
	slant(Rect2(-62,38,745,106),GOLD,28)
	slant(Rect2(2,141,545,15),PINK,4)
	label(title,64,115,66,INK,397,HORIZONTAL_ALIGNMENT_LEFT,heavy,2,INK)
	label("CLEAR!",418,111,39,INK,195,HORIZONTAL_ALIGNMENT_LEFT,latin)
	wallet()
	slant(Rect2(68,193,606,58),INK,13)
	label(catalog.code(outcome.key)+"    "+text,101,233,29,WHITE,531,HORIZONTAL_ALIGNMENT_LEFT,heavy)
	if end:
		label("ENDING    /    "+catalog.title(end),92,303,27,GOLD,580,HORIZONTAL_ALIGNMENT_LEFT,heavy,7)
	else:
		var elapsed_seconds: int = floori(city.elapsed)
		label("%02d:%02d"%( [floori(elapsed_seconds/60.),elapsed_seconds%60] ),92,301,31,WHITE,171,HORIZONTAL_ALIGNMENT_LEFT,latin,6)
		label(Catalog.ROUTES[outcome.route],259,299,24,TEAL,363,HORIZONTAL_ALIGNMENT_LEFT,heavy,5)
	var scale_factor := clampf(elapsed*3.25,.1,1.0)
	var dy := pow(1-scale_factor,2)*120+sin(elapsed*3)*4
	photo(hero,Rect2(181,318+dy,330,330))
	var receipts := Rect2(717,137,649,498)
	paper_box(receipts,WHITE)
	tag("工作室结算单  /  "+first,Rect2(700,164,293,51),TEAL)
	label("SAVE  0"+str(app.session.slot)+"    #"+str(data.revision),1050,198,17,BLUEGRAY,274,HORIZONTAL_ALIGNMENT_RIGHT,latin)
	var factor := clampf(elapsed*1.93,0,1)
	label("经费",766,273,23,INK)
	label("+ ¥ "+str(roundi(result.reward.cash*factor)),890,282,37,BLUE,424,HORIZONTAL_ALIGNMENT_RIGHT,latin)
	label("KivoTok 热度",766,339,23,INK)
	label("+ "+str(roundi(result.reward.clout*factor)),971,345,34,PINK,343,HORIZONTAL_ALIGNMENT_RIGHT,latin)
	draw_dashed_line(Vector2(763,378),Vector2(1319,378),PALE,3,11)
	var clips: Array = outcome.highlights.map(func(x):return Catalog.HIGHLIGHTS[x])
	label("精彩瞬间",764,428,20,BLUEGRAY)
	label("  ·  ".join(clips) if clips else "平稳通关",898,428,20,INK,420,HORIZONTAL_ALIGNMENT_RIGHT)
	if city.mission.records:
		var rec: Dictionary = city.mission.records.back()
		label(rec.name+"   "+str(rec.score),762,469,18,BLUEGRAY,517)
	else:
		label("已通过 "+str(board.history.cleared.size())+" 项行动",763,469,18,BLUEGRAY)
	panel(Rect2(755,493,576,110),PAPER,14)
	var revealed := []
	for entry in data.unlocked:
		revealed.append(catalog.title(entry))
	label("新开放  × "+str(revealed.size()) if revealed else "已自动存档",773,532,20,BLUE)
	var message := "  ·  ".join(revealed.slice(0,3)) if revealed else "进度已同步到此档位，随时都能回来。"
	if end:
		message = field("通关沙盒已开放。漫游时按 {time} 调时间，{stars} 调星级。")
	if outcome.key=="m03" and catalog.available(board,"faust"):
		chip("faust","白子的邀请    /    F01  "+catalog.title("faust"),Rect2(771,543,542,46),true,GOLD,20)
	else:
		label(message,775,575,19,INK,536)
	var primary: String = "查看下一章" if not board.access.postgame and catalog.group(outcome.key)==0 else "任务白板"
	button("next",primary,Rect2(930,673,436,79),GOLD,27)
	button("studio","经费研发",Rect2(81,673,253,79),TEAL)
	button("roam","回到现场" if app.street_origin else "自由漫游",Rect2(350,673,261,79),TEAL)
	button("home","回到据点",Rect2(625,673,288,79),TEAL)
	for i in 41:
		var p := Vector2(fposmod(i*193.0+sin(elapsed*3+i)*17,1430.),fposmod(i*59+elapsed*(40+i%5*11),900)-40)
		if p.x<48 or p.x>1385 or p.y<35 or p.y>770 or p.x<688 and p.y<656 and p.y>294:
			draw_set_transform(p,i+elapsed*2.7)
			panel(Rect2(-4,-7,8,14),[PINK,TEAL,GOLD,WHITE][i%4])
	draw_set_transform(Vector2.ZERO)

func accept(item: String) -> void:
	match item:
		"studio": app.after_result("studio")
		"roam": app.after_result("city")
		"home","back": app.after_result("home")
		"next": app.after_result("board")
		"faust": app.after_result("faust")
