extends "res://src/ui/Page.gd"

const ROWS := 7
const STEP_TITLES := {
	"rally":"星靶接力","drive":"街区驾驶","boss":"首领对决","swap":"小队换人","sprint":"冲刺","wave":"表演赛",
	"stars":"十二星靶","meet":"会合","duel":"一对一","bike":"单车","circuit":"绕城赛","photo":"拍照",
	"ride":"取车","race":"竞速","escape":"撤离","paint":"喷漆","drift":"漂移","puzzle":"解谜","tag":"涂鸦",
	"collect":"收集","escort":"护送","chase":"追逐","snipe":"精准挑战","defend":"守护","reach":"抵达",
	"signal":"接通信号","evade":"闪避","recall":"回忆","relay":"中继","sync":"同步","bridge":"跨海",
	"split":"三线协同","break":"破盾","patch":"修复","finale":"五人连携","cabinet":"像素街机","jump":"飞跃",
	"stealth":"潜行","disguise":"换装","convoy":"车队","mask":"蒙面","vault":"金库"
}
var group := 0
var rows := []
var offset := 0
var route := 0
var choice := {}
var selected := {}
var selected_index := 0
var cleared := []
var ready_to_start := false

func configure(value: String) -> void:
	subject = value if value and catalog.story.has(value) else catalog.recommended(board)
	group = catalog.group(subject)
	cleared = board.history.cleared
	filter(group,subject)
	focus = "begin" if ready_to_start else "row_"+subject

func filter(category: int, select := "") -> void:
	group = category
	rows = board.entries.filter(func(item):return catalog.group(item.key)==group)
	offset = 0
	var n := 0
	for i in rows.size():
		if select and rows[i].key==select:
			n = i
			break
		if not select and rows[i].choice.has("Available") and rows[i].key not in cleared:
			n = i
			break
	select_at(n)

func select_at(idx: int) -> void:
	selected_index = posmod(idx,rows.size())
	selected = rows[selected_index]
	subject = selected.key
	choice = selected.choice
	ready_to_start = choice.has("Available")
	offset = clampi(offset,maxi(0,selected_index-ROWS+1),mini(maxi(0,rows.size()-ROWS),selected_index))
	route = 0
	focus = "row_"+subject

func _draw() -> void:
	if not selected:
		return
	head("任务白板","MISSION BOARD    /    "+str(cleared.size())+"  OF  "+str(board.entries.size()),GOLD)
	for i in 4:
		chip("group_"+str(i),catalog.GROUPS[i],Rect2(53+i*154,137,142,52),group==i,GOLD,20)
	var end := mini(rows.size(),offset+ROWS)
	for i in range(offset,end):
		var item: Dictionary = rows[i]
		var active: bool = item.key==subject
		var done: bool = item.key in cleared
		var open: bool = item.choice.has("Available")
		var r := Rect2(53,207+(i-offset)*62,602,55)
		var is_hot := hit("row_"+item.key,r)
		var ink := INK if active else (WHITE if open else GRAY)
		panel(r,WHITE if active else (BLUEGRAY if is_hot else DEEP),11,2 if is_hot else 0,GOLD)
		if active:
			arrow(Vector2(36,r.get_center().y),10,GOLD)
		var box := Rect2(r.position+Vector2(12,10),Vector2(76,35))
		tag(catalog.code(item.key),box,BLUE if active else FADE,WHITE if open else GRAY)
		label(catalog.title(item.key),154,r.position.y+36,21,ink,370,HORIZONTAL_ALIGNMENT_LEFT,heavy if active else font)
		if done:
			tag("已通过",Rect2(551,r.position.y+11,90,33),TEAL)
		elif not open:
			label("未开放",546,r.position.y+34,16,BLUEGRAY if active else GRAY,85,HORIZONTAL_ALIGNMENT_RIGHT)
		elif active:
			star(Vector2(609,r.position.y+27),15,PINK)
		else:
			label("NEW",558,r.position.y+34,16,GOLD,71,HORIZONTAL_ALIGNMENT_RIGHT,latin)
	if rows.size()>ROWS:
		var ratio := float(ROWS)/rows.size()
		panel(Rect2(665,209,6,424),FADE,3)
		panel(Rect2(665,209+424.*offset/rows.size(),6,424*ratio),TEAL,3)
		chip("up","上一页",Rect2(53,652,143,47))
		chip("down","下一页",Rect2(511,652,143,47))
	label("%02d / %02d   ·   已完成 %d 项"%[selected_index+1,rows.size(),rows.filter(func(e):return cleared.has(e.key)).size()],211,683,18,PALE,282,HORIZONTAL_ALIGNMENT_CENTER)
	_card()
	foot(menu("{up} {down} 选择     {tab} 分类     {left} {right} 路线     {accept} 出发"),"board")

