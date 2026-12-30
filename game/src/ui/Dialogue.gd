extends "res://src/ui/Page.gd"
const StoryCast = preload("res://src/ui/StoryCast.gd")
const RealityBreak = preload("res://src/ui/RealityBreak.gd")
var intro: RealityBreak
var intro_time := 0.0
var stage := StoryCast.new()
var phase := ""
var page := 0
var lines := []
var heading := ""
var clock := 0.0
var speech := ""
var speaker := ""
var glyphs := 0
var prev := ""
var move_in := 0.0
var key := ""
var district := ""
var side := 0
var previous_glyph := 0
var glitch := false

func configure(value: String) -> void:
	phase = value
	key = app.story_key
	var data: Dictionary = catalog.story[key]
	heading = data.title
	lines = data.open if phase=="open" else (data.open+data.close if phase=="outro" else data.close)
	var base: String = "m25" if key in catalog.ENDINGS else key
	district = catalog.zone(base)
	if phase=="close" and key in ["m00","m14","m15","m24"]:
		district = "club"
	if key=="m15" and phase=="open":
		district = "club"
	if base=="m25":
		district = "sunny" if key!="award" else "millennium"
	glitch = key in ["m15","m20"]
	focus = "advance"
	add_child(stage)

func _ready() -> void:
	if key=="m15" and phase=="open":
		intro = RealityBreak.new()
		add_child(intro)
	elif lines:
		_line()

func _reveal() -> void:
	intro.queue_free()
	intro = null
	_line()

func _line() -> void:
	speech = lines[page][1]
	prev = speaker
	speaker = lines[page][0]
	if speaker!=prev:
		side = 1-side
	stage.pose(speaker,1 if side else -1)
	clock = 0
	previous_glyph = 0
	move_in = 1
	app.sound.dialogue(speaker,true)

func _process(dt: float) -> void:
	super(dt)
	if intro:
		var previous := intro_time
		intro_time += dt
		if previous<RealityBreak.SLAM-.12 and intro_time>=RealityBreak.SLAM-.12:
			app.sfx("door")
		intro.frame(intro_time,app.options.get("shake",true))
		if intro_time>=RealityBreak.LENGTH:
			_reveal()
		return
	if not speech:
		return
	clock += dt
	move_in = maxf(0,move_in-dt*4.77)
	glyphs = mini(speech.length(),int(clock*27.0))
	if glyphs>previous_glyph+3:
		if glyphs<speech.length():
			app.sound.dialogue(speaker,false)
		previous_glyph = glyphs

