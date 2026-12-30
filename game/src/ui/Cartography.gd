extends RefCounted

const Bay = preload("res://src/world/Bay.gd")
const CHART = preload("res://assets/world/chart.png")
const NAVY := Color("162749")
const LAND := Color("34567b")
const ROAD := Color("a6c4df")
const WHITE := Color.WHITE
const GOLD := Color("ffce40")
const TEAL := Color("42f1cf")
const PINK := Color("ff547b")

static func point(at: Vector3, bounds: Array, r: Rect2) -> Vector2:
	var s := inverse_lerp(bounds[0],bounds[1],at.x)
	var t := inverse_lerp(bounds[2],bounds[3],at.z)
	return r.position+Vector2(clampf(s,0,1),clampf(t,0,1))*r.size

static func inverse(at: Vector2, bounds: Array, r: Rect2) -> Vector3:
	var t := (at-r.position)/r.size
	return Vector3(lerpf(bounds[0],bounds[1],t.x),.08,lerpf(bounds[2],bounds[3],t.y))

# Match the map projection even when the bridge compresses the north axis.
static func heading_angle(facing: float, bounds: Array, r: Rect2) -> float:
	var extent := Vector2(bounds[1]-bounds[0],bounds[3]-bounds[2])
	return (Vector2(-sin(facing),-cos(facing))*r.size/extent).angle()

static func in_view(p: Vector3, bounds: Array) -> bool:
	return p.x>=bounds[0] and p.x<=bounds[1] and p.z>=bounds[2] and p.z<=bounds[3]

static func _segment(ui, a: Vector3, b: Vector3, r: Rect2, bounds: Array, color: Color, width: float) -> void:
	# Clip the segment, not both endpoints independently. On a zoomed chart
	# clamping the endpoints draws misleading roads along the edge of the map.
	if maxf(a.x,b.x)<bounds[0] or minf(a.x,b.x)>bounds[1] or maxf(a.z,b.z)<bounds[2] or minf(a.z,b.z)>bounds[3]:
		return
	var lo := .0
	var hi := 1.
	for i in [0,2]:
		var delta := b[i]-a[i]
		if absf(delta)<.0001:
			if a[i]<bounds[i] or a[i]>bounds[i+1]: return
			continue
		var u: float = (bounds[i]-a[i])/delta
		var v: float = (bounds[i+1]-a[i])/delta
		lo = maxf(lo,minf(u,v))
		hi = minf(hi,maxf(u,v))
		if hi<=lo: return
	ui.draw_line(point(a.lerp(b,lo),bounds,r),point(a.lerp(b,hi),bounds,r),color,width,true)

static func _chart(ui, r: Rect2, bounds: Array, anchor: Vector3) -> void:
	var region := Rect2(Vector2(bounds[0]+anchor.x,bounds[2]+anchor.z)+Vector2(600,600),
		Vector2(bounds[1]-bounds[0],bounds[3]-bounds[2]))
	var metres := CHART.get_width()/1200.
	ui.draw_texture_rect_region(CHART,r,Rect2(region.position*metres,region.size*metres),Color.WHITE)

# Dim the outer bank and the matching centre together. Clip an enlarged
# chart to its own frame so a locked island cannot cover the travel menu.
static func closures(bounds: Array, anchor: Vector3, access: Array, r: Rect2) -> Array:
	var plates := []
	var clip := PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])
	var scale := r.size.x/float(bounds[1]-bounds[0])
	var offset := r.position-Vector2(bounds[0]+anchor.x,bounds[2]+anchor.z)*scale
	for bank in Bay.atlas.banks:
		if bank[0] in access or not Bay.atlas.centers.has(bank[0]): continue
		var coast := PackedVector2Array()
		for vertex in bank[2]:
			coast.append(offset+Vector2(vertex[0],vertex[1])*scale)
		for patch in Geometry2D.intersect_polygons(coast,clip):
			if Geometry2D.triangulate_polygon(patch).size()>=3: plates.append(patch)
	return plates

