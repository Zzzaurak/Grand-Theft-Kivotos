extends SceneTree
## Frame-accurate, window-independent capture of the live director. No input,
## save data or session. Every output pixel is rendered by the actual city.
const Tour = preload("res://src/cinema/CityTour.gd")
const Book = preload("res://src/cinema/ShotBook.gd")
const CARDS := [
	["sunny",3,.38],["trinity",5,.33],["millennium",6,.415],["eridu",9,.46],
	["abydos",10,.29],["gehenna",13,.76]
]
const STILLS := Book.STILLS
var contacts := Image.create_empty(Book.CELL.x*Book.COUNT,Book.CELL.y*Book.PAGES,false,Image.FORMAT_RGB8)
var output: String
var kind: String
var res: Vector2i
var fps: int
var frame_start := 0
var frame_end := 0
var print_view := SubViewport.new()
var film := Tour.new()
var previous := -1
var broken := false

func _initialize():
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or args.size()!=6:
		printerr("Usage: run scripts/capture_bay.py from a graphics session.")
		quit(2)
		return
	output=args[0]
	kind=args[1]
	res=Vector2i(int(args[2]),int(args[2])*9/16)
	fps=int(args[3])
	frame_start=int(args[4])
	frame_end=int(args[5])
	if not kind in ["film","stills","proof","cards"] or res.x<640 or fps<1:
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(output)
	call_deferred("_run")

func _frame(t: float,basename: String):
	film.seek(t)
	var warm := previous!=film.shot or kind!="film"
	previous=film.shot
	# Let skinning and the reflected sub-camera settle at a hard cut.
	for j in (4 if warm else 1):
		await process_frame
		RenderingServer.force_draw(false,1./fps)
	var image := print_view.get_texture().get_image()
	if not image or image.get_size()!=res or image.is_empty():
		printerr("Invalid raster for ",basename)
		broken=true
		return
	var filename := output.path_join(basename)
	if kind=="stills":
		var slot := film.shot
		var thumb := image.duplicate() as Image
		thumb.convert(Image.FORMAT_RGB8)
		thumb.resize(Book.CELL.x,Book.CELL.y,Image.INTERPOLATE_LANCZOS)
		contacts.blit_rect(thumb,Rect2i(Vector2i.ZERO,Book.CELL),Book.corner(slot))
	if kind in ["stills","cards"] and image.save_png(filename+".png")!=OK:
		broken=true
	if image.save_jpg(filename+".jpg",.984 if kind=="film" else .964)!=OK:
		broken=true
	if warm:
		print("CAPTURE ",basename,"  ",film.label,"  film %.3f s   clock %.3f"%[film.reel,film.sky.get_hour()])

func _run():
	seed(68)
	Engine.max_fps=0
	print_view.size=res
	print_view.gui_disable_input=true
	print_view.own_world_3d=true
	print_view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(print_view)
	film.manual=true
	print_view.add_child(film)
	film.start_movie()
	print_view.mesh_lod_threshold=.42
	var total := roundi(Book.duration()*fps)
	print("META ",total," ",res.x," ",res.y," ",fps," ",Book.SHOTS.size())
	if kind=="film":
		frame_end=mini(frame_end,total) if frame_end>0 else total
		for i in range(frame_start,frame_end):
			await _frame(i/float(fps),"frame-%06d"%i)
			if i%(fps*3)==0: print("FRAME ",i," / ",total)
			if broken: break
	elif kind=="proof":
		for shot in Book.SHOTS.size():
			for i in 5:
				var offset: float=Book.SHOTS[shot][1]*(.002+.249*i)
				await _frame(Book.start(shot)+offset,"%02d_%d"%[shot,i])
				if broken: break
	elif kind in ["cards","stills"]:
		for row in CARDS if kind=="cards" else STILLS:
			await _frame(Book.start(row[1])+Book.SHOTS[row[1]][1]*row[2],row[0])
			if broken: break
	if kind=="stills" and not broken:
		broken=contacts.save_png(output.path_join("filmstrip.png"))!=OK
	film.free()
	print_view.free()
	await process_frame
	if not broken: print("PASS ",kind," ",res," ",fps)
	quit(1 if broken else 0)
