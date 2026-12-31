extends RefCounted
## Recreate the current objective from the registered plan. Do not replay
## earlier steps, spend inventory again, or submit a result during loading.
const Fields = preload("res://src/play/ResumeFields.gd")
const COMMON := ["index","transcript","lanes","completed_targets","approach","records","stage_start"]
const PROGRESS := ["time","timer","opening","count","total","start_choice","instruction","detail","action"]
const COURSE := ["current","stage_time","timer","race_time","exposure","saved_gift","drifted",
	"convoy_health","repairing","jump","lift","rival_index","rival_done"]
const ARENA := ["cooldown","next_wave","defense","pulses","evaded","beacon","finale","last_delay","last_link"]
const MINI := ["state","done","grade","hits","mistakes","last","timer","flash","you","notes","delay","memory",
	"lock","missed","cursor","cells","moves","angle","lane","river","cd","lives","speed","duration","pattern","cart","lens"]

static func capture(m) -> Dictionary:
	var data := Fields.capture(m,COMMON)
	data.key=m.key
	data.playing=m.playing
	data.cases=m.cargo.map(func(c):return c.at)
	if not m.playing: return data
	data.progress=Fields.capture(m,PROGRESS)
	data.pins=m.pins.map(func(p):return p.name)
	if m.step in ["stars","rally","snipe"]:
		data.member=m.targets.required_member
	elif m.step in m.GATES:
		var c=m.course
		data.course=Fields.capture(c,COURSE)
		if c.rival: data.rival=c.rival.transform
		if c.traffic: data.convoy=c.traffic.transform
		if is_instance_valid(c.ordered): data.ordered=c.ordered.position
		if c.sensors:
			data.guards=c.sensors.map(func(p):return [p.actor.transform,p.distracted])
			if c.lure_time>0: data.lure=[c.lure.position,c.lure_time]
	elif m.step in m.BATTLES:
		data.arena=Fields.capture(m.arena,ARENA)
		data.waves=m.arena.waves.size()
		data.lane=m.arena.lane
	elif m.key=="m05" and m.step=="collect":
		data.cases=m.pins.map(func(p):return p.at)
	return data

static func restore(m, data: Dictionary) -> bool:
	if data.get("key")!=m.key or not data.get("index") is int: return false
	# A diversion replaces the unplayed quiet tail with the loud route.
	# The transcript contains an alarm, the list of objectives does not.
	var expected: Array=m.pending.duplicate()
	if data.approach=="diverted":
		var cut: int=data.transcript.find("alarm")
		if m.approach!="quiet" or cut<0 or cut>=m.definition.quiet.size(): return false
		m.pending=m.pending.slice(0,cut)+m.definition.loud+m.definition.shared
		expected=m.pending.duplicate()
		expected.insert(cut,"alarm")
	if data.index<0 or data.index>m.pending.size() or (data.playing and data.index==m.pending.size()):
		return false
	if data.transcript!=expected.slice(0,data.index+int(data.approach=="diverted")): return false
	Fields.restore(m,COMMON,data)
	m.started=true
	# A checkpoint taken in the short completion animation enters the
	# following step only after the player, car and patrol have been restored.
	if m.key=="m05":
		for at in data.cases:
			m.cargo.append({"at":at,"piece":m.world.effects.budget_case(at,at)})
	if m.bank:
		_restore_bank(m)
	if not data.playing:
		m.transition=.05
		return true
	m.world.crew.reset_position(m.stage_start)
	m._begin()
	if m.step in m.GATES:
		_restore_course(m,data)
	elif m.step in m.BATTLES:
		_restore_arena(m,data)
	elif m.key!="m05" or m.step!="collect":
		if data.has("member"):
			m.targets.required_member=data.member
		for pin in m.pins.duplicate():
			if pin.name in data.pins: continue
			if pin.has("piece"): pin.piece.hide()
			if pin.has("pad"): m.targets.pads.erase(pin)
			if m.key=="b02" and m.step=="tag": m.Fieldwork.paint(m.world,pin)
			m.remove_pin(pin)
	Fields.restore(m,PROGRESS,data.progress)
	return true

static func _restore_bank(m) -> void:
	var bank=m.bank
	if "mask" in m.transcript:
		bank.paper_bag.show()
		bank.masks.show()
	if "vault" in m.transcript:
		bank.team.position=bank.DOOR+Vector3(5.2,0,1.71)
		bank.team.rotation.y=-.82
		bank.hinge.rotation.y=-PI
		if "collect" not in m.transcript:
			bank._scatter()

static func _restore_course(m, data: Dictionary) -> void:
	var c=m.course
	Fields.restore(c,COURSE,data.course)
	if c.current>0 and c.current<c.route.size():
		var old: Dictionary=m.pins.front()
		m.remove_pin(old)
		c._mark(old.name,old.r)
	if c.rival: c.rival.transform=data.rival
	if c.traffic:
		c.traffic.transform=data.convoy
		c.package=c.package.slice(data.progress.count)
		m.pins.front().at=c.traffic.position
		m.pins.front().node.position=c.traffic.position
	if c.ordered and data.has("ordered"):
		c.ordered.position=data.ordered
		m.pins.front().at=c.ordered.position
		m.pins.front().node.position=c.ordered.position
	if data.has("lure"):
		c.bait(data.lure[0])
		c.lure_time=data.lure[1]
	for i in c.sensors.size():
		c.sensors[i].actor.transform=data.guards[i][0]
		c.sensors[i].distracted=data.guards[i][1]
		c.sensors[i].ring.position=c.sensors[i].actor.position+Vector3.UP*.09

static func _restore_arena(m, data: Dictionary) -> void:
	var a=m.arena
	if m.step=="split" and data.lane in a.LEADS:
		a._launch_lane(data.lane)
	Fields.restore(a,ARENA,data.arena)
	a.waves=a.waves.slice(a.waves.size()-data.waves)
	# A cut in the middle of the last team animation must not soft-lock
	# the fifth input. Recreate the volley after restoring its boss.
	if m.step=="finale" and a.finale.size()==5:
		a.volley=a.TeamVolley.new()
		m.world.add_child(a.volley)
		a.volley.gather(m.world,a.boss.center())
