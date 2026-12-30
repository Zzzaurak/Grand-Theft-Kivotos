extends "res://src/ui/Page.gd"

const TONES := [Color("ff809e"),Color("73e7ff"),Color("ffd357"),Color("72e8a4")]
const NOTES := [KEY_A,KEY_S,KEY_D,KEY_F]
const NAMES := {"puzzle":"彩灯密码","signal":"连接通讯频道","sync":"同步二号手柄","recall":"回忆旋律",
	"patch":"重写核心规则","photo":"街拍取景","cabinet":"像素高速"}
var mode := ""
var done := false
var grade := 100
var state := ""
var hits := 0
var mistakes := 0
var last := -1
var timer := 0.0
var flash := 0.0
var you := []
var notes := []
var delay := 0.0
var memory := []
var lock := 0.0
var missed := false
var cursor := 0
var cells := []
var moves := 0
var angle := 0.0
var lane := 1
var river := []
var cd := 0.0
var lives := 3
var speed := 0.0
var duration := 45.0
var pattern := 0
var cart := 1.0
var camera_base: Transform3D
var old_fov := 55.0
var player_visible := false
var lens := Vector2(-119,-63)
var subject_point := Vector3.ZERO
var lens_at := Vector3.ZERO
var quality := false

func mini_hint(text: String) -> String:
	return app.keys.describe(Keys.MINI,text)

func configure(value: String) -> void:
	mode = value
	focus = "submit"
	quality = app.options.get("easy",false)
	_start()

func _start() -> void:
	state = "input"
	done = false
	mistakes = 0
	hits = 0
	timer = 0
	grade = 100
	flash = 0
	you = []
	notes = []
	last = -1
	missed = false
	match mode:
		"puzzle","recall":
			var len := 4 if mode=="puzzle" else 5
			for i in len:
				notes.append(randi_range(0,3))
			_replay()
		"signal","patch":
			cursor = 4
			moves = 0
			cells = [1,1,1,1,1,1,1,1,1]
			var order := range(9)
			order.shuffle()
			memory = order.slice(0,2 if mode=="signal" else 3)
			for i in memory:
				_flip(i)
		"cabinet":
			lives = 4 if quality else 3
			lane = 1
			cart = 1
			duration = 52.0 if quality else 45.0
			pattern = 0
			speed = .0
			cd = .45
			river.clear()
			state = "idle"
		"photo":
			_camera_setup()

func _replay() -> void:
	state = "watch"
	timer = -.39
	last = -1
	hits = 0
	you.clear()

func _end(success: bool) -> void:
	state = "win" if success else "fail"
	grade = clampi(100-mistakes*9,45,100)
	app.sfx("reward" if success else "damage")
	done = true
	flash = .33

func _leave(success: bool) -> void:
	if mode=="photo":
		if is_instance_valid(photo_prop):
			city.mission.entities.erase(photo_prop)
			photo_prop.queue_free()
		city.camera.global_transform = camera_base
		city.camera.fov = old_fov
		city.crew.body.visible = player_visible
	app.mini_done(success,grade)

func _process(dt: float) -> void:
	super(dt)
	if app==null or mode.is_empty() or app.busy:
		return
	dt = minf(dt,.055)
	flash = maxf(0,flash-dt)
	lock = maxf(0,lock-dt)
	if done:
		if state=="win" and flash<=0:
			_leave(true)
		return
	timer += dt
	match mode:
		"puzzle","recall":
			if state=="watch":
				var next := floori(timer/(.79 if quality else .66))
				if next>=notes.size():
					state = "input"
					last = -1
					flash = 0
				elif next>=0 and next!=you.size()-1:
					you.append(notes[next])
					last = notes[next]
					app.sfx("note"+str(last))
					flash = .48
		"sync":
			angle += dt*(1.71 if quality else 2.32)
		"cabinet":
			if state=="input":
				_run_pixels(dt)
		"photo":
			var motion := Vector2(
				int(_down(KEY_RIGHT,KEY_D))-int(_down(KEY_LEFT,KEY_A)),
				int(_down(KEY_DOWN,KEY_S))-int(_down(KEY_UP,KEY_W)))
			lens = (lens+motion*dt*250).clamp(Vector2(-270,-175),Vector2(270,175))
			_aim()

