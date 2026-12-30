extends "res://src/ui/Page.gd"

const SECTIONS := ["生涯总览","最近行动","经费收支","成就名片"]
const COLORS := [Color("ff93b6"),TEAL,Color("ffb561"),Color("80ceff"),Color("c2a8ff")]
const REASONS := {"firstclear":"首通奖励","replay":"重玩补贴","tape":"黄金卡带","research":"研发投入","decor":"家具陈列","livery":"车库涂装"}
const TITLES := 3
var report := {}
var problem := ""
var tab := 0
var detail := -1
var scope := 0
var views := {}
var hero := 0
var badge := ""
var guest: bool:
	get: return app.session.account.role=="guest"

func present(data: Dictionary) -> void:
	report = data
	views = {0:report.overall}
	for row in report.slots:
		views[int(row.slot)] = row.stats
	scope = app.session.slot if subject=="pause" and views.has(app.session.slot) else 0
	hero = _hero(report.card)
	badge = report.card.badge if report.card.badge!=null else ""
	problem = ""
	focus = "tab0"

func saved(card: Dictionary) -> void:
	report.card = card
	say("名片已保存，所有档位共用。")

func _hero(card: Dictionary) -> int:
	return maxi(0,Models.CREW.find(String(card.hero).capitalize()))

func _draw() -> void:
	head("生涯战绩","PLAY!   /   PLAYER RECORDS",GOLD,false)
	if report.is_empty():
		if problem:
			middle(problem,Rect2(240,305,960,75),25,WHITE)
			button("retry","重新读取",Rect2(545,416,350,65),TEAL)
		foot(menu("{cancel} 返回"))
		return
	if detail>=0:
		_detail(views[scope].recent[detail])
		foot(menu("{prev} / {next} 上一局 / 下一局     {cancel} 返回记录"))
		return
	for i in SECTIONS.size():
		chip("tab"+str(i),SECTIONS[i],Rect2(54+i*157,138,144,53),i==tab,GOLD,20)
	if tab==TITLES:
		var unlocked := earned()
		label("全档位共享     /     已获得  %d  个称号"%unlocked,785,174,20,TEAL,592,HORIZONTAL_ALIGNMENT_RIGHT,heavy)
	else:
		_scope()
	_card()
	var view: Dictionary = views[scope]
	match tab:
		0: _summary(view)
		1: _activities(view.recent)
		2: _money(view.economy)
		TITLES: _badges()
	var help := menu("{tab} 切换分类     {prev} / {next} 切换档位     {cancel} 返回")
	if tab==TITLES:
		help = menu("{tab} 切换分类     {prev} / {next} 预览头像     {accept} 选择     {cancel} 返回")
	foot(help)
	if tab in [0,2] and scope==0:
		label("跨档合计仅供查看，经费按档位独立使用。",55,777,17,GRAY,639)

func earned() -> int:
	return report.achievements.filter(func(item):return item.unlocked).size()

func _scope() -> void:
	for i in 4:
		var box := Rect2(794+i*149,140,138,49)
		var text := "全部档位" if i==0 else "存档  0"+str(i)
		if views.has(i):
			chip("scope"+str(i),text,box,i==scope,TEAL,18)
		else:
			panel(box,DARK,10)
			middle(text,box,17,BLUEGRAY)

