extends "res://src/ui/Page.gd"
const Showcase = preload("res://src/ui/Showcase.gd")
const SLOTS := "abcdef"
const PAGE := 12
var slot := 0
var cursor := 0
var shelf := []
var posters := {}
var display := Showcase.new()
var owned_only := false
var pick: Dictionary:
	get: return shelf[cursor] if shelf else {}

func configure(_value: String) -> void:
	add_child(display)
	shelf = store.store
	focus = "buy"

func displayed() -> Dictionary:
	for item in studio.interior.displayed:
		if item.slot==SLOTS[slot]:
			return item
	return {}

func _draw() -> void:
	var count: int = studio.interior.owned.size()
	head("家具店","PLAY!   /   COLLECTION    "+str(count)+"  OF  "+str(store.store.size()),Color("ff95c0"))
	chip("all","全部家具",Rect2(53,137,156,46),not owned_only)
	chip("owned","仓库  "+str(count),Rect2(221,137,156,46),owned_only)
	var page := floori(cursor/float(PAGE))
	chip("prev","上一页",Rect2(532,137,117,46))
	middle("%d  /  %d"%[page+1,maxi(1,ceili(float(shelf.size())/PAGE))],Rect2(649,137,102,46),18,PALE,latin)
	chip("next","下一页",Rect2(751,137,117,46))
	if not shelf:
		label("仓库空空的。先去看看能添置什么吧。",69,301,25,PALE,746)
	for i in PAGE:
		var n := i+page*PAGE
		if n>=shelf.size():
			break
		var offer: Dictionary = shelf[n]
		var number: int = offer.item
		var key := "prop_"+str(n)
		var r := Rect2(53+i%4*206,198+floori(i/4.)*170,196,157)
		var over := hit(key,r)
		var chosen := n==cursor
		panel(r,GOLD if chosen else PAPER,15,4 if over else 0,TEAL)
		if not posters.has(number):
			posters[number] = load("res://assets/items/%03d.png"%number)
		draw_texture_rect(posters[number],Rect2(r.position+Vector2(40,2),Vector2(116,116)),false)
		label("%03d"%number,r.position.x+12,r.position.y+24,14,BLUEGRAY,-1,HORIZONTAL_ALIGNMENT_LEFT,latin)
		if number in studio.interior.owned:
			tag("已购",Rect2(r.end.x-62,r.position.y+7,56,25),TEAL)
		else:
			label("¥"+str(offer.price),r.end.x-64,r.position.y+25,16,INK,53,HORIZONTAL_ALIGNMENT_RIGHT,latin)
		label(catalog.furniture[number-1],r.position.x+10,r.end.y-18,18,INK,176,HORIZONTAL_ALIGNMENT_CENTER,heavy)
	_preview()
	foot(menu("{left} {up} {down} {right} 浏览     {prev} / {next} 换位     {accept} 购买或摆放"),"decor")

func _preview() -> void:
	paper_box(Rect2(899,136,486,563),DEEP)
	if pick:
		display.exhibit(catalog.props[pick.item-1])
		draw_circle(Vector2(1140,281),121,FADE)
		draw_texture_rect(display.get_texture(),Rect2(946,143,388,277),false)
		label(catalog.furniture[pick.item-1],923,431,26,WHITE,435,HORIZONTAL_ALIGNMENT_CENTER,heavy)
	else:
		label("尚未选择家具",927,296,22,GRAY,428,HORIZONTAL_ALIGNMENT_CENTER)
	label("选择陈列位",928,478,18,GRAY)
	var old := displayed()
	var text: String = catalog.furniture[old.item-1] if old else "空位"
	label("当前  ·  "+text,1050,478,17,PALE,304,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 6:
		var r := Rect2(925+i*73,496,65,56)
		var filled: bool = studio.interior.displayed.any(func(x):return x.slot==SLOTS[i])
		chip("slot_"+str(i),SLOTS[i].to_upper(),r,slot==i,GOLD,21)
		if filled:
			draw_circle(r.position+Vector2(52,12),4,PINK)
	var action := "选择物品"
	if pick:
		var has: bool = pick.item in studio.interior.owned
		action = "移到 "+SLOTS[slot].to_upper() if has else "购买并摆放   ¥ "+str(pick.price)
	button("buy",action,Rect2(924,578,292,64),GOLD,20)
	button("clear","收起",Rect2(1227,578,131,64),PALE,20)
	label("替换的家具会回到仓库，移动不收费。",928,677,17,PALE,420)

func _move(n: int) -> void:
	if not shelf:
		return
	cursor = posmod(n,shelf.size())
	focus = "prop_"+str(cursor)
	app.sfx("tick")

func _page(increment: int) -> void:
	var pages := maxi(1,ceili(shelf.size()/float(PAGE)))
	_move(posmod(floori(cursor/float(PAGE))+increment,pages)*PAGE)

func wheel(code: int) -> bool:
	if code in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		_page(-1 if code==MOUSE_BUTTON_WHEEL_UP else 1)
		return true
	return false

func shortcut(code: int) -> bool:
	match code:
		KEY_A,KEY_LEFT: _move(cursor-1)
		KEY_D,KEY_RIGHT: _move(cursor+1)
		KEY_W,KEY_UP: _move(cursor-4)
		KEY_S,KEY_DOWN: _move(cursor+4)
		KEY_Q,KEY_E: slot = posmod(slot+(-1 if code==KEY_Q else 1),6)
		KEY_PAGEUP,KEY_PAGEDOWN: _page(-1 if code==KEY_PAGEUP else 1)
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: accept("buy")
		KEY_TAB: accept("all" if owned_only else "owned")
		KEY_DELETE: accept("clear")
		_: return false
	return true

func accept(item: String) -> void:
	if navigate(item):
		return
	if item in ["all","owned"]:
		owned_only = item=="owned"
		shelf = store.store.filter(func(p):return p.item in studio.interior.owned) if owned_only else store.store
		cursor = 0
	elif item in ["next","prev"]:
		_page(1 if item=="next" else -1)
	elif item.begins_with("prop_"):
		_move(int(item.trim_prefix("prop_")))
	elif item.begins_with("slot_"):
		slot = int(item.right(1))
	elif item=="buy" and pick:
		if displayed().get("item")==pick.item:
			say("已经摆在这里了。")
		elif pick.item not in studio.interior.owned and studio.cash<pick.price:
			say("经费不足，再攒 ¥ "+str(pick.price-studio.cash)+" 就够了。")
		else:
			app.decorate(SLOTS[slot],pick.item)
	elif item=="clear":
		if displayed():
			app.decorate(SLOTS[slot],0)
		else:
			say("这里已经是空位了。")
