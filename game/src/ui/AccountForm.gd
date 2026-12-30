extends "res://src/ui/Page.gd"

var edits: Array[LineEdit] = []
var problem := ""

func _prepare(edit: LineEdit, y: float, hint_text: String, limit: int, secret := false) -> void:
	edits.append(edit)
	edit.secret = secret
	edit.secret_character = "*"
	edit.placeholder_text = hint_text
	edit.max_length = limit
	edit.position = Vector2(555,y)
	edit.size = Vector2(584,58)
	edit.add_theme_font_override("font",font)
	edit.add_theme_font_size_override("font_size",21)
	edit.add_theme_color_override("font_color",INK)
	edit.add_theme_color_override("font_placeholder_color",BLUEGRAY)
	edit.add_theme_color_override("caret_color",BLUE)
	edit.add_theme_color_override("selection_color",TEAL)
	for state in ["normal","focus"]:
		var bg := StyleBoxFlat.new()
		bg.bg_color = WHITE
		bg.set_corner_radius_all(12)
		bg.set_border_width_all(3)
		bg.border_color = BLUE if state=="focus" else PALE
		bg.content_margin_left = 18
		bg.content_margin_right = 18
		edit.add_theme_stylebox_override(state,bg)
	add_child(edit)

func editing() -> bool:
	return edits.any(func(edit):return edit.has_focus())

func text_key(code: int) -> void:
	if code==KEY_ESCAPE:
		app.back()
		return
	var at := edits.find(get_viewport().gui_get_focus_owner())
	if at<0:
		return
	var step := -1 if code==KEY_TAB and Input.is_key_pressed(KEY_SHIFT) else 1
	if at+step>=0 and at+step<edits.size():
		edits[at+step].grab_focus()
	elif code==KEY_TAB:
		get_viewport().gui_release_focus()
		focus = "submit"
	else:
		accept("submit")

func _exit_tree() -> void:
	for edit in edits:
		if is_instance_valid(edit) and edit.secret:
			edit.clear()
