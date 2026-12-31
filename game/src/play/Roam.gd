extends RefCounted

const Models = preload("res://src/world/Models.gd")
const StreetScene = preload("res://src/play/StreetScene.gd")
const CORNERS := [[-4,-23],[23,3],[-24,2],[4,25],[-3,38]]
const CLUB := [
	["board","任务白板",-6,-4.57],["studio","游戏工作台",0,-4.43],["arcade","PLAY! 像素高速",6,-4.43],
	["decor","家具陈列",-7.31,4.2],["decor","家具商店",7.31,4.2],["city","出门逛逛",0,6.53]]
const COLOR := {"board":"ffe55f","studio":"43e2d5","arcade":"ff90b1","decor":"b7a4ff","city":"6ccfff",
	"tape":"ffd842","story":"7be9ff","event":"ff86c1","stars":"ffcc41","club":"57f5d0",
	"garage":"f7b24e","rest":"8bec99","secret":"b198ff"}
var world
var pins := []
var hint := ""
var near := {}
var event_clock := 10.0
var available := []
var event := {}
var past := ""
var tapes := {}
var story := {}
var chapter := {}
var selection := 0

func setup(parent: Node3D) -> void:
	world = parent
	if world.zone.bay:
		_find_chapter()
		for tape in world.app.catalog.contract.tapes:
			var tile = world.zone.bay.tiles[tape.district]
			var local: Vector3 = tile.street(world.zone.TAPE_POINTS[tape.id-1])
			tapes[tape.id] = tile.position+tile.safe_point(local,.72)
	populate()

func populate() -> void:
	for pin in pins:
		for key in ["node","pad"]:
			if pin.has(key):
				pin[key].queue_free()
	pins.clear()
	available.clear()
	near = {}
	event = {}
	story = {}
	selection = 0
	var area: String = world.zone.id
	if area=="club":
		for item in CLUB:
			_pin(item[0],item[1],Vector3(item[2],.06,item[3]))
		return
	if not world.zone.bay:
		return
	if chapter and chapter.area==area:
		story = _pin("story",chapter.name,chapter.at,chapter.value)
		story.node = _figure(chapter.guest,chapter.at)
		story.node.rotation.y = PI*.5
		story.offer = chapter.offers[0]
	for door in world.zone.plaza:
		_pin(door.action,door.name,door.at)
	for tape in world.app.catalog.contract.tapes:
		if tape.district!=area or world.session.board.history.tapes.has(tape.id):
			continue
		var point: Vector3 = tapes[tape.id]
		var pin := _pin("tape","黄金卡带  %02d"%tape.id,point,str(tape.id))
		pin.node = world.effects.tape(point)
	_pin("stars","十二星挑战",world.zone.point("landmark"),"stars-"+area)
	if area=="eridu":
		_pin("secret","最后的卡带",world.zone.point("landmark2"),"secret")
	else:
		var rest := _pin("rest","急救与补给",world.zone.point("landmark2"))
		rest.node = _figure("Serina" if area in ["trinity","sunny"] else "Sena",rest.at)
	for item in world.session.board.entries:
		if item.district==area and world.app.catalog.group(item.key)==3 and item.choice.has("Available"):
			available.append(item.key)
	event_clock = 4.2

func _find_chapter() -> void:
	var game = world.app.catalog
	var board: Dictionary = world.session.board
	var id: String = game.recommended(board)
	if id in board.history.cleared or board.get("active") or not game.available(board,id):
		return
	var entry: Dictionary = game.find_entry(board,id)
	var offers: Array = entry.choice.Available.get("options",[])
	var area: String = game.districts[id]
	if not offers or area not in board.access.districts:
		return
	# Wait on the pavement, within interaction reach of the curb lane.
	var tile = world.zone.bay.tiles[area]
	var local := Vector3(-6.9,.06,10.55) if area=="sunny" else Vector3(-8.5,.06,12.2)
	var at: Vector3 = tile.position+tile.safe_point(local,.54)
	chapter = {"at":at,"action":"story","name":game.code(id)+"   "+game.title(id),"value":id,
		"area":area,"guest":game.story[id].guest,"color":Color(COLOR.story),"offers":offers}

func select_offer() -> void:
	if not near or near.action!="story" or chapter.offers.size()<2:
		return
	selection = (selection+1)%chapter.offers.size()
	story.offer = chapter.offers[selection]
	world.sfx("tick")

