extends "res://src/ui/Page.gd"

enum Mode { LIST, LISTEN, SWAP, RESET }
const CANCEL := Rect2(408,484,182,55)
const SPECIAL := Rect2(616,484,208,55)
const CONFIRM := Rect2(850,484,182,55)
var group := 0
var cursor := 0
var mode := Mode.LIST
var code := 0
var scope := ""
var pending := 0
var warning := ""
var origin := ""
var rows: Array:
	get: return Keys.GROUPS[group]

func configure(_value: String) -> void:
	_select_group(0)

func _select_group(index: int) -> void:
	group = posmod(index,Keys.GROUPS.size())
	_focus_row(0)

func _focus_row(index: int) -> void:
	cursor = posmod(index,rows.size())
	focus = "bind_"+rows[cursor][0]

func _draw() -> void:
	head("自定义键位","KEY BINDINGS    /    0"+str(group+1),GOLD)
	for i in Keys.TABS.size():
		chip("tab_"+str(i),Keys.TABS[i],Rect2(54+i*191,127,179,48),i==group,TEAL,20)
	var height := ceili(rows.size()*.5)
	var spacing := 450.0/height
	for side in 2:
		paper_box(Rect2(54+side*674,192,653,482),PAPER)
	for i in rows.size():
		var row: Array = rows[i]
		var context := Keys.scope_for(group,row[1])
		var x := 70 if i<height else 744
		var y := 208+spacing*(i%height)
		var r := Rect2(x,y,621,spacing-3)
		var hot := hit("bind_"+row[0],r)
		var text: String = app.keys.name_for(context,row[1])
		var changed: bool = row[1]!=app.keys.bindings[context][row[1]]
		if hot:
			cursor = i
			panel(r,BLUE,10)
		elif i%height!=0:
			draw_line(Vector2(x+12,y-2),Vector2(x+604,y-2),Color("d5e3f2"),1)
		var cy := r.get_center().y
		if changed:
			draw_circle(Vector2(x+15,cy),4,GOLD if hot else PINK)
		label(row[2],x+28,cy+7,19,WHITE if hot else INK,314,HORIZONTAL_ALIGNMENT_LEFT,heavy)
		if changed:
			label("原 "+Keys.key_name(row[1]),x+333,cy+6,15,PALE if hot else BLUEGRAY,109,HORIZONTAL_ALIGNMENT_RIGHT)
		var cap := Rect2(x+458,cy-16,146,32)
		panel(cap,GOLD if hot else (TEAL if changed else WHITE),8)
		middle(text,cap.grow_individual(-9,0,-9,0),18,INK if hot or changed else BLUE,heavy)
	label("点击操作后按下新键  ·  游戏、菜单和小游戏分别设置  ·  冲突时可交换",63,711,17,PALE,1030)
	chip("reset","恢复全部默认键位",Rect2(1134,681,249,39),false,GOLD,17)
	foot(menu("{up} {down} 选择      {left} {right} 换列      {tab} 下一页      {prev} / {next} 翻页      {accept} 修改      {clear} 恢复默认      {cancel} 返回"))
	if capturing():
		_modal()

func _modal() -> void:
	targets.clear()
	panel(Rect2(0,0,1440,810),Color("091528d8"))
	paper_box(Rect2(350,223,740,362),DEEP)
	var title := "按下新键"
	var note := "可使用键盘或鼠标按钮，按 Esc 取消"
	var description := ""
	if mode==Mode.RESET:
		title = "恢复全部默认键位？"
		description = "所有页面的自定义按键都会清除"
		note = "音量、画面设置和游戏存档不受影响"
	elif mode==Mode.SWAP:
		title = "交换两个操作的按键？"
		var other: int = app.keys.conflict(scope,code,pending)
		description = "「"+rows[cursor][2]+"」将使用  "+Keys.key_name(pending)
		note = "「"+app.keys.definitions[scope][other][2]+"」将改用  "+app.keys.name_for(scope,code)
	else:
		description = rows[cursor][2]+"     ·     当前  "+app.keys.name_for(scope,code)
		if scope!=Keys.FIELD:
			note = "可使用键盘、中键或侧键，按 Esc 取消"
	middle(title,Rect2(382,254,676,63),36,GOLD,heavy)
	middle(description,Rect2(382,327,676,58),25,WHITE,heavy)
	middle(warning if warning else note,Rect2(382,398,676,44),19,PINK if warning else TEAL)
	chip("cancel","取消",CANCEL,false)
	if mode==Mode.LISTEN:
		chip("escape","绑定 Esc",SPECIAL,false)
		chip("default","单项还原",CONFIRM,true,GOLD)
	else:
		if mode==Mode.SWAP:
			chip("again","重新选择",SPECIAL,false)
		chip("confirm","交换" if mode==Mode.SWAP else "全部还原",CONFIRM,true,GOLD)

