extends RefCounted

const Fieldwork = preload("res://src/play/Fieldwork.gd")
const Models = preload("res://src/world/Models.gd")
const Course = preload("res://src/play/Course.gd")
const Arena = preload("res://src/play/Arena.gd")
const Targets = preload("res://src/play/Targets.gd")
const GOLD := Color("ffcd3f")
const TEAL := Color("43f2d1")
const PINK := Color("ff6fa7")
const BLUE := Color("63c7ff")
const ZEN := ["signal","puzzle","recall","sync","cabinet","patch"]
const BATTLES := ["wave","duel","boss","defend","convoy","chase","break","split","finale","evade"]
const GATES := ["sprint","ride","bike","circuit","drive","race","bridge","escape","drift","escort","jump","stealth","paint"]
var world
var bank: Node3D
var course := Course.new()
var arena := Arena.new()
var targets := Targets.new()
var active := false
var key := ""
var plan := {}
var story := {}
var definition := {}
var pending := []
var transcript := []
var lanes := []
var completed_targets := []
var step := ""
var approach := ""
var action := ""
var end_id := ""
var instruction := ""
var detail := ""
var hint := ""
var travel := false
var stage_start := Vector3.ZERO
var started := false
var playing := false
var index := 0
var count := 0
var total := 0
var time := 0.0
var timer := -1.0
var transition := 0.0
var photo_time := 0.0
var start_choice := 0
var hold := 0.0
var last_member := -1
var pins := []
var entities := []
var records := []
var cargo := []
var clip_text := ""
var opening := 0.0

func setup(parent: Node3D, choice: Dictionary) -> void:
	world = parent
	active = not choice.is_empty()
	if not active:
		return
	plan = choice
	key = world.app.catalog.key(choice)
	end_id = plan.Premiere.ending if plan.has("Premiere") else ""
	story = world.app.catalog.story[key]
	definition = world.app.catalog.games.get(key,{})
	if plan.has("Dual"):
		approach = plan.Dual.approach
		pending = definition[approach]+definition.shared
	elif end_id:
		pending = ["release"]
	else:
		pending = definition.steps.duplicate()
	course.world = world
	arena.world = world
	targets.world = world
	if key=="faust":
		bank = preload("res://src/play/Bank.gd").new()
		world.add_child(bank)
		bank.setup(self)
	if key=="e09":
		timer = 180.0
	elif key=="e10":
		timer = 60.0
	elif plan.has("StarTrial"):
		timer = 165.0 if world.app.options.get("easy",false) else 112.0
	instruction = story.title
	opening = 3.2

func quiet() -> bool:
	return active and approach=="quiet" and index<definition.quiet.size() and playing

func allows_rides() -> bool:
	if not active:
		return true
	if world.zone.bay:
		return true
	if key=="faust":
		return step=="escape"
	return key not in ["m12","m24","m25","secret","e10"] and step not in ["stealth","snipe","stars","rally","patch","signal","sync","recall","puzzle"] and (key!="m23" or arena.lane=="front")

func allowed_vehicle(kind: String) -> bool:
	if key in ["m03","cycle","faust"]:
		return kind=="bike"
	if step in ["drift","jump"]:
		return kind in ["light","heavy","car"]
	return true

func ride_toggle() -> void:
	if not active or world.rides.mounted():
		world.rides.toggle()
	elif step in ["ride","bike"] and playing:
		course.board()
	else:
		var ride = world.rides.nearest()
		if ride and not allowed_vehicle(ride.kind):
			world.notice("本段需要指定车型，按 {garage} 查看。")
		else:
			world.rides.toggle()

func noisy(focus: Dictionary) -> bool:
	if quiet() and not (step=="snipe" and focus.has("pad")):
		divert()
		return true
	if step=="stealth" and playing:
		world.failed("动静太大，优香已经发现你了！")
		return true
	return key=="m20" or step in ["patch","release"] or key=="m17"

func divert() -> void:
	if not quiet():
		return
	transcript.append("alarm")
	approach = "diverted"
	pending = pending.slice(0,index)+definition.loud+definition.shared
	_clear()
	world.crew.set_outfit(false)
	world.triggers.clear()
	world.sfx("siren")
	world.patrol.set_level(2,true)
	world.say(["Momoi","露馅了！剧本 B 启动，大家跟紧我！"],4)
	world.notice("改线成功  ·  进度保留，切换至正面突破",3)
	_begin()