func _card() -> void:
	var editing := tab==TITLES
	var selected := hero if editing else _hero(report.card)
	var title: String = badge if editing else (report.card.badge if report.card.badge!=null else "")
	var tint: Color = COLORS[selected]
	paper_box(Rect2(54,216,348,483),BLUE)
	dots(Rect2(68,230,313,447),Color("367def"),16,1.3)
	tag("PLAYER   /   ID",Rect2(42,241,182,39),GOLD)
	for i in 3:
		slant(Rect2(307+i*21,250,15,14),[TEAL,GOLD,PINK][i],4)
	draw_circle(Vector2(228,395),100,tint)
	draw_arc(Vector2(228,395),108,-1.1,2.32,48,WHITE,3,true)
	draw_arc(Vector2(228,395),108,2.51,4.59,32,INK,3,true)
	star(Vector2(118,339),19,GOLD,4,.36)
	star(Vector2(337,443),13,WHITE,4,.33,.2)
	photo(Models.CREW[selected],Rect2(116,282,224,224))
	var player: String = "本机游客" if guest else app.session.account.name
	middle(player,Rect2(75,513,306,44),26,WHITE,heavy)
	tag(Catalog.BADGES[title][0] if title else "游戏开发部",Rect2(104,565,248,39),tint)
	if editing:
		for i in 5:
			var area := Rect2(81+i*60,624,54,54)
			var hot := hit("hero"+str(i),area)
			panel(area,COLORS[i] if i==selected else Color("1a4fba"),12,3 if hot or i==selected else 0,GOLD if hot else WHITE)
			photo(Models.CREW[i],area.grow(-3))
	else:
		button("tab3_card","成就与名片    %d / %d"%[earned(),report.achievements.size()],Rect2(79,623,298,53),GOLD,19)

func _summary(view: Dictionary) -> void:
	var progress: Dictionary = view.progress
	paper_box(Rect2(426,216,956,231),PAPER)
	var center := Vector2(561,331)
	var complete: Dictionary = progress.activities
	var ratio := float(complete.current)/maxi(1,complete.target)
	draw_arc(center,83,0,TAU,90,PALE,15,true)
	if ratio>0:
		draw_arc(center,83,-PI/2,-PI/2+TAU*ratio,90,BLUE,15,true)
		draw_circle(center+Vector2.UP.rotated(TAU*ratio)*83,8.0,BLUE)
	middle("%d%%"%roundi(ratio*100),Rect2(488,286,146,62),43,INK,latin)
	middle("活动  %d / %d"%[complete.current,complete.target],Rect2(484,351,154,32),17,BLUEGRAY,heavy)
	for i in 3:
		var item: Dictionary = [progress.mainStory,progress.tapes,progress.endings][i]
		var y := 256+i*60
		label(["主线进度","黄金卡带","结局收录"][i],719,y+13,21,INK,177,HORIZONTAL_ALIGNMENT_LEFT,heavy)
		label("%02d   /   %02d"%[item.current,item.target],1146,y+13,20,INK,186,HORIZONTAL_ALIGNMENT_RIGHT,latin)
		fill(Rect2(719,y+25,613,11),float(item.current)/maxi(1,item.target),[BLUE,Color("e2a029"),PINK][i],Color("d8e4f5"))
	var runs: Dictionary = view.runs
	paper_box(Rect2(426,469,551,230),DEEP)
	tag("行动统计",Rect2(414,488,145,40),TEAL)
	label("已完成  %d  局"%runs.settled,593,519,24,WHITE,353,HORIZONTAL_ALIGNMENT_RIGHT,heavy)
	for i in 4:
		var x := 449+i*127
		middle(["首通","重玩","进行中","已放弃"][i],Rect2(x,546,121,30),18,PALE)
		middle(str([runs.firstClears,runs.replays,runs.active,runs.abandoned][i]),Rect2(x,574,121,47),31,WHITE,latin)
	draw_line(Vector2(449,635),Vector2(950,635),FADE.lightened(.17),2)
	label("劫案    智取  %d      强攻  %d      临场改线  %d"%[runs.quiet,runs.loud,runs.diverted],461,673,18,TEAL,481)
	var flow: Dictionary = view.economy
	paper_box(Rect2(999,469,383,230),GOLD)
	label("经费结余",1030,518,22,INK,-1,HORIZONTAL_ALIGNMENT_LEFT,heavy)
	label("¥ "+str(flow.balance),1028,582,45,INK,320,HORIZONTAL_ALIGNMENT_LEFT,latin)
	draw_line(Vector2(1031,609),Vector2(1347,609),Color("edb927"),2)
	star(Vector2(1045,653),14,INK)
	label("累计热度",1071,660,19,INK)
	label(str(flow.clout),1185,663,24,INK,160,HORIZONTAL_ALIGNMENT_RIGHT,latin)