static func _shade(ui) -> void:
	for patch in ui.closures:
		ui.draw_colored_polygon(patch,Color("0e1e3f91"))

static func _caption(ui, caption: String, c: Vector2, ink: Color, active := false) -> void:
	ui.panel(Rect2(c.x-47,c.y-18,94,22),TEAL if active else NAVY,6)
	ui.label(caption,c.x-47,c.y-2,14,NAVY if active else ink,94,HORIZONTAL_ALIGNMENT_CENTER,ui.heavy)

static func club(ui, w, area: Rect2, selected: String) -> void:
	var r := area.grow(-27)
	var bounds := Bay.Waterfront.chart()
	ui.panel(area,NAVY,16,3,Color("d4ecff"))
	_chart(ui,r,bounds,Vector3.ZERO)
	_shade(ui)
	for key in Bay.atlas.centers:
		var at := Bay._xyz(Bay.atlas.centers[key])
		var c := point(at,bounds,r)
		var open: bool = key in w.session.board.access.districts
		var ink := WHITE if open else Color("a0b1c8")
		if key==selected:
			ui.draw_arc(c,36,0,TAU,48,TEAL,2.5,true)
		ui.draw_circle(c,9,NAVY,true,-1,true)
		ui.draw_circle(c,6,TEAL if open else PINK,true,-1,true)
		if not open:
			ui.draw_line(c-Vector2(3,0),c+Vector2(3,0),WHITE,2.)
		_caption(ui,w.zone.NAMES[key],c-Vector2(0,16),ink,key==selected)
	ui.label("N",area.end.x-24,area.position.y+23,15,WHITE,-1,HORIZONTAL_ALIGNMENT_LEFT,ui.latin,4,NAVY)

static func _pier(ui, p: Vector2, radius: float, tint: Color) -> void:
	var pts := PackedVector2Array([p+Vector2(0,-radius),p+Vector2(radius,0),p+Vector2(0,radius),p+Vector2(-radius,0)])
	ui.draw_colored_polygon(pts,tint)
	pts.append(pts[0])
	ui.draw_polyline(pts,NAVY,2.6,true)
	ui.draw_circle(p,radius*.25,NAVY,true,-1,true)