func _down(code: int, alternate: int) -> bool:
	return app.keys.down(Keys.MINI,code) or app.keys.down(Keys.MINI,alternate)

func _note(n: int) -> void:
	if lock>0 or state!="input":
		return
	last = n
	flash = .38
	missed = n!=notes[hits]
	if not missed:
		hits += 1
		app.sfx("note"+str(n))
		if hits==notes.size():
			_end(true)
	else:
		app.sfx("warn")
		mistakes += 1
		hits = 0
		lock = .32
		if city.mission.quiet() and mistakes>=3:
			_end(false)

func _flip(n: int) -> void:
	for i in 9:
		if absi(n%3-i%3)+absi(floori(n/3.0)-floori(i/3.0))<=1:
			cells[i] = 1-cells[i]

func _toggle(n: int) -> void:
	cursor = n
	_flip(n)
	moves += 1
	app.sfx("note"+str(n%4))
	if memory.has(n):
		memory.erase(n)
	else:
		memory.append(n)
	if not cells.has(0):
		mistakes = maxi(0,moves-4)
		_end(true)

func _sync() -> void:
	if lock>0:
		return
	lock = .22
	flash = .23
	missed = absf(sin(angle))>(.43 if quality else .31)
	if not missed:
		hits += 1
		app.sfx("note"+str(hits))
		if hits>=3:
			_end(true)
	else:
		app.sfx("warn")
		mistakes += 1

var photo_prop: Node3D

func _camera_setup() -> void:
	camera_base = city.camera.global_transform
	old_fov = city.camera.fov
	player_visible = city.crew.body.visible
	city.crew.body.hide()
	var here: Vector3 = city.crew.body.position
	var entity: Node3D
	match city.mission.key:
		"e07":
			if city.rides.mounted():
				subject_point = city.rides.current.position+Vector3.UP*1.23
				lens_at = subject_point+Vector3(3.21,1.56,5.85)
			else:
				subject_point = here+Vector3.UP*1.23
				lens_at = subject_point+Vector3(3.21,1.56,5.85)
		"m04","m05":
			entity = preload("res://src/world/Ride.gd").vehicle("convoy" if city.mission.key=="m05" else "light")
			city.add_child(entity)
			city.mission.entities.append(entity)
			entity.position = city.zone.safe_point(here+Vector3(3.21,0,-8),2.13)
			entity.rotation.y = .74
			subject_point = entity.position+Vector3.UP*1.19
			lens_at = here+Vector3.UP*2.15
		_:
			var guest: String = "Maki" if city.mission.key=="b02" else "Kisaki"
			entity = city.mission.add_actor(guest,city.zone.safe_point(here+Vector3(2.81,0,-5.27)))
			subject_point = entity.position+Vector3.UP*1.16
			lens_at = here+Vector3.UP*1.47
	photo_prop = entity
	city.camera.fov = 42
	_aim()

func _aim() -> void:
	var basis := Basis.looking_at(lens_at.direction_to(subject_point),Vector3.UP)
	var p := lens*.00103
	var spin := basis*Basis(Vector3.UP,-p.x)*Basis(Vector3.RIGHT,-p.y)
	city.camera.global_transform = Transform3D(spin,lens_at)

func register_input(event: InputEvent, code: int) -> bool:
	if not done and mode=="photo" and event is InputEventMouseMotion:
		lens = (lens+event.relative*.48).clamp(Vector2(-270,-175),Vector2(270,175))
		_aim()
		return true
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and mode in ["photo","sync"] and not done:
		accept("submit")
		return true
	return super(event,code)