func capturing() -> bool:
	return mode!=Mode.LIST

# Capture before the normal input dispatcher, including the global fullscreen key.
func capture(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		focus = ""
		for target in targets:
			if target.rect.has_point(event.position):
				focus = target.id
		return
	if not event.is_pressed() or event is InputEventKey and event.echo:
		return
	var raw := Keys.physical(event)
	if not raw:
		return
	if raw==KEY_ESCAPE:
		_cancel()
		return
	if raw==-MOUSE_BUTTON_LEFT:
		if CANCEL.has_point(event.position):
			_cancel()
			return
		if SPECIAL.has_point(event.position) and mode!=Mode.RESET:
			accept("escape" if mode==Mode.LISTEN else "again")
			return
		if CONFIRM.has_point(event.position):
			accept("default" if mode==Mode.LISTEN else "confirm")
			return
	if mode==Mode.LISTEN:
		_propose(raw)
	else:
		match app.keys.resolve(Keys.MENU,raw):
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: _commit()
			KEY_ESCAPE,KEY_BACKSPACE: _cancel()

func _propose(value: int) -> void:
	warning = app.keys.problem(scope,code,value)
	if warning:
		return
	pending = value
	if app.keys.conflict(scope,code,value):
		mode = Mode.SWAP
		focus = "confirm"
	else:
		_commit()

func _cancel() -> void:
	mode = Mode.LIST
	focus = origin
	warning = ""
	app.sfx("tick")

func _commit() -> void:
	var message := "已恢复全部默认键位"
	if mode==Mode.RESET:
		app.keys.reset()
	else:
		if not app.keys.assign(scope,code,pending):
			_cancel()
			return
		message = rows[cursor][2]+"    ·    "+Keys.key_name(pending)
	mode = Mode.LIST
	focus = origin
	if app._save_settings()!=OK:
		say("写入本机设置失败，本次游戏内有效。")
	else:
		say(message)
	app.sfx("ok")

func shortcut(key: int) -> bool:
	var height := ceili(rows.size()*.5)
	match key:
		KEY_TAB,KEY_E,KEY_PAGEDOWN: _select_group(group+1)
		KEY_Q,KEY_PAGEUP: _select_group(group-1)
		KEY_W,KEY_UP: _focus_row(cursor-1)
		KEY_S,KEY_DOWN: _focus_row(cursor+1)
		KEY_A,KEY_LEFT,KEY_D,KEY_RIGHT: _focus_row(mini(rows.size()-1,cursor+height) if cursor<height else cursor-height)
		KEY_DELETE: accept("reset")
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: accept(focus)
		KEY_F1,KEY_ESCAPE,KEY_BACKSPACE: app.back()
		_: return false
	app.sfx("tick")
	return true

func wheel(button_index: int) -> bool:
	if button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		_select_group(group+(-1 if button_index==MOUSE_BUTTON_WHEEL_UP else 1))
		return true
	return false

func accept(item: String) -> void:
	if capturing():
		match item:
			"cancel": _cancel()
			"escape": _propose(KEY_ESCAPE)
			"default": _propose(code)
			"again":
				mode = Mode.LISTEN
				warning = ""
			"confirm": _commit()
		return
	if navigate(item):
		return
	if item.begins_with("tab_"):
		_select_group(int(item.trim_prefix("tab_")))
		return
	origin = item
	warning = ""
	showing = 0
	if item=="reset":
		mode = Mode.RESET
	elif item.begins_with("bind_"):
		for i in rows.size():
			if item=="bind_"+rows[i][0]:
				cursor = i
				code = rows[i][1]
				scope = Keys.scope_for(group,code)
				mode = Mode.LISTEN
				break
	focus = ""
