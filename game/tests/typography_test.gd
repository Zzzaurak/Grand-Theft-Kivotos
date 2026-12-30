extends SceneTree
const Paper = preload("res://src/ui/Paper.gd")
var characters := {}

func collect(dir: String) -> void:
	for name in DirAccess.get_files_at(dir):
		if name.get_extension() in ["gd","gdshader","json"]:
			var body := FileAccess.get_file_as_string(dir.path_join(name))
			for i in body.length():
				var code := body.unicode_at(i)
				if code>32:
					characters[code] = true
	for folder in DirAccess.get_directories_at(dir):
		collect(dir.path_join(folder))

func _initialize():
	var hud := preload("res://src/ui/Hud.gd").new()
	hud.w = {"radio_time":1.0,"radio":["Midori","test"]}
	for y in range(590,671):
		if not hud._over_radio(Rect2(411,y,233,16)):
			push_error("Floating marker intersects live subtitles")
			quit(1)
			return
	hud.w.radio_time = 0
	if hud._over_radio(Rect2(411,601,200,48)):
		push_error("Cleared radio still hides markers")
		quit(1)
		return
	hud.free()
	for folder in ["res://src","res://data",ProjectSettings.globalize_path("res://").path_join("../content").simplify_path()]:
		collect(folder)
	# Blender exports escaped JSON strings. Verify the decoded place names.
	for entry in preload("res://src/world/Bay.gd").atlas.sites.values():
		for letter in entry.name:
			characters[letter.unicode_at(0)] = true
	var missing := ""
	for face in [Paper.BODY, Paper.DISPLAY]:
		if face.allow_system_fallback or not face.get_font_name().begins_with("Kivotos UI"):
			push_error("Expected bundled UI font without system fallback")
			quit(1)
			return
		for code in characters:
			if not face.has_char(code):
				missing += String.chr(code)
	if missing or characters.size()<1000:
		push_error("Missing glyphs: "+missing)
		quit(1)
		return
	print("PASS both bundled weights cover ",characters.size()," visible script and content characters without system fallback")
	quit(0)