func report() -> Dictionary:
	if key=="m02":
		return {"Broadcast":{"targets":completed_targets,"steps":transcript}}
	if key=="m23":
		return {"Squad":{"lanes":lanes}}
	if end_id:
		return {"Release":{"ending":end_id}}
	if plan.has("StarTrial"):
		return {"Trial":{"targets":completed_targets}}
	return {"Stages":{"steps":transcript}}

func show_task(title: String, help: String, n := 0) -> void:
	instruction = title
	detail = help
	total = n
	count = 0

func point(pair: Array) -> Vector3:
	if world.zone.bay:
		return world.zone.bay.address(world.zone.bay.origin,pair)
	return world.zone.safe_point(world.zone.street(pair),.72)

func drop_budget(truck: Node3D, amount: int) -> void:
	if key!="m05" or not playing or step not in ["convoy","snipe"]:
		return
	# Both approaches feed the same three physical pickups in the shared
	# collect stage. A case never edits cash or emits a second reward.
	var origin := truck.to_global(Vector3(0,1.46,-2.22))
	var ground := Vector3(origin.x,.07,origin.z)
	for i in mini(amount,3-cargo.size()):
		var landing: Vector3 = world.zone.safe_point(ground,1.94)
		for n in 18:
			var direction := Vector3.FORWARD.rotated(Vector3.UP,cargo.size()*2.21+n*.79)
			var candidate := ground+direction*(3.32+floorf(n/8.0)*2.9)
			if world.zone.is_clear(candidate,1.97) and cargo.all(func(c):return c.at.distance_to(candidate)>3.6):
				landing = candidate
				break
		cargo.append({"at":landing,"piece":world.effects.budget_case(origin,landing)})
	world.effects.wave(origin,3.12,GOLD,.5,true)
	world.effects.popup(origin+Vector3.UP*1.6,"经费箱  × "+str(amount),GOLD)
	world.sfx("reward")

func pin(place: Vector3, text: String, color := GOLD, radius := 1.54, action_id := "") -> Dictionary:
	var marker: Node3D = world.effects.marker(place,color,radius)
	var record := {"at":place,"name":text,"color":color,"r":radius,"node":marker,"action":action_id}
	pins.append(record)
	return record

func add_actor(asset: String, at: Vector3, size := 1.48) -> Node3D:
	var cast := Models.character(asset,size)
	world.add_child(cast)
	cast.position = at
	var delta: Vector3 = world.crew.body.position-cast.position
	cast.rotation.y = atan2(delta.x,delta.z)
	Models.idle(cast)
	Models.blob(cast,.39)
	entities.append(cast)
	return cast

func remove_pin(entry: Dictionary) -> void:
	if entry.get("node") and is_instance_valid(entry.node):
		entry.node.queue_free()
	pins.erase(entry)

func _clear() -> void:
	playing = false
	for item in pins.duplicate():
		remove_pin(item)
	for node in entities:
		if is_instance_valid(node):
			node.queue_free()
	entities.clear()
	targets.clear()
	course.clear()
	hint = ""
	hold = 0

func complete() -> void:
	if not playing or world.ended:
		return
	transcript.append(step)
	world.landmark = Vector3.INF
	count = total
	world.sfx("ok")
	_clear()
	world.effects.wave(where()+Vector3.UP*.15,2.4,TEAL)
	index += 1
	transition = .68
	clip_text = "目标完成"
	if index>=pending.size():
		transition = .92
		clip_text = "行动成功"
		world.patrol.reset()
		world.crew.active.safe = 4
		world.sfx("reward")
		world.triggers.clear()
		world.crew.active.pose(["Victory_Start","Victory_End","Normal_Idle"],.88)

func _begin() -> void:
	stage_start = where()
	step = pending[index]
	time = 0
	count = 0
	total = 0
	last_member = -1
	playing = true
	hold = 0
	if story.radio.has(step):
		world.say(story.radio[step])
	if bank:
		bank.stage(step)
	if step in ["stars","snipe","rally"]:
		targets.start(step)
	elif step in GATES:
		course.start(step)
	elif step in BATTLES:
		arena.start(step)
	else:
		_simple()
	if not world.rides.mounted():
		world.music_stage()

func where() -> Vector3:
	return world.crew.body.position

