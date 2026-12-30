extends "res://src/ui/AccountForm.gd"

var username: LineEdit
var password: LineEdit
var registering := false
var bring := true
var account: Dictionary:
	get: return app.session.account

func configure(value: String) -> void:
	subject = value
	focus = "login" if account.role=="guest" else ("invulnerable" if account.role=="admin" else "password")

func _ready() -> void:
	if account.role!="guest":
		return
	username = LineEdit.new()
	password = LineEdit.new()
	_prepare(username,299,"3 至 24 位英文字母、数字或下划线",24)
	_prepare(password,393,"8 至 128 个字符",128,true)
	username.grab_focus()

func _draw() -> void:
	head("玩家账号","PLAY!   /   PLAYER ID",TEAL,subject=="pause")
	var guest: bool = account.role=="guest"
	paper_box(Rect2(211,160,1018,502),PAPER)
	panel(Rect2(211,160,292,502),BLUE,22)
	dots(Rect2(226,179,257,458),Color("3379ec"),15,1.55)
	tag("PLAYER   /   ID",Rect2(188,194,208,46),GOLD)
	draw_circle(Vector2(357,379),116,PALE)
	var card: Dictionary = app.session.career_card
	var hero := "Kei" if account.role=="admin" else "Momoi"
	if card:
		hero = String(card.hero).capitalize()
	photo("Shiroko" if guest else hero,Rect2(235,257,244,244))
	middle("本机游客" if guest else str(account.name),Rect2(231,522,252,54),29,WHITE,heavy)
	var badge := {"guest":"进度自动保存","admin":"管理员 · 全解锁","player":"已登录"}
	middle(badge[account.role],Rect2(237,565,240,37),18,WHITE)
	if not guest and card.get("badge"):
		tag(Catalog.BADGES[card.badge][0],Rect2(251,610,212,36),GOLD)
	if subject!="pause":
		chip("career","生涯战绩",Rect2(1068,40,161,52),false,GOLD)
	if guest:
		_guest()
	else:
		_signed_in()
	if problem:
		label(problem,555,635,18,Color("b62b55"),586)
	foot("账号和存档保存在本机游戏服务中。  "+menu("{cancel} 返回"))

func _guest() -> void:
	chip("login","登录",Rect2(555,199,284,52),not registering)
	chip("register","注册并绑定游客",Rect2(855,199,284,52),registering,GOLD)
	label("账号",557,287,19,INK)
	label("密码",557,381,19,INK)
	if registering:
		label("绑定本机三个档位，保留所有进度。",555,491,19,BLUEGRAY,581)
	else:
		var box := Rect2(555,464,585,49)
		var hot := hit("bring",box)
		panel(box,PALE if hot else PAPER,9)
		panel(Rect2(562,476,25,25),BLUE if bring else WHITE,6,2,BLUE)
		if bring:
			draw_polyline(PackedVector2Array([Vector2(568,488),Vector2(573,493),Vector2(582,482)]),WHITE,3,true)
		label("自动迁入游客进度，重号换到空位" if bring else "保留游客进度，退出账号后恢复",601,496,19,INK,520)
	button("submit","注册并保存进度" if registering else "登录账号",Rect2(555,534,585,65),GOLD)

func _signed_in() -> void:
	label("战斗辅助" if account.role=="admin" else "存档已绑定",555,247,33,INK,564,HORIZONTAL_ALIGNMENT_LEFT,heavy)
	label("已使用 %d / 3 个存档位，结算后自动保存。"%app.session.slots.size(),555,292,20,BLUEGRAY,583)
	if account.role=="admin":
		for i in 2:
			var key := ["invulnerable","oneShot"][i] as String
			var on: bool = account[key]
			var r := Rect2(555,326+87*i,584,71)
			var hot := hit(key,r)
			panel(r,WHITE,13,3 if hot else 0,BLUE)
			label(["无敌  ·  队员与载具","秒杀  ·  命中即击退"][i],579,r.position.y+44,22,INK)
			var tint := TEAL if on else PALE
			panel(Rect2(r.end.x-107,r.position.y+16,82,39),tint,20)
			draw_circle(Vector2(r.end.x-(45 if on else 87),r.position.y+35),14,INK)
			label("开" if on else "关",r.end.x-(95 if on else 59),r.position.y+42,18,INK)
	else:
		paragraph("下次启动时会自动登录。退出账号后，仍可用账号和密码找回这里的全部进度。",555,365,25,570,21,INK,36)
	if subject=="pause":
		button("back_to_pause","返回暂停菜单",Rect2(555,534,584,65),TEAL)
	else:
		button("password","修改密码",Rect2(555,534,280,65),TEAL)
		button("logout","退出账号并返回游客",Rect2(850,534,289,65),GOLD,21)

func accept(item: String) -> void:
	match item:
		"back","back_to_pause": app.back()
		"login","register":
			registering = item=="register"
			problem = ""
			username.grab_focus()
		"bring": bring = not bring
		"submit":
			if not username.text.strip_edges() or password.text.is_empty():
				problem = "请填写账号和密码。"
				return
			app.account_action("register" if registering else "login",username.text,password.text,bring)
		"career": app.open_panel("career","account")
		"password":
			if account.role!="guest" and subject!="pause":
				app.open_panel("password")
		"invulnerable","oneShot","logout": app.account_action(item)
