extends RefCounted

# Stable ids are saved to disk. Default codes are logical inputs for existing scene
# shortcuts. Positive physical codes are keys, negative ones are mouse buttons.
const FIELD := "field"
const MENU := "menu"
const MINI := "mini"
const GLOBAL := "global"
const FLIGHT := "flight"
const SCOPES := [FIELD,MENU,MINI,GLOBAL,FLIGHT]
const TABS := ["移动与驾驶","战斗与交互","角色与快捷键","菜单导航","页面操作","小游戏","海湾摄影"]
const GROUPS := [
	[
		["forward",KEY_W,"前进 / 油门"],["back",KEY_S,"后退 / 倒车"],
		["left",KEY_A,"向左 / 左转"],["right",KEY_D,"向右 / 右转"],
		["sprint",KEY_SHIFT,"冲刺 / 加速"],["jump",KEY_SPACE,"跳跃 / 漂移"],
		["crouch",KEY_C,"蹲行与防护"],["costume",KEY_L,"更换服装"],
		["ride",KEY_V,"上车 / 下车"],["garage",KEY_Y,"呼叫载具"],
		["horn",KEY_H,"鸣笛 / 拦车"],["radio",KEY_N,"切换电台"],
		["look_left",KEY_LEFT,"镜头向左"],["look_right",KEY_RIGHT,"镜头向右"],
		["look_up",KEY_UP,"镜头向上"],["look_down",KEY_DOWN,"镜头向下"],
		["zoom_in",-MOUSE_BUTTON_WHEEL_UP,"拉近镜头"],["zoom_out",-MOUSE_BUTTON_WHEEL_DOWN,"拉远镜头"]
	],
	[
		["shoot",-MOUSE_BUTTON_LEFT,"发射彩弹"],["aim",-MOUSE_BUTTON_RIGHT,"按住瞄准"],
		["fire",KEY_J,"发射彩弹 · 备用 1"],["fire_alt",KEY_CTRL,"发射彩弹 · 备用 2"],
		["lock",KEY_Z,"转向目标"],["reload",KEY_R,"补充弹匣"],
		["skill",KEY_X,"发动角色技能"],["gift",KEY_B,"切换投掷物"],
		["throw",KEY_G,"按住预览，松开投掷"],["divert",KEY_K,"潜入时改走 B 线"],
		["use",KEY_F,"交互 / 拾取"],["interact",KEY_ENTER,"交互 · 备用"]
	],
	[
		["hero1",KEY_1,"切换到小桃"],["hero2",KEY_2,"切换到小绿"],
		["hero3",KEY_3,"切换到柚子"],["hero4",KEY_4,"切换到爱丽丝"],
		["hero5",KEY_5,"切换到凯伊"],["previous",KEY_Q,"上一位队员"],
		["next",KEY_E,"下一位队员"],["return",KEY_T,"换回刚才的队员"],
		["wheel",KEY_ALT,"按住打开切人轮盘"],
		["map",KEY_M,"城市地图"],["map_alt",KEY_TAB,"城市地图 · 备用"],
		["board",KEY_P,"白板 / 任务暂停"],["studio",KEY_I,"打开工作台"],
		["time",KEY_U,"通关后切换时段"],["stars",KEY_O,"通关后切换星级"],
		["pause",KEY_ESCAPE,"暂停游戏"],["flight",KEY_F5,"海湾摄影"],["help",KEY_F1,"操作与设置"],["fullscreen",KEY_F11,"全屏 · 全局"]
	],
	[
		["up",KEY_UP,"上移"],["down",KEY_DOWN,"下移"],
		["left",KEY_LEFT,"向左 / 上一项"],["right",KEY_RIGHT,"向右 / 下一项"],
		["w",KEY_W,"上移 · 备用"],["s",KEY_S,"下移 · 备用"],
		["a",KEY_A,"向左 · 备用"],["d",KEY_D,"向右 · 备用"],
		["accept",KEY_ENTER,"确认 / 继续"],["keypad",KEY_KP_ENTER,"确认 · 备用"],
		["space",KEY_SPACE,"确认 / 播放与暂停"],["advance",KEY_F,"继续对白"],
		["cancel",KEY_ESCAPE,"返回 / 跳过"],["cancel_alt",KEY_BACKSPACE,"返回 · 备用"],
		["tab",KEY_TAB,"切换分类 / 下一个选项"],["reverse",KEY_SHIFT,"按住反向选择"]
	],
	[
		["prev",KEY_Q,"上一位预览 / 上一摆放位"],["next",KEY_E,"下一位预览 / 下一摆放位"],
		["pgup",KEY_PAGEUP,"向前翻页"],["pgdn",KEY_PAGEDOWN,"向后翻页"],
		["clear",KEY_DELETE,"撤下家具"],["garage",KEY_Y,"离开车库"],
		["map",KEY_M,"打开或关闭地图"],["board",KEY_P,"任务白板"],
		["studio",KEY_I,"游戏工作台"],["slot1",KEY_1,"存档 1 / 研发 1"],
		["slot2",KEY_2,"存档 2 / 研发 2"],["slot3",KEY_3,"存档 3 / 研发 3"],
		["slot4",KEY_4,"研发 4"],["tour",KEY_F5,"标题页 · 海湾摄影"]
	],
	[
		["a",KEY_A,"音符 1 / 向左"],["s",KEY_S,"音符 2 / 向下"],
		["d",KEY_D,"音符 3 / 向右"],["f",KEY_F,"音符 4 / 提交 / 拍照"],
		["note1",KEY_1,"音符 1 · 备用"],["note2",KEY_2,"音符 2 · 备用"],
		["note3",KEY_3,"音符 3 · 备用"],["note4",KEY_4,"音符 4 · 备用"],
		["repeat",KEY_R,"再听一次"],["tips",KEY_H,"彩灯提示"],
		["up",KEY_UP,"向上"],["down",KEY_DOWN,"向下"],
		["left",KEY_LEFT,"向左 / 左换道"],["right",KEY_RIGHT,"向右 / 右换道"],
		["w",KEY_W,"向上 · 备用"],["space",KEY_SPACE,"同步 / 翻转 / 确认"],
		["accept",KEY_ENTER,"确认 / 重试"],["keypad",KEY_KP_ENTER,"确认 · 备用"],
		["cancel",KEY_ESCAPE,"退出小游戏"],["cancel_alt",KEY_BACKSPACE,"退出 · 备用"]
	],
	[
		["forward",KEY_W,"前进"],["back",KEY_S,"后退"],["left",KEY_A,"左移"],["right",KEY_D,"右移"],
		["climb",KEY_E,"上升"],["sink",KEY_Q,"下降"],["boost",KEY_SHIFT,"高速飞行"],["slow",KEY_CTRL,"精细移动"],
		["pause",KEY_SPACE,"暂停 / 播放世界"],["clock",KEY_T,"切换昼夜流速"],
		["earlier",KEY_LEFT,"时间调早"],["later",KEY_RIGHT,"时间调晚"],
		["cycle",KEY_TAB,"切换视角"],["movie",KEY_R,"放映《潮汐线》"],
		["hud",KEY_H,"显示 / 隐藏面板"],["photo",KEY_F2,"保存 4K 壁纸"],
		["capture",KEY_G,"锁定 / 释放鼠标"],["exit",KEY_ESCAPE,"退出海湾摄影"],
		["prior",KEY_UP,"上一个取景点"],["next",KEY_DOWN,"下一个取景点"],
		["bank_left",KEY_Z,"镜头左倾"],["bank_right",KEY_X,"镜头右倾"],["level",KEY_C,"水平校正"],
		["survey",KEY_M,"摄影航图"],["grid",KEY_V,"三分构图线"],["album",KEY_B,"打开 / 收起分镜册"]
	]
]
const HELD := [KEY_W,KEY_S,KEY_A,KEY_D,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_SHIFT,KEY_SPACE,
	KEY_G,KEY_J,KEY_CTRL,KEY_ALT,-MOUSE_BUTTON_LEFT,-MOUSE_BUTTON_RIGHT]
