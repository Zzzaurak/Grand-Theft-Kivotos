extends "res://src/ui/Page.gd"

var confirm_new := false

func configure(_value: String) -> void:
	focus = "retry"

func _draw() -> void:
	targets.clear()
	panel(Rect2(0,0,1440,810),Color("0c1932dc"))
	paper_box(Rect2(337,156,766,490),PAPER)
	var pending: bool = not app.session.profile.pending.is_empty()
	tag("正在等待确认" if pending else "同步提示",Rect2(317,189,247,56),GOLD)
	label(app.problem,384,324,26,INK,671,HORIZONTAL_ALIGNMENT_LEFT,heavy)
	var note := "操作已暂存在本机。连接恢复后会重新确认同一笔操作，避免重复扣费或领奖。" if pending else "可以重新连接本机游戏服务。若其他窗口改动了存档，会读取最新状态。"
	if app.old_context=="authrequired":
		note = "新玩家从空白档开始。原玩家证与未确认操作会保留为本机备份。" if confirm_new else "请检查是否打开了正确的存档目录。也可先备份本机玩家证，再创建新玩家。"
		var next := "新建玩家"
		if app.session.profile.parked_guest:
			next = "恢复游客"
			note = "原账号的玩家证与未确认操作会保留为本机备份。将恢复上次单独登录前的游客。"
		chip("new",("确认备份并" if confirm_new else "备份并")+next,Rect2(386,452,277,49),true,PINK if confirm_new else GOLD)
	paragraph(note,383,385,30,660,21,BLUEGRAY,33)
	button("retry","重新连接",Rect2(384,531,353,66),TEAL)
	button("quit","退出游戏",Rect2(754,531,302,66))

func accept(item: String) -> void:
	if item=="retry":
		app.retry_sync()
	elif item=="new":
		if confirm_new:
			app.replace_player()
		else:
			confirm_new = true
	elif item=="quit":
		app.close_game()