func _run_pixels(dt: float) -> void:
	duration -= dt
	cd -= dt
	speed = minf(1,speed+dt*.058)
	cart = lerpf(cart,lane,1-exp(-dt*17))
	if cd<=0:
		var col: int = [1,2,2,1,0,1,2,0,0,1,2,1][pattern%12]
		river.append({"lane":col,"y":0.0,"star":true})
		if pattern>=1:
			river.append({"lane":posmod(col+(1 if pattern%2==0 else -1),3),"y":0.0,"star":false})
		pattern += 1
		cd = 1.31-speed*.47
	for item in river.duplicate():
		item.y += dt*(.437+speed*.23)
		if absf(item.y-.845)<.08 and absf(cart-item.lane)<.55:
			river.erase(item)
			if item.star:
				hits += 1
				app.sfx("star")
				if hits>=10:
					_end(true)
					return
			else:
				lives -= 1
				mistakes += 1
				app.sfx("damage")
				flash = .26
				if lives<=0:
					_end(false)
					return
		elif item.y>1.03:
			river.erase(item)
	if duration<=0:
		_end(false)

func _draw() -> void:
	if not city:
		return
	targets.clear()
	if mode=="photo":
		_draw_lens()
		return
	panel(Rect2(0,0,1440,810),Color("0c1530b8"))
	panel(Rect2(182,61,1076,690),INK,30,6,PALE)
	dots(Rect2(204,92,1022,619),FADE,20,1.42)
	slant(Rect2(162,86,387,69),GOLD,21)
	label("黑市银行 · 金库" if city.mission.key=="faust" else NAMES[mode],213,134,34,INK,297,HORIZONTAL_ALIGNMENT_LEFT,heavy)
	if done:
		if state=="fail":
			middle("再来一次！",Rect2(290,280,860,100),45,PINK,heavy)
			middle(mini_hint("按 {accept} 重试，按 {cancel} 离开"),Rect2(290,402,860,61),24,PALE)
			button("retry","重新开始",Rect2(571,530,298,67),TEAL)
		else:
			middle("CLEAR!",Rect2(290,316,860,135),74,TEAL,latin)
		return
	match mode:
		"puzzle","recall": _draw_notes()
		"signal","patch": _draw_grid()
		"sync": _draw_sync()
		"cabinet": _draw_arcade()
	label(mini_hint("{cancel}   返回")+("并启用 B 计划" if city.mission.quiet() else "现场"),937,132,17,PALE,257,HORIZONTAL_ALIGNMENT_RIGHT)

func _draw_notes() -> void:
	var listening := state=="watch"
	var desc := "记住亮起的顺序" if listening else "按刚才的顺序输入"
	if missed and flash>.0 and not listening:
		desc = "再试一次，从第一格开始"
	middle(desc,Rect2(322,193,792,64),32,TEAL if listening else WHITE,heavy)
	var start := 720.0-notes.size()*40.0+7
	for i in notes.size():
		var r := Rect2(start+i*80,281,66,60)
		panel(r,TONES[notes[i]] if i<hits else FADE,13,2,GRAY)
		if i<hits or (quality and not listening):
			middle(app.keys.name_for(Keys.MINI,NOTES[notes[i]]),r,23,INK if i<hits else WHITE,latin)
		elif listening and i==you.size()-1:
			star(r.get_center(),17,TONES[last])
		else:
			middle(str(i+1),r,17,GRAY,latin)
	for i in 4:
		var high := flash>0 and last==i
		var r := Rect2(306+i*210,393-(14 if high else 0),194,134)
		panel(r,TONES[i] if high else DEEP,17,4,TONES[i])
		if hit("note"+str(i),r) and not listening:
			panel(r.grow(6),Color(WHITE,.09),17)
		middle(app.keys.name_for(Keys.MINI,NOTES[i]),r,48,INK if high else TONES[i],latin)
	if not listening:
		button("replay",mini_hint("再听一次   {repeat}"),Rect2(573,583,294,60),TEAL)
	var message := mini_hint("使用 {a} / {s} / {d} / {f} 或点击对应颜色") if not city.mission.quiet() else "剩余机会  %d    ·    三次失误会改走 B 线"%(3-mistakes)
	middle(message,Rect2(332,666,775,41),19,PALE)

