extends RefCounted
## Tide Line — cuts follow the morning ferry inland, then the elevated
## railway back to the luminous channel. Coordinates are actual bay metres.
## A shot contains duration, lighting cues, dolly control points, look targets,
## vertical field of view endpoints and a small roll in degrees.
const RAIL = preload("res://src/world/Monorail.gd")
enum Rig { TRACK, BIRD, FERRY, TRAIN, SOLSTICE, AIRSHIP, MARKET, SAIL }
# Each cut has a time-of-day ramp and its own in-point on the traffic,
# weather and tide clock. Seeking the film does not integrate any motion.
# In the day shots let the hours pass between cuts. The longer the
# grazing path from the cloud deck, the smaller the lighting ramp needed
# to keep the pool of sun moving gently across the same block.
# Seconds / sun in and out / Bezier eye / subject / lens / roll / in / mount.
const SHOTS := [
	["潮声初醒",7.,5.29,5.81, Vector3(-79,-5.32,457),Vector3(-48,-4.9,443),Vector3(-35,4,434),
		Vector3(4,1.3,427),Vector3(0,7.9,425),49.,54.,-.56,43.,Rig.TRACK],
	["掠过水面",5.,5.87,6.17, Vector3(-1.67,-.61,1.88),Vector3(-1.98,-.74,.53),Vector3(-2.58,-.102,-1.66),
		Vector3(.26,.11,.4),Vector3(.23,.04,.76),50.,55.,.64,.1,Rig.BIRD],
	["清晨第一班",7.,6.31,7.1, Vector3(-10.9,4.5,18.8),Vector3(-14.6,3.,4),Vector3(-13.3,5.14,-6.6),
		Vector3(0,2.,1),Vector3(0,2.3,0),46.,53.,1.2,7.,Rig.FERRY],
	["晴空十字街",7.,8.942,9.007, Vector3(-.6,2.76,36),Vector3(.6,2.41,16),Vector3(.24,3.8,-2),
		Vector3(-5,4.33,11),Vector3(3.1,9.2,-39),55.,59.,-.8,14.,Rig.TRACK],
	["花店门前",5.,9.284,9.337, Vector3(-13.89,1.427,-31.25),Vector3(-14.578,1.195,-30.051),Vector3(-16.27,1.077,-29.709),
		Vector3(-14.691,.995,-26.95),Vector3(-15.315,.848,-27.032),41.5,41.4,.64,22.,Rig.TRACK],
	["花钟与塔尖",7.,9.659,9.744, Vector3(267,16,13),Vector3(265,20.9,8),Vector3(254,34,1.5),
		Vector3(231,23.59,-23.5),Vector3(232,29.3,-25.4),49.,57.,.63,21.,Rig.TRACK],
	["上行线",7.,10.970,11.083, Vector3(22,1.1,13),Vector3(21,4.8,7),Vector3(26,12,-7.9),
		Vector3(0,2.61,-1.64),Vector3(0,1.76,-2.43),37.,39.5,-1.74,28.24,Rig.TRAIN],
	["风的方向",6.,11.844,11.946, Vector3(-44,7,35),Vector3(-48.5,3,7),Vector3(-41,-10,-29),
		Vector3(0,-2,-3),Vector3(0,-1,-3),45.,48.,-1.27,46.,Rig.AIRSHIP],
	["光环之眼",8.,12.164,12.300, Vector3(108,92,-258),Vector3(276,125,-378),Vector3(156,258,-504),
		Vector3(54,160,-359),Vector3(53,125,-366),61.,59.,-1.79,35.,Rig.TRACK],
	["零号遗迹",5.,13.706,13.777, Vector3(257,24,-236),Vector3(251,31,-237),Vector3(241,46,-249),
		Vector3(229,23,-275),Vector3(229,32,-275),57.,49.,1.11,43.,Rig.TRACK],
	["风吹过海湾",7.,14.398,14.480, Vector3(180,12,354),Vector3(146,19,363),Vector3(86,39,348),
		Vector3(138,19,266),Vector3(135,20,265),48.,46.,-.9,43.,Rig.TRACK],
	["黑市银行的夏天",5.,16.383,16.402, Vector3(4,4,251),Vector3(-6,7.1,252),Vector3(-18,3.7,252),
		Vector3(-22,3.64,229),Vector3(-24,4.93,229),57.,57.,.91,50.,Rig.TRACK],
	["只是路过",4.,16.96,17.31, Vector3(-20.74,-4.92,245.42),Vector3(-21.65,-4.87,244.79),Vector3(-23.04,-4.966,244.08),
		Vector3(-23.79,-4.83,239.82),Vector3(-23.425,-4.916,239.73),37.,38.2,-.38,54.1,Rig.TRACK],
	["金色航道",7.,17.43,17.94, Vector3(-77,-4.39,119),Vector3(-78,-5.8,133),Vector3(-85.4,-1.26,148),
		Vector3(0,5.33,3.28),Vector3(0,5.743,-8.43),44.,41.6,.64,54.48,Rig.SAIL],
	["向着夏至",7.,17.98,18.25, Vector3(-13.4,3.94,22.7),Vector3(-16.2,8.77,21.7),Vector3(-21.3,10.43,10.72),
		Vector3(0,2.83,.46),Vector3(.27,2.61,.15),46.,49.,-.64,11.2,Rig.SOLSTICE],
	["远岸余晖",7.,18.31,19.14, Vector3(140,61,-69),Vector3(95,72,-88),Vector3(66,84,-108),
		Vector3(-120,42,-220),Vector3(-140,42,-267),43.,50.,-1.4,64.,Rig.TRACK],
	["蓝调入港",8.,19.27,20.34, Vector3(318,.8,-124),Vector3(277,-1,-123),Vector3(232,5.4,-139),
		Vector3(194,14,-148),Vector3(151,32,-202),54.,61.,1.18,71.,Rig.TRACK],
	["赤炉夜市",6.,20.43,21.17, Vector3(-383.415,-2.15,6.41),Vector3(-379.91,-1.88,3.38),Vector3(-382.53,1.57,.24),
		Vector3(-383.021,-2.241,10.24),Vector3(-412,3.97,1.52),39.,55.,.54,72.,Rig.MARKET],
	["汽笛与星河",7.,21.25,22.03, Vector3(14,4.9,-19),Vector3(10,3.35,-16),Vector3(8.8,2.36,-15.9),
		Vector3(0,1.6,.8),Vector3(.1,2.8,.5),41.,46.,-1.11,79.,Rig.FERRY],
	["万家灯火",10.,22.29,23.77, Vector3(-40,35,105),Vector3(-112,73,166),Vector3(-201,132,232),
		Vector3(0,26,-35),Vector3(38,106,-108),55.,53.,-.87,105.,Rig.TRACK],
]
# A thumbnail and its live lens share one address. These are seconds on
# the same director timeline used by exports and by the live free camera.
const CELL := Vector2i(288,162)
const COUNT := 5
const PAGES := 4
const STILLS := [
	["dawn",0,.44],["gull",1,.38],["ferry",2,.05],["boulevard",3,.73],["florist",4,.4],
	["trinity",5,.38],["skyloop",6,.40],["airship",7,.31],["sanctum",8,.127],["eridu",9,.58],
	["wheel",10,.22],["bank",11,.28],["shiroko",12,.55],["sail",13,.392],["solstice",14,.47],["ember",15,.37],
	["blue",16,.909],["lights",17,.935],["midnight",18,.41],["finale",19,.818]
]