func _draw() -> void:
	if intro:
		targets.clear()
		draw_texture_rect(intro.get_texture(),Rect2(0,0,1440,810),false)
		var delta := intro_time-RealityBreak.SLAM
		if delta>0.0:
			slant(Rect2(30,718,444,49),TEAL,11)
			middle("M15    /    游戏开发部活动室    ·    现实",Rect2(39,718,421,49),20,INK,heavy)
			if delta<.56:
				draw_set_transform(Vector2(1036,296),-.24,Vector2.ONE*(1.0+.35*exp(-delta*12)))
				label("砰！",0,0,88,GOLD,-1,HORIZONTAL_ALIGNMENT_LEFT,heavy,14,INK)
				draw_set_transform(Vector2.ZERO)
		chip("skip",menu("跳过  {cancel}"),Rect2(1241,6,157,37),false,WHITE,16)
		hit("advance",Rect2(0,51,1440,759))
		return
	if not speech:
		return
	targets.clear()
	view_photo(district,Rect2(-9,-7,1458,826))
	panel(Rect2(0,0,1440,810),Color("0b183153"))
	draw_rect(Rect2(0,0,1440,49),INK)
	var side_high := Models.CREW.find(speaker)
	var tint: Color = Models.PALETTE[side_high] if side_high>=0 else (Color("ab92ff") if glitch else TEAL)
	if side:
		draw_colored_polygon(PackedVector2Array([Vector2(0,49),Vector2(674,49),Vector2(508,613),Vector2(0,613)]),Color(INK,.84))
		draw_line(Vector2(675,49),Vector2(508,613),tint,15,true)
	else:
		draw_colored_polygon(PackedVector2Array([Vector2(766,49),Vector2(1440,49),Vector2(1440,613),Vector2(950,613)]),Color(INK,.84))
		draw_line(Vector2(762,49),Vector2(949,613),tint,15,true)
	var x := 301 if side else 1133
	dots(Rect2(x-230,81,435,422),Color("496083"),18,2)
	draw_circle(Vector2(x,344),231,Color(tint,.32))
	for i in 4:
		var y := 167+i*86
		star(Vector2(x-181+(i%2)*371,y),16+sin(elapsed*3+i)*8,tint,4,.32)
	var out := pow(move_in,3)*102
	var rect := Rect2(x-334+(-out if side else out),51,669,701)
	draw_texture_rect(stage.get_texture(),rect,false)
	if glitch and (speaker in ["Kei (Prototype)","Malkuth (Raid)"] or key=="m15" and page>4):
		for i in 9:
			panel(Rect2(fposmod(elapsed*433+i*373,1555)-240,71+posmod(i*187,468),285,5+i%3*3),Color("9454fa88"))
	var context: String = "游戏开发部  /  现实" if district=="club" else District.NAMES[district]
	if key in Catalog.ENDINGS:
		context = "千禧游戏展  /  ENDING "+["A","B","C"][Catalog.ENDINGS.find(key)]
	label(context,39,33,18,TEAL,399)
	label(heading,437,33,20,WHITE,554,HORIZONTAL_ALIGNMENT_CENTER,heavy)
	label("%02d  /  %02d"%[page+1,lines.size()],1049,33,18,PALE,159,HORIZONTAL_ALIGNMENT_RIGHT,latin)
	panel(Rect2(0,681,1440,129),INK)
	panel(Rect2(87,567,1266,196),INK,24)
	panel(Rect2(87,558,1266,195),WHITE,24,4,INK)
	var nameplate := Rect2(129,518,326,66)
	slant(nameplate,INK,16)
	slant(Rect2(136,516,314,60),tint,14)
	middle(catalog.names.get(speaker,speaker),Rect2(154,516,273,60),28,INK,heavy)
	var sub := split_text(speech,34)
	for i in sub.size():
		var count := mini(glyphs,sub[i].length())
		if count>0:
			label(sub[i].left(count),148,645+i*48,30,INK,1124,HORIZONTAL_ALIGNMENT_LEFT,heavy)
		glyphs -= sub[i].length()
	glyphs = mini(speech.length(),int(clock*27.0))
	if glyphs==speech.length():
		arrow(Vector2(1295,715+sin(elapsed*6)*4),12,BLUE,PI*.5)
	label(menu("鼠标左键  /  {accept}   继续"),1023,792,17,PALE,299,HORIZONTAL_ALIGNMENT_RIGHT)
	label("GAME DEVELOPMENT DEPT.",113,792,16,GRAY,-1,HORIZONTAL_ALIGNMENT_LEFT,latin)
	chip("skip",menu("跳过  {cancel}"),Rect2(1241,6,157,37),false,WHITE,16)
	hit("advance",Rect2(0,51,1440,759))

func shortcut(code: int) -> bool:
	match code:
		KEY_ENTER,KEY_SPACE,KEY_KP_ENTER,KEY_F,KEY_RIGHT: accept("advance")
		KEY_ESCAPE,KEY_BACKSPACE: accept("skip")
		KEY_LEFT:
			if page>0:
				page -= 1
				_line()
	return true

func accept(item: String) -> void:
	if intro and item=="advance":
		_reveal()
		return
	if item=="advance" and glyphs<speech.length():
		clock = speech.length()*.06+1.0
		glyphs = speech.length()
	elif item=="advance" and page<lines.size()-1:
		page += 1
		_line()
	else:
		app.after_dialogue(phase)