func _simple() -> void:
	if bank or Fieldwork.place(self):
		return
	var position := Vector3.ZERO
	match step:
		"swap":
			start_choice = world.crew.selected
			show_task("换一位队员上场","按 {team} 指定角色，或用 {previous} / {next} 切换")
		"meet":
			var guest: String = story.guest
			position = point([-3,-34] if key=="m10" else [-3,1])
			if key in ["m02","m19"]:
				position = point([5,-18])
			if key=="m17":
				position = world.zone.bay.sites.vault.at+Vector3(-6,0,-7)
				guest = "Kei (Prototype)"
			var who: String = world.app.catalog.names.get(guest,guest)
			show_task("与"+who+"会合" if key!="m17" else "靠近凯伊留下的影像","靠近标记，按 {use} 交谈")
			add_actor(guest,position)
			pin(position,who,TEAL,1.8)
		"collect","relay","tag":
			if key=="m05" and step=="collect":
				show_task("回收经费箱","开车或步行靠近金色箱子，按 {lock} 找最近的一箱",cargo.size())
				for i in cargo.size():
					var drop: Dictionary = cargo[i]
					var marker := pin(drop.at,"经费箱 "+str(i+1),GOLD,1.56)
					marker.piece = drop.piece
					entities.append(drop.piece)
				cargo.clear()
				world.focus_goal()
				return
			var list := [[-2,2],[12,0],[1,-15]]
			var item := "物资"
			var mode := "进入标记收集"
			if step=="relay":
				item = "中继站"
				mode = "依次进入标记，按 {use} 接通"
				list = [[0,0],[17,0],[36,-2]]
			elif step=="tag":
				item = "像素涂鸦"
				mode = "靠近蓝色标记按 {use}，投放图案"
				list = [[6,13],[15,-5],[-5,-20]]
			else:
				item = {"m08":"描图纸","m15":"备份碎片",
					"b04":"漂流瓶","e01":"餐盒","e03":"甜甜圈","e08":"补给箱"}.get(key,"物资")
				if key=="e03":
					list = [[-3,-2],[-16,2],[-30,0]]
				elif key=="b04":
					list = [[-7,36],[6,36],[24,36]]
				elif key=="m15":
					world.patrol.set_level(5,true)
			show_task("接通"+item if step=="relay" else (("留下" if step=="tag" else "找回")+item),mode,list.size())
			for i in list.size():
				var p := point(list[i])
				pin(p,item+" "+str(i+1),BLUE if step=="tag" else GOLD,1.31)
				if step=="collect":
					var piece := Models.box(world,p+Vector3.UP*1.1,Vector3(.66,.65,.66),GOLD)
					piece.rotation = Vector3(.28,.28,.18)
					pins[-1].piece = piece
					entities.append(piece)
		"reach":
			position = point([0,31] if key in ["m14","e10"] else [0,-34])
			show_task("抵达"+{"m13":"取件终端","m14":"中央金库","e10":"休息区"}.get(key,"终点"),"进入绿色标记即可完成")
			pin(position,"终点",TEAL,2.2)
		"disguise":
			show_task("换上晚宴工作服","按 {costume} 更换服装，按 {divert} 可直接启动 B 计划")
		"release":
			show_task("提交《"+world.app.catalog.title(end_id)+"》","在游戏展电脑前按 {use} 确认提交")
			pin(point([0,-4.21]),"提交版本",GOLD,1.64)
			add_actor("Yuuka",point([1.66,-3.77]))
			add_actor("Noa",point([-1.66,-3.77]))
		"photo":
			show_task("为"+{"m04":"停车坪","m05":"预算车","m08":"港口徽章","b02":"广场","e07":"新涂装"}.get(key,"现场")+"留影","到拍摄点按 {use}，调整取景后确认")
			position = point([-3.5,4])
			pin(position,"拍摄点",TEAL,1.66)
		_:
			if step in ZEN:
				_terminal()
			else:
				push_error("Missing stage "+step)

func _terminal() -> void:
	var task: String = {"puzzle":"破解彩灯顺序","signal":"连接通讯频道","sync":"同步二号手柄","recall":"重现回忆旋律",
		"cabinet":"开始像素高速","patch":"让柚子写入补丁"}[step]
	var at := point([0,-3])
	match step:
		"sync": at = world.zone.bay.sites.vault.at if key=="m20" else point([35,-5])
		"recall": at = world.zone.bay.sites.vault.at+Vector3(7,0,-4) if key=="m17" else point([0,-5])
		"patch":
			world.patrol.clear_hazards()
			world.crew.select(2)
			at = point([0,12])
		"cabinet": at = point([6,-4.4])
		"signal":
			if key=="m10":
				at = point([0,-23])
	show_task(task,"走到标记按 {use}，按屏幕提示操作")
	pin(at,"街机" if step=="cabinet" else "终端",TEAL,1.58)
	if step!="cabinet":
		var display := Models.box(world,at+Vector3.UP*1.08,Vector3(1.13,1.91,.54),Color("354975"))
		Models.box(display,Vector3(0,.27,0),Vector3(.94,1.08,.61),TEAL,true)
		entities.append(display)