const MOUSE_NAMES := {
	-MOUSE_BUTTON_LEFT:"左键",-MOUSE_BUTTON_RIGHT:"右键",-MOUSE_BUTTON_MIDDLE:"中键",
	-MOUSE_BUTTON_WHEEL_UP:"滚轮上",-MOUSE_BUTTON_WHEEL_DOWN:"滚轮下",
	-MOUSE_BUTTON_XBUTTON1:"侧键 1",-MOUSE_BUTTON_XBUTTON2:"侧键 2"
}
const KEY_NAMES := {KEY_UP:"↑",KEY_DOWN:"↓",KEY_LEFT:"←",KEY_RIGHT:"→",KEY_SPACE:"空格",
	KEY_ESCAPE:"Esc",KEY_KP_ENTER:"小键盘 Enter",KEY_ENTER:"Enter",KEY_SHIFT:"Shift",KEY_CTRL:"Ctrl",
	KEY_ALT:"Alt",KEY_PAGEUP:"PgUp",KEY_PAGEDOWN:"PgDn",KEY_BACKSPACE:"退格",KEY_DELETE:"Del"}
var bindings := {}
var actions := {}
var captions := {}
var definitions := {}

static func scope_for(group: int, code: int) -> String:
	if code in [KEY_F1,KEY_F11]:
		return GLOBAL
	if group==6:
		return FLIGHT
	if group==5:
		return MINI
	return MENU if group in [3,4] else FIELD

static func physical(event: InputEvent) -> int:
	if event is InputEventKey:
		return event.physical_keycode if event.physical_keycode else event.keycode
	if event is InputEventMouseButton:
		return -event.button_index
	return 0

static func key_name(code: int) -> String:
	if code<0:
		return MOUSE_NAMES.get(code,"")
	if KEY_NAMES.has(code):
		return KEY_NAMES[code]
	return OS.get_keycode_string(code)