static func corner(index: int) -> Vector2i:
	return Vector2i(index%COUNT,floori(float(index)/COUNT))*CELL

static func ease_shot(index: int,u: float) -> float:
	return lerpf(u,smoothstep(0,1,u),.77 if index==SHOTS.size()-1 else .29)

static func still_hour(index: int) -> float:
	var card: Array=STILLS[index]
	var cue: Array=SHOTS[card[1]]
	var u: float=card[2]
	var a := ease_shot(card[1],u)
	return lerpf(cue[2],cue[3],a)

static func still_time(index: int) -> float:
	var row: Array=STILLS[index]
	return start(row[1])+SHOTS[row[1]][1]*row[2]

const PRESETS := [
	["晴空街区",Vector3(-1.7,1.8,17),Vector3(3,5,-6),55.],
	["千年科技城",Vector3(114,44,-180),Vector3(13,42,-255),53.],
	["阿拜多斯海岸",Vector3(177,13,355),Vector3(136,18,266),46.],
	["格黑娜工业港",Vector3(-124,6,73),Vector3(-247,4,14),46.],
	["圣三一高街",Vector3(267,16,13),Vector3(229,23,-23),49.],
	["零号废墟",Vector3(254,28,-245),Vector3(229,27,-275),54.],
	["潮汐航道",Vector3(115,-5.8,-126),Vector3(222,11,-144),50.],
	["圣域之塔",Vector3(113,92,-266),Vector3(51,161,-374),59.],
	["落日沙洲",Vector3(-55,2,442),Vector3(0,7.61,424),45.],
	["赤炉夜市",Vector3(-375,-1.,-5.),Vector3(-399,2.9,-12.),57.],
	["风琴花园",Vector3(375,7.1,-8.),Vector3(423,12,1),54.],
	["星轨天文台",Vector3(-37,42,-394),Vector3(0,25,-422),49.],
	["海湾全景",Vector3(-188,392,470),Vector3(0,10,36),53.],
	["海湾云影",Vector3(-55,67,270),Vector3(-116,160,-330),56.5],
]