func _card() -> void:
	var info_row: Dictionary = catalog.story[subject]
	var zone_id: String = catalog.zone(subject)
	var chapter: String = catalog.chapter(subject)
	var lead: String = Models.CREW[info_row.lead]
	var job: bool = subject in catalog.HEISTS
	var final := subject=="m25"
	var selected_offer := offer()
	paper_box(Rect2(701,137,685,562),PAPER)
	panel(Rect2(720,155,647,193),INK,6)
	view_photo(zone_id,Rect2(724,159,639,185),true)
	slant(Rect2(714,163,268,37),INK,12)
	var location: String = District.NAMES[zone_id]
	var scope := "跨区行动" if subject in Catalog.OPEN_ROAD else str(["早","午","夕","夜"][info_row.period])
	label(location+"   /   "+scope,735,189,19,WHITE,244)
	for j in 2:
		var p := Vector2(1023+j*129,149+j*13)
		var who: String = [info_row.guest,lead][j]
		var side := 192.0
		photo(who,Rect2(p,Vector2.ONE*side))
	slant(Rect2(713,304,280,42),PINK,9)
	label(chapter,735,333,20,WHITE,230)
	label(info_row.title,735,397,32,INK,611,HORIZONTAL_ALIGNMENT_LEFT,heavy)
	if final:
		_ending()
	else:
		paragraph(info_row.teaser,736,437,29,602,20,BLUEGRAY,29)
		if job:
			for i in 2:
				var pos := Rect2(737+i*306,489,295,58)
				chip("route_"+str(i),("A   " if i==0 else "B   ")+catalog.HEISTS[subject][i],pos,route==i,TEAL if i==0 else GOLD,20)
			var tip := "正面突破会带来更多热度。"
			if route==0:
				tip = "潜入暴露可转 B 线，结算保留实际路线。"
				if selected_offer and selected_offer.diverted!=null:
					var changed: Dictionary = selected_offer.diverted
					tip = "中途转到 B 线后，基础奖励为 ¥ %d 和 %d 热度。"%[changed.cash,changed.clout]
			label(tip,738,577,17,BLUEGRAY,607)
		else:
			var tasks: Array = catalog.games[subject].steps
			var x := 735.0
			for i in tasks.size():
				var n: String = STEP_TITLES.get(tasks[i],tasks[i])
				if subject=="faust":
					n = {"wave":"迎战","collect":"装箱"}.get(tasks[i],n)
				var wide := clampf(35+n.length()*18,91,142)
				tag(n,Rect2(x,503,wide,42),Color("cddff8"))
				x += wide+23
			if subject in Catalog.OPEN_ROAD:
				label(field("可步行或开车跨区  ·  {map_alt} 查看海湾地图  ·  {garage} 叫车"),736,579,17,BLUEGRAY,608)
			if subject.begins_with("stars-"):
				label("程序研发 I 可以在小地图上标出最近的未完成星靶。",736,579,17,BLUEGRAY,608)
	if not ready_to_start:
		var conditions := []
		for reason in choice.Locked.reasons:
			conditions.append(catalog.reason(reason))
		var locked := Rect2(735,607,614,65)
		panel(locked,Color("d9e3f1"),13)
		middle("未开放    /    "+"  ·  ".join(conditions),locked.grow_individual(-15,0,-15,0),20,BLUEGRAY)
		return
	if selected_offer:
		var prize: Dictionary = selected_offer.reward
		label("重玩基础奖励" if subject in cleared else "首通基础奖励",737,631,17,BLUEGRAY)
		label("¥  "+str(prize.cash),737,666,25,INK,122,HORIZONTAL_ALIGNMENT_LEFT,latin)
		star(Vector2(884,656),13,PINK,4)
		label(str(prize.clout),903,666,25,INK,126,HORIZONTAL_ALIGNMENT_LEFT,latin)
		button("begin","确认版本" if final else menu("出发   {accept}"),Rect2(1056,605,292,66),GOLD,24)
	else:
		panel(Rect2(1056,605,292,66),Color("d9e3f1"),12)
		middle("尚未满足条件",Rect2(1056,605,292,66),19,BLUEGRAY)

