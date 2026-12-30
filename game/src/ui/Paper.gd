extends Control

# All UI coordinates use the 1440 × 810 design canvas. Labels use baseline y.
const INK := Color("142340")
const BLUE := Color("1663ee")
const TEAL := Color("56f1d5")
const PINK := Color("ff497d")
const GOLD := Color("ffda48")
const WHITE := Color("ffffff")
const GRAY := Color("93adc9")
const FADE := Color("203759")
const PALE := Color("cbe4fa")
const Keys = preload("res://src/input/Bindings.gd")
const Models = preload("res://src/world/Models.gd")
const BODY := preload("res://assets/fonts/KivotosUI-Medium.otf")
const DISPLAY := preload("res://assets/fonts/KivotosUI-Black.otf")
var font: Font = BODY
var heavy: Font = DISPLAY
var latin: Font = DISPLAY
var styles := {}
var portraits := {}
var app
var elapsed := 0.0
var targets := []
var focus := ""
var enabled := true

func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(dt: float) -> void:
	if visible:
		elapsed += dt
		queue_redraw()

func panel(rect: Rect2, color: Color, radius := 0, border := 0, edge := INK) -> void:
	if radius <= 0 and border == 0:
		draw_rect(rect, color)
		return
	var key := str(color.to_rgba32())+"-"+str(radius)+"-"+str(border)+"-"+str(edge.to_rgba32())
	if not styles.has(key):
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(radius)
		style.bg_color = color
		style.set_border_width_all(border)
		style.border_color = edge
		styles[key] = style
	draw_style_box(styles[key], rect)

func label(text: String, x: float, y: float, px := 22, color := WHITE, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT, face: Font = null, stroke := 0, edge := INK) -> void:
	if face == null:
		face = font
	var pos := Vector2(roundf(x),roundf(y))
	var point_size := px
	if width > 0:
		var natural := face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		if natural > width:
			point_size = maxi(10, floori(float(px)*width/natural))
	if stroke > 0:
		draw_string_outline(face,pos,text,align,width,point_size,stroke,edge)
	draw_string(face,pos,text,align,width,point_size,color)

func middle(text: String, rect: Rect2, px := 22, color := WHITE, face: Font = null) -> void:
	label(text,rect.position.x,rect.get_center().y+px*.35,px,color,rect.size.x,HORIZONTAL_ALIGNMENT_CENTER,face)

func slant(r: Rect2, tint: Color, cut := 12.0) -> void:
	var p := r.position
	var v := r.end
	draw_colored_polygon(PackedVector2Array([p+Vector2(cut,0),Vector2(v.x,p.y),v-Vector2(cut,0),Vector2(p.x,v.y)]),tint)

func star(at: Vector2, radius: float, tint: Color, count := 5, factor := 0.53, angle := 0.0) -> void:
	var pts := PackedVector2Array()
	for i in count*2:
		pts.append(at+Vector2.UP.rotated(angle+PI*i/count)*radius*(1.0 if i%2==0 else factor))
	draw_colored_polygon(pts,tint)

# The tip lies on local +X. A straight shaft and swept-back wings remain
# visible on a small button as well as a rotating world-space direction cue.
static var _arrow_vertices := PackedVector2Array([
	Vector2(1.24,0),Vector2(.03,-.86),Vector2(-.23,-.65),Vector2(.13,-.28),
	Vector2(-1.12,-.28),Vector2(-1.12,.28),Vector2(.13,.28),Vector2(-.23,.65),Vector2(.03,.86)
])

static func arrow_shape(at: Vector2, radius: float, angle: float) -> PackedVector2Array:
	return Transform2D(angle,at).scaled_local(Vector2.ONE*radius)*_arrow_vertices

func arrow(at: Vector2, radius: float, tint: Color, angle := 0.0, edge := Color.TRANSPARENT) -> void:
	var points := arrow_shape(at,radius,angle)
	var outline := points.duplicate()
	outline.append(points[0])
	if edge.a>0:
		draw_polyline(outline,edge,clampf(radius*.46,3.5,6.5),true)
	draw_colored_polygon(points,tint)
	draw_polyline(outline,tint,1.0,true)

