extends "res://src/ui/Page.gd"
const LABELS := {
	"music":"音乐音量","sfx":"音效音量","sensitivity":"镜头灵敏度","assist":"辅助瞄准","easy":"轻松模式",
	"shake":"镜头震动","inverse":"反转上下视角","quality":"高画质","dynamicHud":"动态隐藏 HUD","fps":"显示帧率","fullscreen":"全屏"
}
const TIPS := {
	"music":"调整配乐和车载电台。","sfx":"调整动作与菜单提示音。",
	"sensitivity":"数值越低，镜头转动越慢。","assist":"准星附近的可见目标会被自动吸附。",
	"easy":"降低受击伤害，放宽节奏和计时要求。","shake":"关闭后，受击与技能不再晃动镜头。",
	"inverse":"仅影响鼠标的垂直方向。","quality":"开关辉光、环境反射、接触阴影。街上人数下次进入时变化。",
	"dynamicHud":"和平漫游时收起战斗面板，瞄准、开火或上车时立即展开。",
	"fps":"在小地图上方显示渲染帧率。","fullscreen":"也可按 {fullscreen} 切换全屏。"
}
const GUIDE := [
	[["{forward} {left} {back} {right}","移动"],["鼠标 / {look_left} {look_up} {look_down} {look_right}","转动镜头"],
	["{sprint} / {jump}","冲刺 / 跳跃"],["{use} / {interact}","交互或拾取"],["{team}","切换队员"],
	["{previous} / {next}","上一位 / 下一位"],["{wheel} + 鼠标","按住选择，松开换人"],
	["{return}","换回上次出场的队员"],["{costume}","更换服装"],["{map_alt} / {map}","地图与区域旅行"]],
	[["{shoot} / {fire} / {fire_alt}","发射彩弹"],["{aim}","放大瞄准"],["{lock}","朝向目标"],["{crouch}","蹲行与防护"],
	["{reload}","补充弹匣"],["{skill}","发动角色技能"],["{throw}","按住瞄准，松手投掷"],["{gift}","更换投掷物"],
	["{divert}","接单时切换路线 / 潜入时改走 B 线"],["{zoom_in} / {zoom_out}","调整跟随距离"]],
	[["{ride}","靠近载具上下车"],["{garage}","远程叫车"],["{forward} / {back}","前进 / 倒车"],["{left} / {right}","转向"],
	["{sprint} / {jump}","加速 / 漂移"],["{horn} / {radio}","鸣笛截停车辆 / 换台"],["{board} / {studio}","白板 / 工作台"],
	["{time} / {stars}","通关后切换时间 / 星级"],["{help} / {fullscreen}","帮助 / 全屏"],["{pause}","暂停，脱困或回到据点"]]
]
var section := 0
var cursor := 0

func configure(_value: String) -> void:
	focus = "set_music"

func _draw() -> void:
	head("操作与设置",app.keys.describe(Keys.GLOBAL,"GAME OPTIONS    /    {help}"),TEAL)
	paper_box(Rect2(54,143,648,548),DEEP)
	for i in LABELS.size():
		var key: String = LABELS.keys()[i]
		var y := 155+i*44
		var sel := focus.ends_with("_"+key)
		var r := Rect2(77,y,598,42)
		if sel:
			panel(r,WHITE,9)
			cursor = i
		var ink := INK if sel else WHITE
		label(LABELS[key],97,y+30,20,ink,205)
		var value = app.options[key]
		if i<3:
			var p := float(value) if i<2 else (float(value)-.3)/1.9
			fill(Rect2(343,y+17,143,11),p,BLUE if sel else TEAL,PALE if sel else FADE)
			var display := str(roundi(float(value)*100))+"%" if i<2 else "%.1f"%value
			label(display,497,y+30,18,ink,74,HORIZONTAL_ALIGNMENT_RIGHT,latin)
			for j in 2:
				var box := Rect2(580+j*42,y+5,37,34)
				var hot := hit(("less_" if j==0 else "set_")+key,box)
				panel(box,GOLD if hot else (PALE if sel else FADE),8)
				middle("−" if j==0 else "+",box,22,INK if hot or sel else WHITE,heavy)
		else:
			hit("set_"+key,r)
			var track := Rect2(543,y+5,116,34)
			panel(track,TEAL if value else (BLUEGRAY if sel else FADE),17)
			var knob := Vector2(641 if value else 561,y+22)
			draw_circle(knob,12,INK if value else PALE,true,-1,true)
			middle("开启" if value else "关闭",Rect2(552 if value else 578,y+4,72,35),17,INK if value else WHITE,heavy)
	label(app.keys.describe(Keys.GLOBAL,TIPS[LABELS.keys()[cursor]]),92,669,17,TEAL,558)
	paper_box(Rect2(725,143,656,548),PAPER)
	for i in 3:
		chip("group"+str(i),["探索与小队","行动与技能","驾驶与菜单"][i],Rect2(751+i*205,163,192,49),section==i,GOLD)
	for i in GUIDE[section].size():
		var record: Array = GUIDE[section][i]
		var y: int = 244+i*37
		label(app.keys.describe(Keys.GLOBAL,field(record[0])),771,y,18,BLUE,238,HORIZONTAL_ALIGNMENT_LEFT,heavy)
		label(record[1],1025,y,19,INK,311)
		if i!=9:
			draw_line(Vector2(768,y+12),Vector2(1330,y+12),Color("d4e4f7"),1)
	chip("bindings",menu("自定义键位     {tab}"),Rect2(751,608,602,59),true,TEAL,22)
	foot(menu("{up} {down} 选择     {left} {right} 调整     {prev} / {next} 翻页     {tab} 自定义键位     {cancel} 返回    ·    设置自动保存在本机"))

func _adjust(key: String, delta: int) -> void:
	var value = app.options[key]
	match key:
		"music","sfx": value = clampf(snappedf(float(value)+delta*.1,.1),0,1.0)
		"sensitivity": value = clampf(snappedf(float(value)+delta*.1,.1),.3,2.2)
		_: value = not value
	app.option(key,value)
	app.sfx("tick")

func shortcut(code: int) -> bool:
	match code:
		KEY_TAB:
			accept("bindings")
			return true
		KEY_Q,KEY_E: section = posmod(section+(-1 if code==KEY_Q else 1),3)
		KEY_UP,KEY_W: cursor = posmod(cursor-1,LABELS.size())
		KEY_DOWN,KEY_S: cursor = posmod(cursor+1,LABELS.size())
		KEY_A,KEY_LEFT: _adjust(LABELS.keys()[cursor],-1)
		KEY_D,KEY_RIGHT,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: _adjust(LABELS.keys()[cursor],1)
		KEY_F1: app.back()
		_: return false
	focus = "set_"+LABELS.keys()[cursor]
	return true

func accept(item: String) -> void:
	if navigate(item):
		return
	if item=="bindings":
		app.open_panel("bindings")
	elif item.begins_with("group"):
		section = int(item.right(1))
	elif "_" in item:
		_adjust(item.get_slice("_",1),-1 if item.begins_with("less") else 1)
