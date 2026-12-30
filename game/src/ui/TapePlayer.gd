extends "res://src/ui/Page.gd"

# Unlocks come from the mission service. Listening is local and never issues a new save command.
const SEEK := Rect2(93,530,478,42)
const STICKERS := [TEAL,GOLD,Color("ff91b4"),Color("94b6ff"),Color("beadff")]
var player := AudioStreamPlayer.new()
var collection := []
var index := 0
var tape: Dictionary
var track_position := 0.0
var length := 1.0
var previous_song := ""
var paused := false

func configure(value: String) -> void:
	collection = board.history.tapes.duplicate()
	collection.sort()
	index = maxi(0,collection.find(int(value)))
	focus = "pause"

func _ready() -> void:
	previous_song = app.sound.track
	app.music("off")
	add_child(player)
	_play()

func _play() -> void:
	player.stop()
	tape = catalog.tapes[collection[index]-1]
	var stream: AudioStreamOggVorbis = load("res://assets/audio/"+tape.track+".ogg")
	stream.loop = true
	player.stream = stream
	player.volume_linear = float(app.options.music)
	length = maxf(.01,stream.get_length())
	paused = false
	player.stream_paused = false
	track_position = 0.0
	if app.sound.active:
		player.play()
	focus = "pause"

func _process(dt: float) -> void:
	super(dt)
	if not paused:
		track_position = player.get_playback_position() if player.playing else fposmod(track_position+dt,length)

func _stamp(seconds: float) -> String:
	return "%02d:%02d" % [floori(seconds/60),floori(seconds)%60]

func _draw() -> void:
	head("黄金卡带","PLAY!   /   SOUND COLLECTION",GOLD)
	var number: int = collection[index]
	var location: String = catalog.contract.tapes[number-1].district
	var tint: Color = STICKERS[(number-1)%5]
	paper_box(Rect2(54,143,559,550),DEEP)
	view_photo(location,Rect2(74,163,519,290),true)
	panel(Rect2(74,163,519,290),Color("0d193145"))
	tag("TRACK    /    %02d"%number,Rect2(66,178,180,43),GOLD)
	var circle := Vector2(335,307)
	draw_circle(circle,128,Color("0a172fe8"))
	for i in 12:
		draw_arc(circle,68+i*4.8,0,TAU,92,Color("354269"),1.7,true)
	var turn := track_position*1.12
	for i in 2:
		var angle := turn+i*PI
		for j in 7:
			draw_arc(circle,75+j*7.7,angle,angle+.34,14,Color("dceefc60"),2.4,true)
	draw_circle(circle,60,tint)
	draw_circle(circle,49,INK,false,2,true)
	draw_circle(circle,10,INK)
	for i in 4:
		star(circle+Vector2.RIGHT.rotated(turn+i*PI*.5)*33,11 if i==0 else 6,INK,4,.34,turn)
	label(tape.song,91,507,29,WHITE,292,HORIZONTAL_ALIGNMENT_LEFT,heavy)
	label(_stamp(track_position)+"   /   "+_stamp(length),385,507,19,PALE,187,HORIZONTAL_ALIGNMENT_RIGHT,latin)
	hit("seek",SEEK)
	fill(Rect2(93,546,478,9),track_position/length,tint,INK)
	draw_circle(Vector2(93+478*track_position/length,550),10,WHITE)
	button("prev","上一张",Rect2(91,594,138,63),tint,19)
	button("pause","播放" if paused else "暂停",Rect2(243,594,178,63),GOLD,21)
	button("next","下一张",Rect2(435,594,138,63),tint,19)
	paper_box(Rect2(639,143,745,550),PAPER)
	tag("开发部    /    幕后花絮",Rect2(625,166,237,42),tint)
	label(District.NAMES[location],991,197,18,BLUEGRAY,349,HORIZONTAL_ALIGNMENT_RIGHT)
	label(tape.title,681,265,36,INK,586,HORIZONTAL_ALIGNMENT_LEFT,heavy)
	draw_line(Vector2(681,284),Vector2(1343,284),Color("d5e0f6"),2)
	for i in 3:
		var text: Array = tape.lines[i]
		var y := 313+i*127
		var point := Vector2(727,y+42)
		var hue: Color = STICKERS[posmod(Models.CREW.find(text[0]),5)]
		draw_circle(point,45,hue)
		photo(text[0],Rect2(point-Vector2(49,58),Vector2(98,98)))
		label(catalog.names.get(text[0],text[0]),799,y+17,18,BLUE,366,HORIZONTAL_ALIGNMENT_LEFT,heavy)
		paragraph(text[1],799,y+54,24,538,21,INK,30)
	foot(menu("{left} / {right}   切换卡带       {space}   播放或暂停       点击进度条跳转       {cancel}   返回收藏"))

func shortcut(code: int) -> bool:
	match code:
		KEY_LEFT,KEY_A: accept("prev")
		KEY_RIGHT,KEY_D: accept("next")
		KEY_SPACE: accept("pause")
		_: return false
	return true

func accept(item: String) -> void:
	match item:
		"back":
			player.stop()
			if not previous_song.is_empty():
				app.music(previous_song)
			app.open_panel("archive","tape_"+str(collection[index]))
		"prev","next":
			index = posmod(index+(-1 if item=="prev" else 1),collection.size())
			_play()
		"pause":
			paused = not paused
			player.stream_paused = paused
		"seek":
			track_position = clampf((get_local_mouse_position().x-SEEK.position.x)/SEEK.size.x,0,.997)*length
			if app.sound.active:
				player.seek(track_position)
			focus = "pause"