func _activities(rows: Array) -> void:
	paper_box(Rect2(426,216,956,483),PAPER)
	tag("最近 7 次出发",Rect2(412,237,225,44),TEAL)
	label("按出发时间排序    /    选择一行查看详情",897,269,17,BLUEGRAY,449,HORIZONTAL_ALIGNMENT_RIGHT)
	var x := [453,614,701,1059,1210]
	for i in 5:
		label(["出发时间","档位","行动","结果","经费"][i],x[i],316,17,BLUEGRAY,136,HORIZONTAL_ALIGNMENT_RIGHT if i==4 else HORIZONTAL_ALIGNMENT_LEFT)
	if rows.is_empty():
		middle("还没有出发记录。去白板挑一项行动吧！",Rect2(498,433,811,67),22,BLUEGRAY)
		return
	var bias := int(Time.get_time_zone_from_system().bias)*60
	for i in rows.size():
		var row: Dictionary = rows[i]
		var y := 351+i*49
		var r := Rect2(443,y-21,920,46)
		if hit("entry"+str(i),r):
			panel(r,Color("ccedff"),9)
		var date := Time.get_datetime_dict_from_unix_time(int(row.startedAtMs/1000.0)+bias)
		var outcome: Dictionary = row.outcome
		var active := outcome.has("Active")
		var state := "进行中" if active else "已放弃"
		var shade := GOLD if active else Color("d7e2f3")
		var gain := "—"
		var title: String = catalog.title(row.key)
		if outcome.has("Settled"):
			var result: Dictionary = outcome.Settled.result
			var detail: Dictionary = result.outcome
			state = "首通" if result.first else "重玩"
			shade = TEAL if result.first else PALE
			gain = "+ "+str(result.reward.cash)
			if detail.ending:
				title = catalog.title(detail.ending)
			elif detail.route!="standard":
				state += " · "+str({"quiet":"智取","loud":"强攻","diverted":"改线"}[detail.route])
		draw_line(Vector2(450,y-23),Vector2(1351,y-23),Color("d6e1ef"),1.5)
		label("%02d/%02d  %02d:%02d"%[date.month,date.day,date.hour,date.minute],x[0],y+9,17,BLUEGRAY,147,HORIZONTAL_ALIGNMENT_LEFT,latin)
		label("0"+str(row.slot),x[1]+6,y+9,18,BLUE,54,HORIZONTAL_ALIGNMENT_LEFT,latin)
		label(catalog.code(row.key)+"  "+title,x[2],y+9,18,INK,340,HORIZONTAL_ALIGNMENT_LEFT,heavy)
		panel(Rect2(x[3]-4,y-14,133,32),shade,8)
		middle(state,Rect2(x[3]-4,y-14,133,32),16,INK,heavy)
		label(gain,x[4],y+9,19,INK,136,HORIZONTAL_ALIGNMENT_RIGHT,latin)

