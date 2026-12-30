extends SceneTree

func _initialize():
	var dest: String = OS.get_cmdline_user_args()[0]
	var file := FileAccess.open(dest,FileAccess.WRITE)
	file.store_string(Engine.get_license_text()+"\n\n")
	for component in Engine.get_copyright_info():
		file.store_string(component.name+"\n")
		for part in component.parts:
			file.store_string(" · ".join(part.copyright)+"\n"+part.license+"\n")
		file.store_string("\n")
	for license_id in Engine.get_license_info():
		file.store_string(license_id+"\n"+str(Engine.get_license_info()[license_id])+"\n\n")
	file.close()
	quit()