static func duration() -> float:
	var total := 0.
	for item in SHOTS: total+=item[1]
	return total

static func start(index: int) -> float:
	var t := 0.
	for i in range(index):
		t+=SHOTS[i][1]
	return t

static func sample(when: float, harbor) -> Dictionary:
	var t := fposmod(when,duration())
	var index := 0
	while index<SHOTS.size()-1 and t>=SHOTS[index][1]:
		t-=SHOTS[index][1]
		index+=1
	var cue: Array = SHOTS[index]
	var u: float = clampf(t/cue[1],0.,1.)
	# Keep some speed across a hard cut, slow only on the last crane-out.
	var a := ease_shot(index,u)
	var eye: Vector3 = cue[4].lerp(cue[5],a).lerp(cue[5].lerp(cue[6],a),a)
	var target: Vector3 = cue[7].lerp(cue[8],a)
	var seconds: float = cue[12]+t
	if cue[13]==Rig.BIRD:
		# The gull banks sharply at the quay. Keep its bearing independent
		# from the lens as the ferry comes out from behind the wing.
		var gull: Transform3D=harbor.parent_zone.breeze.bird_pose(0,seconds)
		eye+=gull.origin
		target+=gull.origin
	if cue[13] in [Rig.FERRY,Rig.SOLSTICE]:
		var craft: Transform3D=harbor.boat_pose(7 if cue[13]==Rig.SOLSTICE else 0,seconds)
		# Stabilised pursuit camera follows the ferry's heading, not its roll.
		var yaw := atan2(craft.basis.z.x,craft.basis.z.z)
		var pivot := Transform3D(Basis(Vector3.UP,yaw),craft.origin)
		eye = pivot*eye
		target = pivot*target
	if cue[13]==Rig.MARKET:
		# A close conversation and a roof 30 m away. Interpolating their
		# positions accelerated the pan through the faces on the first beat.
		var near_look := eye.direction_to(cue[7])
		var far_look := eye.direction_to(cue[8])
		target=eye+near_look.slerp(far_look,smoothstep(.18,.93,u))*12.
	if cue[13]==Rig.AIRSHIP:
		var airship:Transform3D=harbor.parent_zone.breeze.airship_pose(seconds)
		eye=airship*eye
		target=airship*target
	if cue[13]==Rig.TRAIN:
		var train := RAIL.pose(seconds,1)
		train.origin+=harbor.parent_zone.bay.centers.millennium
		eye=train*eye
		target=train*target
	elif cue[13]==Rig.SAIL:
		# Keep the lateen rig in the foreground as the harbour slides by.
		# Do not inherit the yaw: the sun must remain over the cargo pier.
		target+=harbor.boat_pose(3,seconds).origin
	var tilt := deg_to_rad(float(cue[11]))*sin(PI*a)
	return {"elapsed":seconds,"eye":eye,"target":target,"index":index,"title":cue[0],"fov":lerpf(cue[9],cue[10],a),
		"roll":tilt,"hour":lerpf(cue[2],cue[3],a),"fraction":u}
