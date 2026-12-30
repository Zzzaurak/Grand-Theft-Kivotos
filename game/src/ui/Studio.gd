extends "res://src/ui/Page.gd"
const COLORS := [Color("ff87a7"),Color("7eebc1"),Color("76caff"),Color("ffcf61")]
const CREDITS := {"firstclear":"首通","replay":"重玩","tape":"卡带","research":"研发","decor":"装潢","livery":"涂装"}
const PEOPLE := ["Momoi","Midori","Yuzu","Kei"]
const NOTES := [
	["把笑点写进任务","首通与重玩经费每级 +10%"],
	["换一张封面插画","结算热度每级 +15%"],
	["给星靶加雷达","I 最近星靶高亮，II / III 加快冷却"],
	["再测一场就睡","每级光环 +18，自动回复加快"]
]
var index := 2

func configure(value: String) -> void:
	index = maxi(0,Catalog.TRACKS.find(value)) if value else 2
	focus = "buy_"+Catalog.TRACKS[index]

func level_sum() -> int:
	var total := 0
	for key in Catalog.TRACKS:
		total += int(studio.development[key])
	return total

func _draw() -> void:
	head("游戏工作台","DEV ROOM    /    RESEARCH",TEAL)
	var level := level_sum()
	panel(Rect2(54,143,847,67),DEEP,15)
	label("开发进度",76,185,23,WHITE)
	for i in 12:
		slant(Rect2(209+i*44,166,35,23),TEAL if i<level else FADE,5)
	label(str(level)+" / 12",755,186,25,GOLD,112,HORIZONTAL_ALIGNMENT_RIGHT,latin)
	for i in 4:
		var col: Color = COLORS[i]
		var track: String = Catalog.TRACKS[i]
		var offer: Dictionary = store.offers.filter(func(o): return o.track==track)[0]
		var hot := focus=="buy_"+track
		var r := Rect2(54,225+i*119,847,107)
		paper_box(r,PAPER if not hot else WHITE)
		panel(Rect2(63,r.position.y+7,107,93),col,16)
		photo(PEOPLE[i],Rect2(69,r.position.y+4,98,98))
		label(Catalog.TRACK_NAMES[i],192,r.position.y+45,28,INK,90,HORIZONTAL_ALIGNMENT_LEFT,heavy)
		for j in 3:
			slant(Rect2(273+j*28,r.position.y+25,20,20),BLUE if j<offer.current else PALE,5)
		label(NOTES[i][0] if not i==2 or offer.current==0 else "优化技能调度",380,r.position.y+43,19,INK,268)
		label(NOTES[i][1],192,r.position.y+81,19,BLUEGRAY,450)
		var price: String = "满级" if offer.price==null else "研发   ¥ "+str(offer.price)
		button("buy_"+track,price,Rect2(670,r.position.y+21,207,64),col,21)
	paper_box(Rect2(930,142,453,553),DEEP)
	tag("经费流水",Rect2(917,164,188,47),GOLD)
	label("最近入账",1212,196,16,GRAY,139,HORIZONTAL_ALIGNMENT_RIGHT)
	label("项目",962,255,16,GRAY)
	label("收支",1114,255,16,GRAY,89,HORIZONTAL_ALIGNMENT_RIGHT)
	label("结余",1254,255,16,GRAY,92,HORIZONTAL_ALIGNMENT_RIGHT)
	if not store.recent:
		label("完成首个委托后，这里会出现收支记录。",965,335,19,WHITE,387)
	for i in mini(6,store.recent.size()):
		var entry: Dictionary = store.recent[i]
		var y := 296+i*43
		draw_line(Vector2(960,y-27),Vector2(1350,y-27),FADE,2)
		label(CREDITS.get(entry.reason,"入账"),962,y,19,WHITE)
		var signed := "%+d"%entry.change if entry.change!=0 else "0"
		label(signed,1097,y,21,TEAL if entry.change>=0 else Color("ff8baf"),105,HORIZONTAL_ALIGNMENT_RIGHT,latin)
		label(str(entry.balance),1230,y,20,WHITE,113,HORIZONTAL_ALIGNMENT_RIGHT,latin)
	panel(Rect2(954,556,402,115),DARK,12)
	label("年度金奖   ·   研发合计 6 级",973,594,19,GOLD)
	label("真结局协同   ·   四项至少各 1 级",973,630,18,TEAL)
	label("在游戏档案中查看所有结局条件",973,656,16,GRAY)
	foot(menu("按 {slots} 选研发方向，按 {accept} 确认"),"studio")

func shortcut(code: int) -> bool:
	if code>=KEY_1 and code<=KEY_4:
		index = code-KEY_1
		focus = "buy_"+Catalog.TRACKS[index]
		return true
	if code==KEY_I:
		app.back()
		return true
	if code==KEY_P:
		app.open_panel("board")
		return true
	return false

func accept(item: String) -> void:
	if navigate(item):
		return
	if item.begins_with("buy_"):
		var track := item.trim_prefix("buy_")
		index = Catalog.TRACKS.find(track)
		focus = item
		var offer: Dictionary = store.offers.filter(func(o):return o.track==track)[0]
		if offer.price==null:
			say("这个方向已经满级了。")
		elif studio.cash<offer.price:
			say("还缺 ¥ "+str(offer.price-studio.cash)+"，先去白板挑个委托吧。")
		else:
			app.invest(track)
