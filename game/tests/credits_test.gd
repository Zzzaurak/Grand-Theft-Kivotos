extends "res://tests/Harness.gd"

var returned := false

func after_credits(_from_archive: bool) -> void:
	returned = true

func run() -> void:
	for ending in catalog.ENDINGS:
		returned = false
		var page := preload("res://scenes/results/Credits.tscn").instantiate()
		page.app = self
		page.configure(ending)
		root.add_child(page)
		for index in 3:
			for n in 10:
				await process_frame
			if not headless:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(dest+"/"+ending+str(index)+".png")
			page.elapsed = [7.6,18.3,21.2][index]
			page.finale.age = page.elapsed
		await process_frame
		await process_frame
		if not returned:
			printerr("Credits did not finish")
			quit(1)
			return
		page.queue_free()
		await process_frame
	print("PASS three non-interactive finales and automatic return")
	quit()
