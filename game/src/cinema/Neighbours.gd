extends Node3D
## Small encounters only visible to a camera visiting the city. Timed from the
## same absolute clock as the ferries. Never join the crew or claim a mission.
const Footlight := preload("res://src/cinema/Footlight.gd")
const Models := preload("res://src/world/Models.gd")

# Name / foot position / facing / height / lead into the next gesture.
const CAST := [
	# Two sides of the bouquet stand, and the machines across the street.
	["Momoi",Vector3(-14.45,.038,-27.05),-2.40,1.48,3.18],
	["Midori",Vector3(-15.78,.038,-27.02),2.34,1.48,1.58],
	["Yuzu",Vector3(-9.46,.042,-12.76),-1.96,1.48,4.83],
	["Arisu",Vector3(9.11,.042,-18.11),-.69,1.51,4.78],
	["Kei",Vector3(9.14,.042,-16.82),-2.47,1.51,1.74],
	# The parked bicycle outside the bank tells the rest of the story.
	["Shiroko",Vector3(-23.73,-5.955,239.78),.91,1.53,10.59],
	["Hifumi",Vector3(-22.36,-5.955,239.82),-.87,1.53,9.2],
	# Waiting on the outer platform, behind the tactile strip.
	["Yuuka",Vector3(42.31,26.47,-213.55),2.59,1.56,6.48],
	["Koyuki",Vector3(43.58,26.47,-213.57),-2.39,1.46,2.02],
	["Hare",Vector3(-44.38,26.47,-290.33),.16,1.51,2.39],
	["Chihiro",Vector3(-42.22,26.47,-290.37),-.82,1.58,5.11],
	# After-school queues.
	["Aru",Vector3(-382.29,-3.168,10.12),-2.48,1.57,2.23],
	["Mutsuki",Vector3(-383.73,-3.168,10.19),2.21,1.45,5.43],
	# The vendors stand on the raised floor behind each worktop. Customer
	# pairs occupy the edges, leaving the turning circle and arcade free.
	["Rumi",Vector3(-375.82,-2.441,19.43),PI,1.50,3.61],
	["Karin",Vector3(-383.8,-2.441,19.36),PI,1.56,11.71],
	["Noa",Vector3(-391.91,-2.441,19.37),PI,1.51,2.31],
	["Kirino",Vector3(-392.43,-3.172,16.42),-.43,1.56,1.55],
	["Fubuki",Vector3(-390.97,-3.172,15.5),-.71,1.46,8.66],
	["Haruka",Vector3(-384.14,-3.173,16.18),-.32,1.45,7.11],
	["Kayoko",Vector3(-385.54,-3.173,15.63),.89,1.57,11.14],
	["Megu",Vector3(-400.63,-3.172,10.47),-1.19,1.69,12.05],
	["Kasumi",Vector3(-402.4,-3.172,8.64),1.9,1.52,3.55],
	["Kotori",Vector3(-383.45,-3.172,-15.46),2.74,1.46,9.1],
	["Utaha",Vector3(-382.06,-3.172,-14.58),-2.27,1.56,10.73],
	["Maki",Vector3(-395.61,-3.173,-10.2),2.5,1.51,1.95],
	["Hibiki",Vector3(-394.41,-3.173,-10.97),-2.1,1.58,6.98],
	["Neru",Vector3(118.73,-4.898,271.69),-2.25,1.45,3.67],
	["Asuna",Vector3(117.42,-4.898,271.37),1.29,1.59,6.12],
	["Miyako",Vector3(226.44,5.052,-11.06),.51,1.51,1.65],
	["Saki",Vector3(227.52,5.052,-11.13),-.91,1.56,7.13]
]
var parties := []

func setup() -> void:
	if DisplayServer.get_name()=="headless": return
	for row in CAST:
		var person := Models.character(row[0],row[3])
		add_child(person)
		person.position=row[1]
		person.rotation.y=row[2]
		var ap := Models.idle(person)
		ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		Footlight.costume(person)
		var footlight := Footlight.new(person)
		for piece in person.find_children("*","MeshInstance3D",true,false):
			piece.layers=2
			piece.visibility_range_end=114.
			piece.visibility_range_end_margin=23.
			piece.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		parties.append([person,ap,row[4],ap.current_animation,footlight])
	var bicycle := load("res://assets/world/bike.glb").instantiate() as Node3D
	add_child(bicycle)
	bicycle.position=Vector3(-25.46,-5.965,239.83)
	bicycle.rotation=Vector3(0,-1.35,-.086)
	var stand := Models.blob(self,.67,.34)
	stand.position=bicycle.position+Vector3.UP*.011
	stand.scale.z=.47
	for wheel in ["FrontWheel","RearWheel"]:
		var pivot := bicycle.find_child(wheel,true,false) as Node3D
		if pivot:
			var tire := Models.blob(self,.132,.73)
			tire.position=Vector3(pivot.global_position.x,bicycle.position.y+.012,pivot.global_position.z)
			tire.scale.z=.48

	# The same folded mask as F01. Leave it by the rear wheel.
	var parcel := Node3D.new()
	add_child(parcel)
	parcel.position=Vector3(-24.702,-5.796,239.954)
	parcel.rotation.y=.164
	parcel.scale=Vector3.ONE*.818
	preload("res://src/play/Bank.gd").draw_bag(parcel,false)
	var crease := Models.blob(self,.425,.65)
	crease.position=Vector3(parcel.position.x,-5.955,parcel.position.z)

func pose(elapsed: float, eye: Vector3) -> void:
	for party in parties:
		var actor: Node3D=party[0]
		actor.visible=actor.position.distance_squared_to(eye)<128.*128.
		if not actor.visible: continue
		var player: AnimationPlayer=party[1]
		var idle: String=party[3]
		var beat := fposmod(elapsed+float(party[2]),13.)
		var duration: float=player.get_animation("Cafe_Reaction").length
		var reaction := beat<duration
		var clip := "Cafe_Reaction" if reaction else idle
		if player.current_animation!=clip:
			player.play(clip,0.)
		var at := beat if reaction else fposmod(beat-duration,player.get_animation(idle).length)
		player.seek(at,true)
		party[4].stamp()