func _init() -> void:
	for scope in SCOPES:
		definitions[scope] = {}
	for group in GROUPS.size():
		for row in GROUPS[group]:
			definitions[scope_for(group,row[1])][row[1]] = row
	reset()

func reset() -> void:
	for scope in SCOPES:
		bindings[scope] = {}
		for code in definitions[scope]:
			bindings[scope][code] = code
	_reindex()

func _reindex() -> void:
	for scope in SCOPES:
		actions[scope] = {}
		captions[scope] = {}
		for code in bindings[scope]:
			var binding: int = bindings[scope][code]
			var id: String = definitions[scope][code][0]
			actions[scope][binding] = code
			captions[scope][id] = key_name(binding)
	var party: Array = []
	for i in 5:
		party.append(captions[FIELD]["hero"+str(i+1)])
	captions[FIELD]["team"] = "1 – 5" if party==["1","2","3","4","5"] else " / ".join(party)
	var slots: Array = []
	for i in 4:
		slots.append(captions[MENU]["slot"+str(i+1)])
	captions[MENU]["slots"] = "1 – 4" if slots==["1","2","3","4"] else " / ".join(slots)

func describe(scope: String, text: String) -> String:
	return text.format(captions[scope]) if "{" in text else text

func name_for(scope: String, code: int) -> String:
	return captions[scope][definitions[scope][code][0]]

func down(scope: String, code: int) -> bool:
	var value: int = bindings[scope][code]
	return Input.is_physical_key_pressed(value) if value>0 else Input.is_mouse_button_pressed(-value)

func resolve(scope: String, value: int) -> int:
	return actions[GLOBAL].get(value,actions[scope].get(value,0))

func restriction(scope: String, code: int, value: int) -> String:
	if value==0 or value==KEY_UNKNOWN or key_name(value).is_empty():
		return "无法识别这个按键，请换一个。"
	if value<0 and scope!=FIELD and value not in [-MOUSE_BUTTON_MIDDLE,-MOUSE_BUTTON_XBUTTON1,-MOUSE_BUTTON_XBUTTON2]:
		return "菜单和小游戏保留鼠标点击与滚动，可用键盘、中键或侧键。"
	if value in [-MOUSE_BUTTON_WHEEL_UP,-MOUSE_BUTTON_WHEEL_DOWN] and code in HELD:
		return "这个操作需要按住，请使用键盘或鼠标按钮。"
	return ""

func conflict(scope: String, code: int, value: int) -> int:
	var other: int = actions[scope].get(value,0)
	return 0 if other==code else other

func problem(scope: String, code: int, value: int) -> String:
	var why := restriction(scope,code,value)
	if why:
		return why
	if scope==GLOBAL:
		for other in [FIELD,MENU,MINI,FLIGHT]:
			if value in actions[other]:
				return "这个键用于「"+definitions[other][actions[other][value]][2]+"」，请先改掉该键。"
	elif value in actions[GLOBAL]:
		return "这个键用于「"+definitions[GLOBAL][actions[GLOBAL][value]][2]+"」，请先更改全局键。"
	var occupied := conflict(scope,code,value)
	if occupied and restriction(scope,occupied,bindings[scope][code]):
		return "另一个操作需要按住，不能和滚轮交换。"
	return ""

func assign(scope: String, code: int, value: int) -> bool:
	if problem(scope,code,value):
		return false
	var other := conflict(scope,code,value)
	if other:
		bindings[scope][other] = bindings[scope][code]
	bindings[scope][code] = value
	_reindex()
	return true

func save_to(config: ConfigFile) -> void:
	for scope in SCOPES:
		for code in bindings[scope]:
			if bindings[scope][code]!=code:
				config.set_value("bindings_"+scope,definitions[scope][code][0],bindings[scope][code])

# Load swaps as a set, so the order of the two saved actions cannot create a collision.
func read_from(config: ConfigFile) -> bool:
	reset()
	var proposed := bindings.duplicate(true)
	for scope in SCOPES:
		for code in proposed[scope]:
			var value = config.get_value("bindings_"+scope,definitions[scope][code][0],code)
			if typeof(value)!=TYPE_INT or value < -9 or value > KEY_CODE_MASK or restriction(scope,code,value):
				return false
			proposed[scope][code] = value
	# A valid pre-studio profile may already use F5 (or an F2 global
	# shortcut). Assign a free key only to the new, unsaved control.
	for scope in [FIELD,MENU,FLIGHT]:
		var additions: Array = proposed[scope].keys() if scope==FLIGHT else [KEY_F5]
		for code in additions:
			if config.has_section_key("bindings_"+scope,definitions[scope][code][0]):
				continue
			var claimed: Array = proposed[scope].values()+proposed[GLOBAL].values()
			if claimed.count(code)<2: continue
			for available in range(KEY_F2,KEY_F24+1):
				if available not in claimed:
					proposed[scope][code]=available
					break
	for scope in [FIELD,MENU,MINI,FLIGHT]:
		var used := {}
		for value in proposed[scope].values()+proposed[GLOBAL].values():
			if used.has(value):
				return false
			used[value] = true
	bindings = proposed
	_reindex()
	return true
