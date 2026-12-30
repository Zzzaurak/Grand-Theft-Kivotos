extends "res://src/ui/AccountForm.gd"

func _ready() -> void:
	focus = "submit"
	_prepare(LineEdit.new(),210,"请输入当前密码",128,true)
	_prepare(LineEdit.new(),317,"8 至 128 个字符，不能与当前密码相同",128,true)
	_prepare(LineEdit.new(),424,"再输入一次新密码",128,true)
	edits.front().grab_focus()

func _draw() -> void:
	head("修改密码","PLAY!   /   ACCOUNT SECURITY",GOLD)
	paper_box(Rect2(211,145,1018,541),PAPER)
	panel(Rect2(211,145,292,541),BLUE,22)
	dots(Rect2(226,164,257,496),Color("3379ec"),15,1.55)
	tag("SECURITY",Rect2(188,187,202,46),GOLD)
	draw_circle(Vector2(357,368),116,PALE)
	photo("Kei",Rect2(234,246,246,246))
	middle("账号安全",Rect2(225,517,264,46),30,WHITE,heavy)
	middle("改密后会更新玩家证",Rect2(222,579,270,35),19,WHITE)
	middle("三个档位均保留",Rect2(222,615,270,35),19,WHITE)
	for i in 3:
		label(["当前密码","新密码","确认新密码"][i],557,196+107*i,20,INK,-1,HORIZONTAL_ALIGNMENT_LEFT,heavy)
	var message := "修改后保持登录，旧密码立即失效。" if not problem else problem
	label(message,556,524,19,BLUEGRAY if not problem else Color("b62b55"),583)
	button("submit","确认修改",Rect2(555,566,354,68),GOLD)
	button("cancel","取消",Rect2(928,566,211,68),TEAL)
	foot(menu("{cancel} 返回账号页"))

func accept(item: String) -> void:
	if item in ["back","cancel"]:
		app.back()
		return
	if item!="submit" or app.busy:
		return
	if edits.any(func(entry):return entry.text.is_empty()):
		problem = "请填写当前密码，并输入两次新密码。"
	elif edits[1].text!=edits[2].text:
		problem = "两次输入的新密码不一致。"
		edits[2].clear()
		edits[2].grab_focus()
	elif edits[0].text==edits[1].text:
		problem = "新密码不能与当前密码相同。"
		edits[1].grab_focus()
	else:
		for entry in edits:
			entry.editable = false
		await app.change_password(edits[0].text,edits[1].text)
		if not is_queued_for_deletion():
			for entry in edits:
				entry.editable = true
			edits[0].clear()
			edits[0].grab_focus()
		return
	app.sfx("warn")