static func _bay(ui, w, r: Rect2, bounds: Array, full: bool, selected: String) -> void:
	var bay = w.zone.bay
	var scale: float = r.size.x/(bounds[1]-bounds[0])
	var overview: bool = full and scale<.8
	_chart(ui,r,bounds,bay.anchor)
	if full: _shade(ui)
	for key in bay.centers:
		var center: Vector3 = bay.centers[key]
		var size: float = bay.radius(key)
		var corner := Vector3(size,0,size)
		var a := point(center-corner,bounds,r)
		var b := point(center+corner,bounds,r)
		if a.x>=b.x or a.y>=b.y:
			continue
		var open: bool = key in bay.access
		var block := Rect2(a,b-a)
		if not open:
			ui.panel(block,Color("172d4bc9"),4)
		elif key==w.zone.id:
			ui.panel(block,Color("2afac219"),4)
		for x in bay.tiles[key].layout.lanes:
			for d in [Vector3.RIGHT,Vector3.BACK]:
				var cross := Vector3.UP.cross(d)
				var half := size if x==0 else size-10
				var lane: Vector3 = center+cross*x
				_segment(ui,lane-d*half,lane+d*half,r,bounds,ROAD if open else Color("435878"),clampf(5.*scale,2.65,12.))
	for door in bay.waterfront.ramps:
		if door.area in bay.access:
			_segment(ui,door.entry,door.toe,r,bounds,Color("9ef1ea"),clampf(3.*scale,1.5,8.))
	for road in bay.roads:
		var pts: PackedVector3Array = road.points
		var border := Color("0c213b") if road.open else NAVY
		var color := Color("8fdedd") if road.open else Color("516687")
		if overview:
			var path := PackedVector2Array()
			for p in pts:
				path.append(point(p,bounds,r))
			ui.draw_polyline(path,border,7,true)
			ui.draw_polyline(path,color,4,true)
		else:
			for i in pts.size()-1:
				_segment(ui,pts[i],pts[i+1],r,bounds,color,clampf(6.*scale,4.,14.))
	for i in bay.sites.size():
		var code: String = bay.sites.keys()[i]
		var site: Dictionary = bay.sites[code]
		var open: bool = site.a in bay.access
		var line := Color("8fdedd") if open else Color("435577")
		var half: float = site.widths[-1]
		var side := Vector3.UP.cross(site.axis)
		var end: Vector3 = site.points[-1]
		var a := point(end+side*half,bounds,r)
		var b := point(end-side*half-site.axis*half*2,bounds,r)
		var court := Rect2(a,b-a).abs()
		if court.has_area():
			ui.panel(court,Color("367678") if w.site==code else LAND,4)
		_segment(ui,site.points[0],site.at,r,bounds,line,5.0 if full else 6.0)
		if not in_view(site.at,bounds):
			continue
		var at := point(site.at,bounds,r)
		var visited: bool = w.visited.has(code)
		var radius := 10.5 if full else 5.4
		ui.draw_circle(at,radius+2.2,NAVY,true,-1,true)
		ui.draw_circle(at,radius,TEAL if visited else line,true,-1,true)
		if full:
			ui.label(str(i+1),at.x-10,at.y+5,14,NAVY,20,HORIZONTAL_ALIGNMENT_CENTER,ui.latin)
	for key in bay.waterfront.stops:
		var q: Vector3 = bay.waterfront.stops[key]
		if key in bay.access and in_view(q,bounds):
			_pier(ui,point(q,bounds,r),9.3 if full else 6.,Color("90f5ff"))
	for gate in bay.gates:
		if gate.node.visible and gate.here in bay.access and in_view(gate.node.position,bounds):
			var at := point(gate.node.position,bounds,r)
			ui.draw_circle(at,6.5,NAVY,true,-1,true)
			ui.draw_circle(at,5.1,PINK,true,-1,true)
			ui.draw_line(at-Vector2(3,0),at+Vector2(3,0),WHITE,2)
	if full:
		for key in bay.centers:
			var center: Vector3 = bay.centers[key]
			var top: Vector3 = center-Vector3.BACK*bay.radius(key)
			if not in_view(top,bounds): continue
			var c := point(top,bounds,r)
			if key in ["millennium","eridu"]:
				c.x += -55 if key=="millennium" else 58
				if key=="eridu" and overview: c.y-=38
			else:
				c.x += -46 if key in ["sunny","abydos","gehenna"] else 46
			c.y -= 9
			c = c.clamp(r.position+Vector2(47,18),r.end-Vector2(47,6))
			if point(w.crew.body.position,bounds,r).distance_to(c)<48:
				c.y=maxf(c.y-32,r.position.y+18)
			var ink := TEAL if key==w.zone.id else (WHITE if key in bay.access else Color("9aaec8"))
			_caption(ui,w.zone.NAMES[key],c,ink,key==selected)