func focus_items() -> Array:
	return targets.available() if active and playing else []

func pop_target(target: Dictionary) -> void:
	targets.pop(target)

func ground_goal() -> Vector3:
	# Combat tells and the air targets have their own sightlines. GPS follows
	# actionable ground objectives, including moving escort and pickup pins.
	if not playing or pins.is_empty() or step in ["stars","snipe","rally"]:
		return Vector3.INF
	if step in BATTLES and step not in ["defend","split","break"]:
		return Vector3.INF
	return goal()

func goal() -> Vector3:
	if not active or not playing:
		return Vector3.INF
	if step in ["stars","snipe","rally"]:
		return targets.nearest()
	if step in BATTLES and arena.goal().is_finite():
		return arena.goal()
	if step in GATES and course.goal().is_finite():
		return course.goal()
	if pins.is_empty():
		return Vector3.INF
	if step=="relay" or step in GATES:
		return pins.front().at
	var nearest := Vector3.INF
	for item in pins:
		if where().distance_squared_to(item.at)<where().distance_squared_to(nearest):
			nearest = item.at
	return nearest

func open_puzzle(mode: String) -> void:
	if world.stopped:
		return
	action = mode
	world.freeze(true)
	world.app.call_deferred("open_panel","mini",mode)

func response(success: bool, grade: int) -> void:
	if not success:
		if quiet():
			divert()
		elif step=="split":
			world.notice("信号中断，再试一次。")
		else:
			world.notice("按 {use} 可以重新尝试。")
		return
	if grade>0:
		records.append({"name":instruction,"score":grade})
	if grade>85:
		world.highlight("streak")
	if step=="split":
		arena.link_done()
	else:
		if step=="patch":
			world.patrol.reset()
		if step=="photo":
			photo_time = .36
		complete()
		if step=="vault":
			bank.open_vault()

func _tick_simple(dt: float) -> void:
	if step=="swap":
		if world.crew.selected!=start_choice:
			complete()
		return
	if step=="disguise":
		if world.crew.dress:
			complete()
		return
	if step=="patch":
		arena.patch(dt)
	var pos := where()
	for pin_item in pins.duplicate():
		if pin_item.has("piece"):
			pin_item.piece.rotation.y += dt*1.63
		if pos.distance_to(pin_item.at)>pin_item.r+(1.84 if world.rides.mounted() else .84):
			continue
		if step=="relay" and pin_item!=pins.front():
			hint = "请先接通 "+pins.front().name
			continue
		if step!="collect":
			hint = "{use}   "+("取景" if step=="photo" else pin_item.name)
			if not world.interact:
				continue
		if step=="mask":
			complete()
			transition = 1.65
			bank.mask_up()
			return
		if step=="vault":
			open_puzzle("puzzle")
			return
		if step in ZEN or step=="photo":
			open_puzzle(step)
			return
		if step in ["collect","tag","relay"]:
			if pin_item.has("piece"):
				pin_item.piece.hide()
				if key in ["m05","faust"]:
					world.effects.popup(pin_item.at+Vector3.UP*1.45,"回收  %d / %d"%[count+1,total],GOLD)
					world.fight.streak_gain()
			if step=="tag" and key=="b02":
				Fieldwork.paint(world,pin_item)
			elif step=="tag":
				var tag: Node3D = world.effects.star_target(pin_item.at+Vector3.UP*1.68,PINK)
				tag.scale *= 2.3
				tag.rotation.y = world.yaw
			world.effects.burst(pin_item.at+Vector3.UP,TEAL,12)
			world.sfx("star")
			count += 1
			if world.zone.bay:
				world.landmark = Vector3.INF
				world.notice(pin_item.name+"   ·   "+str(count)+" / "+str(total),1.6)
			remove_pin(pin_item)
			if count>=total:
				complete()
			return
		complete()
		return

func update(dt: float) -> void:
	hint = ""
	opening = maxf(0,opening-dt)
	photo_time = maxf(0,photo_time-dt)
	if not started:
		started = true
		_begin()
		return
	if transition>0:
		transition = maxf(0,transition-dt)
		if transition<=0:
			if index>=pending.size():
				world.completed(report())
			else:
				_begin()
		return
	if not playing:
		return
	if timer>=0:
		timer -= dt
		if timer<=0:
			world.failed("时间到！刚才的路线已经记在脑海里了。")
			return
	time += dt
	if step in GATES:
		course.update(dt)
	elif step in BATTLES:
		arena.update(dt)
	elif step in ["rally","snipe","stars"]:
		targets.update(dt)
	else:
		_tick_simple(dt)