func _draw_grid() -> void:
	label("把所有格子点亮",297,257,31,WHITE,413,HORIZONTAL_ALIGNMENT_LEFT,heavy)
	paragraph("每次操作会翻转本格和上下左右的格子。再次点击可撤销。",297,313,15,374,21,PALE,36)
	label("已点亮  %d / 9"%cells.count(1),296,467,24,TEAL)
	button("tips",mini_hint("提示一步   {tips}"),Rect2(297,520,246,60),GOLD)
	label(mini_hint("{left} {up} {down} {right} 移动，{space} 翻转"),293,650,19,GRAY)
	for i in 9:
		var r := Rect2(717+i%3*140,210+floori(i/3.)*141,127,126)
		var on: bool = cells[i]==1
		var hot := hit("cell"+str(i),r) or cursor==i
		panel(r,TEAL if on else FADE,14,5 if hot else 2,GOLD if hot else PALE)
		if on:
			star(r.get_center(),30,INK,4,.32)
		else:
			draw_circle(r.get_center(),9,GRAY)
	if showing>0 and memory:
		var tip: int = memory.front()
		var r := Rect2(714+tip%3*140,207+floori(tip/3.)*141,133,132)
		draw_arc(r.get_center(),49+sin(elapsed*6)*4,0,TAU,55,PINK,6,true)

func _draw_sync() -> void:
	middle(mini_hint("指针进入黄色区时按 {space}"),Rect2(274,213,892,57),31,WHITE,heavy)
	var bar := Rect2(334,384,772,57)
	panel(bar,FADE,14)
	var w := bar.size.x*(.43 if quality else .31)
	panel(Rect2(720-w*.5,bar.position.y,w,bar.size.y),GOLD,12)
	var x := 720+sin(angle)*bar.size.x*.5
	panel(Rect2(x-8,356,16,112),PINK if missed and flash>0 else WHITE,7,3,INK)
	for i in 3:
		star(Vector2(638+i*82,522),28,TEAL if hits>i else FADE)
	button("submit",mini_hint("同步   {space}"),Rect2(568,602,304,66),TEAL)

func _draw_lens() -> void:
	panel(Rect2(0,0,1440,76),INK)
	panel(Rect2(0,735,1440,75),INK)
	label("PLAY!    /    街头摄影",57,49,22,WHITE)
	label(mini_hint("移动鼠标或按 {left} {up} {down} {right}，把圆点放进取景框"),367,50,21,PALE,707,HORIZONTAL_ALIGNMENT_CENTER)
	label(mini_hint("{cancel}  返回"),1220,49,20,WHITE,186)
	var center := Vector2(720,405)
	var p: Vector2 = city.camera.unproject_position(subject_point)
	var close := lens.length()<58
	for i in 4:
		var v := Vector2(1,1).rotated(i*PI*.5)
		var a := center+v*79
		draw_line(a,a-Vector2(v.x*43,0),TEAL if close else WHITE,6,true)
		draw_line(a,a-Vector2(0,v.y*43),TEAL if close else WHITE,6,true)
	draw_circle(p,12,INK)
	draw_circle(p,8,TEAL if close else GOLD)
	middle(mini_hint("按 {f} 拍摄") if close else mini_hint("让黄色圆点靠近中心   ·   {f} 拍摄"),Rect2(360,737,720,73),22,TEAL if close else WHITE)
	if done:
		panel(Rect2(0,0,1440,810),Color(WHITE,flash*3))

func _sprite(p: Vector2, bitmap: Array, tones: Array, unit := 5.0) -> void:
	for y in bitmap.size():
		for x in bitmap[y].length():
			var n := int(bitmap[y][x])
			if n>0:
				panel(Rect2(p.x+(x-4)*unit,p.y+(y-4)*unit,unit+.2,unit+.2),tones[n-1])