func _offer_title() -> String:
	var game = world.app.catalog
	var plan: Dictionary = story.offer.plan
	var title: String = story.name
	if plan.has("Dual"):
		title = story.value.to_upper()+"   "+game.HEISTS[story.value][int(plan.Dual.approach=="loud")]
	elif plan.has("Premiere"):
		title = "M25   "+game.title(plan.Premiere.ending)
	return title+("    ·    {divert}  切换路线" if chapter.offers.size()>1 else "")

func map_pins() -> Array:
	if not world.zone.bay:
		return pins
	var all := pins.duplicate()
	if chapter and not story:
		all.append(chapter)
	for tape in world.app.catalog.contract.tapes:
		if tape.district==world.zone.id or tape.id in world.session.board.history.tapes or tape.district not in world.zone.bay.access:
			continue
		all.append({"at":tapes[tape.id],"name":"黄金卡带  %02d"%tape.id,"action":"tape","color":Color(COLOR.tape)})
	return all

func _street(pair: Array) -> Vector3:
	return world.zone.safe_point(world.zone.street(pair),.72)

func _figure(asset: String, at: Vector3) -> Node3D:
	var cast := Models.character(asset)
	world.add_child(cast)
	cast.position = at
	Models.idle(cast)
	Models.blob(cast,.4)
	return cast

func _pin(action: String, title: String, at: Vector3, value := "") -> Dictionary:
	var tint := Color(COLOR.get(action,"ffffff"))
	var entry := {"name":title,"at":at,"color":tint,"action":action,"value":value}
	pins.append(entry)
	if action not in ["tape","garage","club"]:
		entry.pad = world.effects.landing(world,at,tint,1.18)
	return entry

# A street event belongs to its original district even when the player
# takes the lower promenade. Only stage it on a flat patch on the player's
# side of the road, with room for both students and the display.
func _waterside() -> Vector3:
	var bay = world.zone.bay
	var player: Vector3=world.crew.body.position
	if not bay or bay.tile_at(player): return Vector3.INF
	var here: Dictionary=bay.waterfront.street_at(player)
	if not here or here.has("ramp"): return Vector3.INF
	var bank=bay.waterfront.banks[here.area]
	var start := Vector2(player.x+bay.anchor.x,player.z+bay.anchor.z)
	for i in 24:
		var v := Vector2.from_angle(-world.yaw-PI*.5+i*2.4)
		var p := start+v*(11.+i%6)
		if bank.clearance(p)<2.76 or not bank.straight(start,p,.42): continue
		var candidate: Vector3=bank.location(p)-bay.anchor
		if candidate.distance_to(bay.waterfront.stops[here.area])<5.: continue
		if world.rides.parked.any(func(car): return car.position.distance_to(candidate)<4.): continue
		if world.crowd.walkers.any(func(w): return w.node.position.distance_to(candidate)<3.): continue
		var uneven: bool=[Vector2.UP,Vector2.DOWN,Vector2.RIGHT,Vector2.LEFT].any(
			func(d): return absf(bank.level(p+d*1.4)-bank.level(p))>.095)
		if not uneven: return candidate
	return Vector3.INF

func _roll() -> void:
	if not event.is_empty():
		for node in [event.node,event.pad]:
			node.queue_free()
		pins.erase(event)
		event = {}
	if available.is_empty():
		return
	var id: String = available.pick_random()
	if id==past and available.size()>1:
		id = available[(available.find(id)+1)%available.size()]
	past = id
	var point := _street(CORNERS.pick_random())
	# Keep a fresh encounter within a short run, clear of exits and pickups.
	var best := INF
	for corner in CORNERS:
		var candidate := _street(corner)
		var distance := candidate.distance_to(world.crew.body.position)
		if distance<6 or pins.any(func(p):return p.at.distance_to(candidate)<4.1):
			continue
		if world.street_props.items.any(func(p):return p.at.distance_to(candidate)<2.25):
			continue
		var score := absf(distance-14)+randf_range(0,17)
		if score<best:
			best = score
			point = candidate
	var waterfront := _waterside()
	if waterfront.is_finite(): point=waterfront
	_place_event(id,point)
	if world.toast_time<=0:
		world.notice("街头事件  ·  "+event.name+"    在地图上找粉色标记",2.38)
	event_clock = 61.0