func _detail(row: Dictionary) -> void:
	var rows: Array = views[scope].recent
	var date := Time.get_datetime_dict_from_unix_time(int(row.startedAtMs/1000.0)+int(Time.get_time_zone_from_system().bias)*60)
	var stamp := "%04d / %02d / %02d   %02d:%02d"%[date.year,date.month,date.day,date.hour,date.minute]
	var result: Dictionary = row.outcome.get("Settled",{}).get("result",{})
	var active: bool = row.outcome.has("Active")
	var name: String = catalog.title(row.key)
	var route := "进行中" if active else "已放弃"
	if result:
		route = Catalog.ROUTES[result.outcome.route]
		if result.outcome.ending:
			name = catalog.title(result.outcome.ending)
			route = "验收结局"
	paper_box(Rect2(118,155,1204,478),PAPER)
	var district: String = catalog.zone(row.key)
	view_photo(district,Rect2(144,183,537,300),true)
	panel(Rect2(144,183,537,300),Color("14234025"))
	tag("存档  0%d    /    "%row.slot+catalog.code(row.key),Rect2(92,204,219,45),GOLD)
	photo(catalog.story[row.key].guest,Rect2(338,195,288,288))
	tag(District.NAMES[district],Rect2(132,435,254,42),INK,WHITE)
	label("出发时间",148,532,18,BLUEGRAY)
	label(stamp,146,580,27,INK,539,HORIZONTAL_ALIGNMENT_LEFT,latin)
	label("行动详情     /     %02d   OF   %02d"%[detail+1,rows.size()],731,212,19,BLUEGRAY,525,HORIZONTAL_ALIGNMENT_LEFT,heavy)
	label(name,729,275,32,INK,538,HORIZONTAL_ALIGNMENT_LEFT,heavy)
	tag(route,Rect2(730,302,241,43),TEAL if result else GOLD)
	draw_dashed_line(Vector2(730,373),Vector2(1260,373),PALE,3,11)
	if result:
		tag("首通" if result.first else "重玩",Rect2(983,302,130,43),GOLD)
		label("经费",731,422,20,INK)
		label("+ ¥ "+str(result.reward.cash),918,427,31,BLUE,340,HORIZONTAL_ALIGNMENT_RIGHT,latin)
		label("KivoTok 热度",731,475,20,INK)
		label("+ "+str(result.reward.clout),918,480,31,PINK,340,HORIZONTAL_ALIGNMENT_RIGHT,latin)
		label("精彩瞬间",731,533,18,BLUEGRAY)
		var highlights: Array = result.outcome.highlights.map(func(h):return Catalog.HIGHLIGHTS[h])
		label("  ·  ".join(highlights) if highlights else "平稳通关",731,577,22,INK,530,HORIZONTAL_ALIGNMENT_LEFT,heavy)
	else:
		paragraph("本局尚未结算。进入原档位可以从本局起点继续。" if active else "本局已经放弃，未获得奖励。此前入账的经费不受影响。",730,432,21,510,23,BLUEGRAY,40)
	if rows.size()>1:
		chip("prior",menu("{prev}   上一局"),Rect2(118,652,226,52))
		chip("later",menu("{next}   下一局"),Rect2(369,652,226,52))
	button("list","返回记录",Rect2(1056,651,266,52),GOLD,21)

func _cycle(direction: int) -> void:
	detail = posmod(detail+direction,views[scope].recent.size())
	app.sfx("tick")

func _money(flow: Dictionary) -> void:
	for i in 3:
		var x := 426+i*323
		paper_box(Rect2(x,216,310,128),[TEAL,Color("ff99b0"),GOLD][i])
		label(["累计收入","累计支出","经费结余"][i],x+24,258,20,INK,-1,HORIZONTAL_ALIGNMENT_LEFT,heavy)
		label("¥ "+str([flow.income,flow.spent,flow.balance][i]),x+23,318,36,INK,266,HORIZONTAL_ALIGNMENT_LEFT,latin)
	var totals := {}
	for entry in flow.breakdown:
		totals[entry.reason] = entry.change
	for i in 2:
		var x := 426+i*488
		paper_box(Rect2(x,367,468,332),PAPER)
		tag("收入来源" if i==0 else "支出去向",Rect2(x-10,386,192,42),TEAL if i==0 else Color("ff99b0"))
		var reasons := ["firstclear","replay","tape"] if i==0 else ["research","decor","livery"]
		var total: int = flow.income if i==0 else flow.spent
		for j in 3:
			var y := 475+j*80
			var amount := absi(int(totals[reasons[j]]))
			label(REASONS[reasons[j]],x+31,y,20,INK,160,HORIZONTAL_ALIGNMENT_LEFT,heavy)
			label("¥ "+str(amount),x+188,y,21,INK,246,HORIZONTAL_ALIGNMENT_RIGHT,latin)
			fill(Rect2(x+32,y+17,403,12),float(amount)/maxi(1,total),BLUE if i==0 else PINK,Color("d8e4f5"))