func _draw_arcade() -> void:
	panel(Rect2(521,174,402,521),DARK,5,4,TEAL)
	for i in 22:
		var y := 185+fposmod(elapsed*163+i*31,489)
		for x in [653,784]:
			panel(Rect2(x,y,5,17),BLUEGRAY)
	middle("STAR DRIVE",Rect2(220,233,285,58),34,TEAL,latin)
	label("收集 10 颗星",251,360,23,GOLD)
	label("左右换道",251,413,19,WHITE)
	label("躲开红色路障",251,446,19,WHITE)
	chip("left",mini_hint("{left}    {a}"),Rect2(245,533,111,63))
	chip("right",mini_hint("{d}    {right}"),Rect2(367,533,111,63))
	label("%02d / 10"%hits,981,324,37,GOLD,210,HORIZONTAL_ALIGNMENT_LEFT,latin)
	label("TIME    %02d"%ceili(duration),981,405,23,WHITE,-1,HORIZONTAL_ALIGNMENT_LEFT,latin)
	for i in lives:
		gamepad(Vector2(1002+i*52,476),.87,PINK,INK)
	for item in river:
		var p := Vector2(587+item.lane*131,199+item.y*454)
		if item.star:
			star(p,25,GOLD,5,.5,elapsed)
		else:
			_sprite(p,["001111100","001121100","001111100","111111111","122112211","111111111","002000200","012000210","011000110"],[PINK,WHITE],6)
	_sprite(Vector2(587+cart*131,585),["000111000","001111100","011222110","311222113","311111113","031111130","011111110","312111213","311111113","002000200"],[PINK if flash>0 else TEAL,WHITE,BLUE],7)
	if state=="idle":
		button("submit",mini_hint("开始    {space}"),Rect2(567,348,308,70))

func shortcut(code: int) -> bool:
	if code in [KEY_ESCAPE,KEY_BACKSPACE]:
		accept("back")
		return true
	if done:
		if code in [KEY_ENTER,KEY_SPACE,KEY_KP_ENTER]:
			accept("retry")
		return true
	if mode in ["puzzle","recall"]:
		if code==KEY_R:
			_replay()
		var n := NOTES.find(code)
		if code>=KEY_1 and code<=KEY_4:
			n = code-KEY_1
		if n>=0:
			_note(n)
	elif mode in ["signal","patch"]:
		match code:
			KEY_LEFT,KEY_A: cursor = posmod(cursor-1,9)
			KEY_RIGHT,KEY_D: cursor = posmod(cursor+1,9)
			KEY_UP,KEY_W: cursor = posmod(cursor-3,9)
			KEY_DOWN,KEY_S: cursor = posmod(cursor+3,9)
			KEY_H: accept("tips")
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_F: _toggle(cursor)
		focus = "cell"+str(cursor)
	else:
		match code:
			KEY_LEFT,KEY_A: accept("left")
			KEY_RIGHT,KEY_D: accept("right")
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_F: accept("submit")
	return true

func accept(item: String) -> void:
	if item=="back":
		if state!="win":
			_leave(false)
		return
	if done:
		if item=="retry" and state=="fail":
			_start()
		return
	match item:
		"tips":
			showing = 2.45
			if memory:
				cursor = memory.front()
				focus = "cell"+str(cursor)
		"replay": _replay()
		"left": lane = maxi(0,lane-1)
		"right": lane = mini(2,lane+1)
		"submit":
			match mode:
				"photo":
					if lens.length()<58:
						app.sfx("shutter")
						_end(true)
					else:
						app.sfx("tick")
				"sync": _sync()
				"cabinet": state = "input"
		_:
			if item.begins_with("cell"):
				_toggle(int(item.right(1)))
			elif item.begins_with("note"):
				_note(int(item.right(1)))
