extends "res://src/ui/Page.gd"
var actions := []
var heading := ""
var summary := ""
var confirm := false

func configure(value: String) -> void:
	subject = value
	var mission: bool = city and city.mission.active
	match subject:
		"failed":
			heading = "重新集结"
			summary = app.failure
			actions = [["retry","从本局起点重试"],["abandon","放弃并返回白板"],["help","调整难度"]] if mission else [["home","回到活动室"],["title","返回标题"]]
		"restore":
			heading = "继续上次行动"
			var key: String = catalog.key(board.active.choice)
			summary = "上次在「"+catalog.title(key)+"」中退出。将从本局起点恢复。"
			actions = [["restore","继续行动"],["abandon","放弃并返回白板"],["title","返回标题"]]
			if board.active.version!=catalog.edition:
				summary = "任务内容已更新。请放弃这个旧版本局次后重新出发。"
				actions.remove_at(0)
		_:
			heading = "暂停一下"
			summary = "本次行动已登记。退出后再次打开存档，会从本局起点继续。" if mission else "已结算的行动、研发、家具与卡带均自动保存。"
			actions = [["resume","回到现场"],["help","操作与设置"],["road","回到路面"]]
			if mission:
				actions.append_array([["retry","从头重试"],["abandon","放弃本局"]])
			else:
				actions.append_array([["board","任务白板"],["home","返回活动室"]])
			actions.append(["tour",menu("海湾摄影  ·  {tour}")])
			actions.append(["career","生涯战绩"])
			if app.session.account.role=="admin":
				actions.append(["admin","管理员 · 战斗辅助"])
			actions.append(["title","返回标题"])
	focus = actions[0][0]

func _draw() -> void:
	targets.clear()
	panel(Rect2(0,0,1440,810),Color("0c1530b8"))
	paper_box(Rect2(373,69,694,673),INK)
	dots(Rect2(384,94,662,604),FADE,17,1.4)
	tag("PLAY!    /    SAVE   0"+str(app.session.slot),Rect2(574,49,293,51),TEAL)
	middle("确定放弃？" if confirm else heading,Rect2(401,111,638,85),43,GOLD,heavy)
	var note := "本局尚未结算的目标将被清空，已入账的奖励会保留。" if confirm else summary
	label(note,426,228,19,WHITE,589,HORIZONTAL_ALIGNMENT_CENTER)
	if confirm:
		button("cancel","继续保留",Rect2(471,353,498,79),TEAL)
		button("drop","放弃本局",Rect2(471,459,498,79),PINK)
		return
	var height := 39.0 if actions.size()>=9 else 45.0 if actions.size()>=7 else (55.0 if actions.size()>4 else 69.0)
	var gap := 8.0 if actions.size()>=9 else 11.0 if actions.size()>=8 else 16.0
	for i in actions.size():
		var start := 266 if actions.size()>4 else 319
		button(actions[i][0],actions[i][1],Rect2(476,start+i*(height+gap),487,height),GOLD if i==0 else PALE,22)

func accept(item: String) -> void:
	if confirm:
		if item=="drop":
			app.abandon()
		else:
			confirm = false
			focus = actions.front()[0]
		return
	match item:
		"back":
			if subject=="pause":
				app.resume_world()
			else:
				app.show_title()
		"resume": app.resume_world()
		"restore": app.restore_run()
		"road":
			city.return_to_road()
			app.resume_world()
		"tour": app.view_city()
		"career": app.open_panel("career","pause")
		"admin": app.open_panel("account","pause")
		"help": app.open_panel("help")
		"title": app.show_title()
		"home": app.travel("club")
		"board": app.open_panel("board")
		"retry": app.replay()
		"abandon":
			confirm = true
			focus = "cancel"