func gamepad(at: Vector2, scale_factor: float, tint: Color, buttons: Color) -> void:
	draw_set_transform(at,0,Vector2.ONE*scale_factor)
	panel(Rect2(-19,-11,38,22),tint,9)
	for dir in [-1,1]:
		draw_circle(Vector2(dir*13,7),7,tint,true,-1,true)
	draw_line(Vector2(-14,0), Vector2(-4,0),buttons,3,true)
	draw_line(Vector2(-9,-5), Vector2(-9,5),buttons,3,true)
	draw_circle(Vector2(7,2),2.3,buttons,true,-1,true)
	draw_circle(Vector2(12,-2.5),2.3,buttons,true,-1,true)
	draw_set_transform(Vector2.ZERO)

func dots(region: Rect2, tint: Color, spacing := 15.0, radius := 1.6) -> void:
	for i in ceili(region.size.x/spacing):
		for j in ceili(region.size.y/spacing):
			draw_circle(region.position+Vector2(i*spacing,j*spacing),radius,tint)

func photo(id: String, rect: Rect2, tint := WHITE) -> void:
	if not portraits.has(id):
		var path := "res://assets/portraits/" + id + ".png"
		if not ResourceLoader.exists(path):
			return
		portraits[id] = load(path)
	draw_texture_rect(portraits[id],rect,false,tint)

func keycap(key: String, x: float, y: float, w := 35.0, color := PALE, h := 28.0) -> void:
	panel(Rect2(x,y,w,h),color,6)
	middle(key,Rect2(x,y,w,h),16,INK,latin)

func hit(id: String, rect: Rect2) -> bool:
	targets.append({"id":id,"rect":rect})
	if focus.is_empty():
		focus = id
	return focus == id

func button(id: String, text: String, rect: Rect2, tint := GOLD, px := 23) -> void:
	var hot := hit(id,rect)
	var area := rect
	if hot:
		area.position.y -= 3
	panel(Rect2(area.position+Vector2(0,4),area.size),INK,13)
	panel(area,tint if hot else WHITE,13,3)
	if hot:
		arrow(Vector2(area.position.x+21,area.get_center().y),7.3,INK)
	var margin := 34 if hot else 20
	middle(text,area.grow_individual(-margin,0,-margin,0),px,INK,heavy)

func field(text: String) -> String:
	return app.keys.describe(Keys.FIELD,text)

func menu(text: String) -> String:
	return app.keys.describe(Keys.MENU,text)

func register_input(event: InputEvent, code: int) -> bool:
	if not enabled or not visible or app == null or app.busy:
		return false
	if event is InputEventMouseMotion:
		for target in targets:
			if target.rect.has_point(event.position):
				if focus != target.id:
					app.sfx("tick")
				focus = target.id
				return true
	elif event is InputEventMouseButton and event.pressed and code==0:
		if event.button_index == MOUSE_BUTTON_LEFT:
			for target in targets:
				if target.rect.has_point(event.position):
					choose(target.id)
					return true
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			accept("back")
			return true
		else:
			return wheel(event.button_index)
	elif code>0 and event.is_pressed():
		if shortcut(code):
			return true
		match code:
			KEY_ESCAPE, KEY_BACKSPACE:
				accept("back")
				return true
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				if focus:
					choose(focus)
					return true
			KEY_W,KEY_UP,KEY_A,KEY_LEFT,KEY_S,KEY_DOWN,KEY_D,KEY_RIGHT,KEY_TAB:
				if not targets:
					return false
				var position := 0
				for i in targets.size():
					if targets[i].id == focus:
						position = i
				var step := -1 if code in [KEY_W,KEY_A,KEY_UP,KEY_LEFT] or app.keys.down(Keys.MENU,KEY_SHIFT) else 1
				focus = targets[posmod(position+step,targets.size())].id
				app.sfx("tick")
				return true
	return false

func choose(id: String) -> void:
	focus = id
	app.sfx("click")
	accept(id)

func wheel(_key: int) -> bool:
	return false

func shortcut(_key: int) -> bool:
	return false

func accept(_key: String) -> void:
	pass