func _place_event(id: String, point: Vector3) -> void:
	event = _pin("event",world.app.catalog.story[id].title,point,id)
	event.node = StreetScene.new()
	world.add_child(event.node)
	event.node.build(world,id,point)
	var entry: Dictionary = world.app.catalog.find_entry(world.session.board,id)
	event.offer = entry.choice.Available.get("options",[{}]).front()

func update(dt: float) -> void:
	if available:
		event_clock -= dt
		if event_clock<=0 and (not event or event.at.distance_to(world.crew.body.position)>14):
			_roll()
	if event:
		event.node.visit(dt,world.crew.body.position)
	near = {}
	hint = ""
	var pos: Vector3 = world.crew.body.position
	var best := 100.0
	for pin in pins:
		var d := pos.distance_to(pin.at)
		var reach := 2.31 if world.zone.id=="club" else 2.64
		if world.rides.mounted():
			var vehicle = world.rides.current
			reach = 3.13
			if pin.action=="story":
				# Measure from the door, so a car parked parallel to the curb
				# need not drive a wheel onto the pavement to reach the host.
				reach = 2.82+vehicle.HULLS[vehicle.kind].x*.5
		if d<best and d<reach:
			near = pin
			best = d
		if pin.has("node") and pin.action not in ["tape","event"] and d<10 and d>.1:
			var diff: Vector3 = pos-pin.at
			pin.node.rotation.y = lerp_angle(pin.node.rotation.y,atan2(diff.x,diff.z),minf(1,dt*4))
	if world.zone.bay:
		for gate in world.zone.bay.gates:
			if gate.here==world.zone.id and gate.node.visible and pos.distance_to(gate.node.position)<12:
				hint = world.zone.NAMES[gate.there]+"尚未开放  ·  完成主线后自动通行"
				return
	if near:
		hint = "{use}   "+("三秒喷漆" if near.action=="garage" and world.rides.mounted() else near.name)
		if near.action=="story":
			var moving: bool = world.rides.mounted() and absf(world.rides.current.speed)>2.0
			hint = ("停车接单   " if moving else "{use}  接单   ")+_offer_title()
			if moving:
				return
		if near.action=="event" and near.offer:
			var history: Array = world.session.board.history.cleared
			var prefix := "重玩" if near.value in history else "首通"
			hint = "{use}  "+prefix+"  ·  "+near.name+"    ¥ "+str(near.offer.reward.cash)
		if world.interact:
			_activate(near)
	elif not world.rides.mounted() and world.rides.nearest():
		var ride = world.rides.nearest()
		hint = "{ride}   "+("征用" if ride.automatic else "驾驶")+ride.INFO[ride.kind][0]
		if world.interact:
			world.rides.toggle()
	elif world.interact:
		if world.zone.id=="club":
			world.app.open_panel("board")
		else:
			world.notice("靠近发光的标记后按 {use}。按 {map_alt} 查看地图。")

func _activate(pin: Dictionary) -> void:
	match pin.action:
		"city":
			world.app.travel(world.app.last_district)
		"club":
			if world.patrol.stars==5:
				world.notice("五星时请前往零号废墟。")
			else:
				world.app.travel("club")
		"garage":
			if world.rides.mounted():
				if world.rides.repair<=0:
					world.rides.repair = 3.0
					world.sfx("ride")
			else:
				world.app.open_panel("garage")
		"tape":
			world.app.collect(pin)
		"event","story":
			if pin.offer:
				world.app.join_street(pin.offer.plan)
			else:
				world.app.open_panel("board",pin.value)
		"stars","secret":
			world.app.open_panel("board",pin.value)
		"arcade":
			world.app.open_panel("board","arcade")
		"rest":
			for actor in world.crew.members:
				if actor.present:
					actor.recover()
			world.fight.amount = 6
			world.sfx("reward")
			world.notice("光环和投掷物已补满。")
		_:
			world.app.open_panel(pin.action)

func picked(pin: Dictionary) -> void:
	if pin in pins:
		pins.erase(pin)
		pin.node.queue_free()
		world.effects.burst(pin.at+Vector3.UP,Color("ffe07b"),23)
		world.sfx("reward")
		world.notice("卡带入库 · "+world.app.catalog.tapes[int(pin.value)-1].title+"    %d / 10"%world.session.board.history.tapes.size(),3.2)