func _badges() -> void:
	for i in report.achievements.size():
		var item: Dictionary = report.achievements[i]
		var selected: bool = item.badge==badge
		var r := Rect2(426+242*(i%4),216+187*floori(i/4.),230,173)
		var x := r.position.x
		var y := r.position.y
		var hot := hit("badge"+str(i),r)
		var tone: Color = COLORS[i%5] if item.unlocked else BLUEGRAY
		panel(r,WHITE if item.unlocked else DEEP,17,4 if selected or hot else 0,GOLD if selected else TEAL)
		var medal := Vector2(x+35,y+40)
		for sign_x in [-1,1]:
			slant(Rect2(medal+Vector2(sign_x*6-6,5),Vector2(12,20)),tone,sign_x*3)
		draw_circle(medal,18,INK)
		star(medal,13,GOLD if item.unlocked else BLUEGRAY)
		var ink := INK if item.unlocked else PALE
		var titles: Array = Catalog.BADGES[item.badge]
		label(titles[0],x+63,y+48,20,ink,151,HORIZONTAL_ALIGNMENT_LEFT,heavy)
		label(titles[1],x+18,y+91,16,BLUEGRAY if item.unlocked else GRAY,195)
		var progress: Dictionary = item.progress
		fill(Rect2(x+18,y+108,194,8),float(progress.current)/maxi(1,progress.target),BLUE if item.unlocked else tone,PALE if item.unlocked else DARK)
		label(("已选择" if selected else "已获得") if item.unlocked else "进度",x+18,y+148,15,BLUE if item.unlocked else GRAY)
		label("%d / %d"%[progress.current,progress.target],x+80,y+148,16,ink,132,HORIZONTAL_ALIGNMENT_RIGHT,latin)
	if guest:
		label("游客也会记录成就。注册并绑定进度后即可保存名片。",434,645,20,PALE,910)
	else:
		label("点选称号，选择左侧头像，保存后在账号页展示。",429,648,18,PALE,453)
		chip("remove","摘下称号",Rect2(912,607,178,63),false,PALE,20)
		button("save","保存名片",Rect2(1107,607,275,63),GOLD,22)

func change_tab(next: int) -> void:
	tab = posmod(next,SECTIONS.size())
	focus = "tab"+str(tab)
	showing = 0

func shortcut(code: int) -> bool:
	if report.is_empty():
		return false
	if detail>=0:
		if code in [KEY_Q,KEY_LEFT,KEY_A,KEY_E,KEY_RIGHT,KEY_D]:
			_cycle(-1 if code in [KEY_Q,KEY_LEFT,KEY_A] else 1)
			return true
		return false
	if code==KEY_TAB:
		change_tab(tab+(-1 if app.keys.down(Keys.MENU,KEY_SHIFT) else 1))
	elif code in [KEY_Q,KEY_E]:
		var step := -1 if code==KEY_Q else 1
		if tab==TITLES:
			hero = posmod(hero+step,Models.CREW.size())
			focus = "hero"+str(hero)
		else:
			var options := views.keys()
			scope = options[posmod(options.find(scope)+step,options.size())]
			focus = "scope"+str(scope)
	else:
		return false
	app.sfx("tick")
	return true

func accept(item: String) -> void:
	if item in ["back","list"] and detail>=0:
		focus = "entry"+str(detail)
		detail = -1
	elif item in ["prior","later"]:
		_cycle(-1 if item=="prior" else 1)
	elif item.begins_with("entry"):
		detail = int(item.trim_prefix("entry"))
		focus = "list"
	elif item=="back":
		app.back()
	elif item=="retry":
		app.refresh_career()
	elif report.is_empty():
		return
	elif item=="tab3_card":
		change_tab(TITLES)
	elif item.begins_with("tab"):
		change_tab(int(item.trim_prefix("tab")))
	elif item.begins_with("scope"):
		var index := int(item.trim_prefix("scope"))
		if views.has(index):
			scope = index
	elif item.begins_with("hero"):
		hero = int(item.trim_prefix("hero"))
	elif item.begins_with("badge"):
		var achievement: Dictionary = report.achievements[int(item.trim_prefix("badge"))]
		if achievement.unlocked:
			badge = "" if badge==achievement.badge else achievement.badge
		else:
			say("尚未获得  ·  "+Catalog.BADGES[achievement.badge][1])
	elif item=="remove":
		badge = ""
	elif item=="save" and not guest:
		app.update_card(Models.CREW[hero].to_lower(),badge)