static func _chapter(ui, w, bounds: Array, r: Rect2, hero: Vector2) -> void:
	var chapter: Dictionary = w.roam.chapter
	if not chapter or not in_view(chapter.at,bounds): return
	var pin := point(chapter.at,bounds,r)
	var side := -1. if pin.x>r.end.x-110 else 1.
	var offsets := [Vector2(65*side,53),Vector2(-65*side,53),Vector2(65*side,-42),
		Vector2(-65*side,-42),Vector2(0,-73),Vector2(0,79)]
	var badge := Rect2()
	var markers := [hero]
	for other in w.roam.map_pins():
		if other.action in ["event","tape"] and in_view(other.at,bounds):
			markers.append(point(other.at,bounds,r))
	var bay = w.zone.bay
	for spot in bay.waterfront.stops.values():
		if in_view(spot,bounds): markers.append(point(spot,bounds,r))
	for site in bay.sites.values():
		if in_view(site.at,bounds): markers.append(point(site.at,bounds,r))
	var size := Vector2(70,28)
	for delta in offsets:
		var origin := (pin+Vector2(delta)-size*.5).clamp(r.position+Vector2.ONE*3.,r.end-size-Vector2.ONE*3.)
		badge=Rect2(origin,size)
		if not markers.any(func(at): return badge.grow(16).has_point(at)): break
	var color: Color=chapter.color
	var centre := badge.get_center()
	ui.draw_line(pin,centre,NAVY,4.,true)
	ui.draw_line(pin,centre,color,1.8,true)
	var hover: bool = ui.hit("chapter",badge)
	ui.panel(badge,color if hover else NAVY,7,2,color)
	ui.star(badge.position+Vector2(15,14),8,NAVY if hover else color,5,.55)
	ui.label(chapter.value.to_upper(),badge.position.x+27,badge.position.y+19,15,NAVY if hover else WHITE,42,HORIZONTAL_ALIGNMENT_LEFT,ui.latin)

