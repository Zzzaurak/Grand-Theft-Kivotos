extends SceneTree
# Deterministic fixtures for real-time level tests. No production profile or server commands.
const Catalog = preload("res://src/Catalog.gd")
const World = preload("res://src/world/World.gd")
const District = preload("res://src/world/District.gd")
const Models = preload("res://src/world/Models.gd")
var session := {"account":{"role":"guest"},"board":{"history":{"tapes":[],"cleared":[],"endings":[]},"entries":[],
		"access":{"party":["momoi","midori","yuzu","arisu","kei"],"districts":District.ZONES,"postgame":true}},
		"workshop":{"studio":{"cash":840,"clout":223,"interior":{"displayed":[],"owned":[]},"development":{"test":0,"code":0,"story":0,"art":0}}}}
var catalog := Catalog.new()
var world
var keys := preload("res://src/input/Bindings.gd").new()
var options := {"assist":true,"quality":true,"shake":true}
var busy := false
var test_finished := false
var failure := ""
var final_report := {}
var mode := ""
var last_district := "sunny"
var dest := ""
var headless := true
var hud
var snaps := 0

func _initialize():
	headless = DisplayServer.get_name()=="headless"
	if not headless:
		dest = OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(dest)
	seed(1988)
	for id in catalog.games:
		session.board.entries.append({"key":id,"district":catalog.districts[id],"choice":{"Available":{}}})
	call_deferred("run")

func run():
	pass

func sfx(_id): pass
func music(_id): pass
func has_pass(): return false
func open_panel(_id, item=""):
	mode = item
func failed(msg):
	failure = msg
	test_finished = true
func won(report,_clips):
	final_report = report
	test_finished = true

func choice(id: String, path := "quiet") -> Dictionary:
	if id.begins_with("stars-"):
		return {"StarTrial":{"district":catalog.districts[id]}}
	if id in catalog.HEISTS:
		return {"Dual":{"mission":id,"approach":path}}
	if id in catalog.ENDINGS:
		return {"Premiere":{"ending":id}}
	if id in catalog.games:
		return {"Standard":{"mission":id}}
	return {}

func mount(id: String, path := "quiet"):
	if world:
		world.free()
		world = null
		await process_frame
	test_finished = false
	final_report = {}
	failure = ""
	mode = ""
	world = World.new()
	root.add_child(world)
	var plan = choice(id,path)
	var zone = catalog.zone(catalog.key(plan)) if plan else id
	world.build(self,zone,plan)
	await physics_frame
	await physics_frame
	await physics_frame

func snap(id: String, frames := 2):
	for frame in frames:
		await physics_frame
	if not headless:
		await RenderingServer.frame_post_draw
		var file := dest+"/"+id+".png"
		var img := root.get_texture().get_image()
		img.save_png(file)
	print("INFO ",id,"  ",world.crew.body.position,"  ",world.mission.step)
	snaps += 1