func _ending() -> void:
	var chosen_id: String = catalog.ENDINGS[route]
	for i in 3:
		var end: String = catalog.ENDINGS[i]
		var prefix := ("★ " if end in board.history.endings else ["A  ","B  ","C  "][i]) as String
		chip("route_"+str(i),prefix+catalog.title(end),Rect2(736+i*207,418,196,48),route==i,GOLD,18)
	paragraph(catalog.story[chosen_id].teaser,737,499,33,615,18,INK,23)
	var needed := []
	for outcome in board.premiere:
		if outcome.ending==chosen_id:
			for missing in outcome.missing:
				needed.append(catalog.REQUIREMENTS.get(missing,missing))
	var result := "可以提交  ·  其他结局也可随时回来体验" if needed.is_empty() else "还需  "+"  ·  ".join(needed)
	paragraph(result,737,551,34,614,17,BLUEGRAY if not needed else Color("be3459"),22)

func option() -> Dictionary:
	return offer().get("plan",{})

func offer() -> Dictionary:
	if not ready_to_start:
		return {}
	for row in choice.Available.options:
		var plan: Dictionary = row.plan
		if plan.has("Premiere"):
			if plan.Premiere.ending==catalog.ENDINGS[route]:
				return row
		elif plan.has("Dual"):
			if plan.Dual.approach==["quiet","loud"][route]:
				return row
		else:
			return row
	return {}

func _wheel(step: int) -> void:
	select_at(clampi(selected_index+step,0,rows.size()-1))
	app.sfx("tick")

func wheel(button_id: int) -> bool:
	if button_id in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		_wheel(-1 if button_id==MOUSE_BUTTON_WHEEL_UP else 1)
		return true
	return false

func shortcut(code: int) -> bool:
	match code:
		KEY_TAB: filter((group+1)%4)
		KEY_W,KEY_UP: _wheel(-1)
		KEY_S,KEY_DOWN: _wheel(1)
		KEY_PAGEUP: _wheel(-ROWS)
		KEY_PAGEDOWN: _wheel(ROWS)
		KEY_A,KEY_LEFT,KEY_D,KEY_RIGHT:
			var by := -1 if code in [KEY_A,KEY_LEFT] else 1
			if subject in Catalog.HEISTS or subject=="m25":
				route = posmod(route+by,3 if subject=="m25" else 2)
				focus = "begin" if option() else "route_"+str(route)
			else:
				filter(posmod(group+by,4))
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: accept("begin")
		KEY_I: app.open_panel("studio")
		KEY_M: app.open_panel("map")
		KEY_P: app.back()
		_: return false
	return true

func accept(item: String) -> void:
	if navigate(item):
		return
	if item.begins_with("group_"):
		filter(int(item.right(1)))
	elif item.begins_with("route_"):
		route = int(item.right(1))
		focus = "begin" if option() else item
	elif item.begins_with("row_"):
		var key := item.trim_prefix("row_")
		for i in rows.size():
			if rows[i].key==key:
				select_at(i)
				break
		focus = "begin" if ready_to_start else item
	elif item in ["up","down"]:
		_wheel(-ROWS if item=="up" else ROWS)
	elif item=="begin":
		var chosen := option()
		if chosen:
			app.start(chosen)
		else:
			say("请先满足卡片上的开放条件。")