static func paint(ui, w, area: Rect2, full := false, view := [], selected := "") -> void:
	var r := area.grow(-11 if not full else -27)
	var zone = w.zone
	var bounds: Array = zone.layout.bounds.duplicate()
	if zone.bay:
		var p: Vector3 = w.crew.body.position
		var radius := 78.0 if w.rides.mounted() else 55.0
		bounds = (view if view else zone.bay.bounds) if full else [p.x-radius,p.x+radius,p.z-radius,p.z+radius]
	if zone.id=="bridge" and not full:
		var z: float = w.crew.body.position.z
		bounds = [-31.,31.,z-68,z+20]
	ui.panel(area,NAVY,16,3,Color("d4ecff"))
	ui.panel(r.grow(5),Color("153558") if zone.bay else LAND,10)
	for i in range(1,8):
		var x := r.position.x+r.size.x*i/8
		var y := r.position.y+r.size.y*i/8
		ui.draw_line(Vector2(x,r.position.y),Vector2(x,r.end.y),Color("47688b"),1)
		ui.draw_line(Vector2(r.position.x,y),Vector2(r.end.x,y),Color("47688b"),1)
	if zone.bay:
		_bay(ui,w,r,bounds,full,selected)
	elif zone.id in zone.ZONES:
		_chart(ui,r,bounds,zone.origin)
	if zone.id=="bridge":
		var width := r.size.x*(.10 if full else .31)
		ui.draw_line(Vector2(r.get_center().x,r.position.y),Vector2(r.get_center().x,r.end.y),ROAD,width)
		ui.draw_dashed_line(Vector2(r.get_center().x,r.position.y),Vector2(r.get_center().x,r.end.y),WHITE,2,9)
	for lane in ([] if zone.bay else zone.layout.lanes):
		var depth := 12.0 if full else 5.2
		var p := point(Vector3(lane,0,lane),bounds,r)
		ui.draw_line(Vector2(r.position.x,p.y),Vector2(r.end.x,p.y),ROAD,depth)
		ui.draw_line(Vector2(p.x,r.position.y),Vector2(p.x,r.end.y),ROAD,depth)
	if not zone.bay and zone.id not in zone.ZONES and (full or zone.layout.lanes.is_empty()):
		for obstacle in zone.obstacles:
			var a := point(Vector3(obstacle.position.x,0,obstacle.position.y),bounds,r)
			var b := point(Vector3(obstacle.end.x,0,obstacle.end.y),bounds,r)
			if a.distance_to(b)>2:
				ui.draw_rect(Rect2(a,b-a),Color("1e3c60"))
	if w.mission.active and w.mission.course.route and not zone.bay:
		var start := point(w.crew.body.position,bounds,r)
		for p in w.mission.course.route.slice(w.mission.course.current):
			var dest := point(p,bounds,r)
			ui.draw_line(start,dest,GOLD,4.2 if full else 2.4,true)
			start = dest
	if w.gps.visible and w.gps.target.distance_squared_to(w.destination())<1.0:
		var route: PackedVector3Array = w.gps.route
		for i in route.size()-1:
			_segment(ui,route[i],route[i+1],r,bounds,TEAL if w.landmark.is_finite() else Color("ffbd44"),3.4 if full else 2.5)
	var destination: Vector3 = w.destination()
	var highlight: bool = w.mission.step!="stars" or w.dev.code>=1
	if destination.is_finite() and highlight:
		var goal := point(destination,bounds,r)
		var radius := (14.0 if full else 8.4)+sin(w.elapsed*4.2)*1.6
		ui.draw_arc(goal,radius,0,TAU,32,WHITE,2.4,true)
		if w.landmark.is_finite():
			ui.star(goal,9,TEAL,4)
	for ride in w.rides.parked:
		if zone.bay and (full or not in_view(ride.position,bounds)):
			continue
		if ride!=w.rides.current and (full or not w.mission.active):
			var loc := point(ride.position,bounds,r)
			var size := Vector2(9,13) if full else Vector2(4,6)
			ui.draw_rect(Rect2(loc-size*.5,size),GOLD if ride.automatic else Color("d1efea"))
	var overview: bool = zone.bay!=null and full
	if overview and not w.mission.active:
		_chapter(ui,w,bounds,r,point(w.crew.body.position,bounds,r))
	for pin in (w.roam.map_pins() if overview and not w.mission.active else w.points()):
		if overview and pin.action=="chat":
			continue
		if zone.bay and (not in_view(pin.at,bounds) or overview and not w.mission.active and pin.action not in ["event","story","tape"]):
			continue
		if zone.id=="bridge" and not full and (pin.at.z<bounds[2] or pin.at.z>bounds[3]):
			continue
		var pos := point(pin.at,bounds,r)
		var radius := 9.0 if full else 4.7
		ui.draw_circle(pos,radius+1.6,NAVY,true,-1,true)
		if overview and w.mission.active:
			var focused: bool = pin.at.distance_squared_to(w.mission.goal())<.1
			ui.star(pos,radius+1.5,GOLD if focused else pin.color,5,.54)
		elif pin.action=="tape":
			var side := 14.0 if overview else (21.0 if full else 10.0)
			var card := Rect2(pos-Vector2.ONE*side*.5,Vector2.ONE*side)
			ui.panel(card.grow(1.7),NAVY,3)
			ui.panel(card,pin.color,2)
			ui.draw_rect(Rect2(pos-Vector2(.33,.31)*side,Vector2(.66,.36)*side),NAVY)
			if full and not overview:
				for contact in 4:
					ui.draw_rect(Rect2(pos+Vector2(-7+contact*4,5),Vector2(2,5)),NAVY)
		elif pin.action in ["stars","star","event","story"]:
			ui.star(pos,radius+1,pin.color,4 if pin.action=="event" else 5,.55)
		else:
			ui.draw_circle(pos,radius,pin.color,true,-1,true)
	for foe in w.patrol.foes:
		if not foe.alive() or zone.bay and not in_view(foe.position,bounds):
			continue
		var p := point(foe.position,bounds,r)
		ui.draw_circle(p,7 if full else 4,PINK)
		if foe.tracked:
			ui.draw_arc(p,9 if full else 5,0,TAU,18,WHITE,1.3,true)
	var here := point(w.crew.body.position,bounds,r)
	var facing: float = w.rides.current.heading if w.rides.mounted() else w.yaw
	if not zone.bay or in_view(w.crew.body.position,bounds):
		ui.arrow(here,12 if overview else (16 if full else 11),TEAL,heading_angle(facing,bounds,r),NAVY)
	elif full:
		var player: Vector3=w.crew.body.position
		var center := inverse(r.get_center(),bounds,r)
		ui.arrow(here,8,TEAL,Vector2(player.x-center.x,player.z-center.z).angle(),NAVY)
	ui.label("N",area.end.x-24,area.position.y+23,15,WHITE,-1,HORIZONTAL_ALIGNMENT_LEFT,ui.latin,4,NAVY)
