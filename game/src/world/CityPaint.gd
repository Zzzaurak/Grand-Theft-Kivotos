extends RefCounted
## Shared architectural swatches and the eight live light/animation uniforms.
## The current camera publishes the palette once; secondary lenses sample it.
const SkyRig = preload("res://src/world/Sky.gd")
const Surfaces = preload("res://src/world/Surfaces.gd")
const INK = preload("res://src/world/mural.gdshader")
const LEAF = preload("res://src/world/leaves.gdshader")
const PRISM = preload("res://src/world/prism.gdshader")
const WINDOW = preload("res://src/world/glazing.gdshader")
const GRAIN = preload("res://assets/world/pigment.png")
const FIELD = preload("res://assets/sky/cumulus.png")
const PANE := ["4785b2","5f99c8","6dc4da","203457","3b4564","54395b","42b1b8","1b627b",
	"4a91b2","82c9de","a5dcee","70b0d0","a1c9e8","87bada","4097d0","4a9eb0","5380a9",
	"356988","447e95","525775","21647a","578f9d"]
const SHOP := ["356988","447e95","525775","21647a","578f9d"]
const LEAVES := ["db6d98","f78da6","ffb1c4","ffe0df","147973","28ac87","66c679","b6e772",
	"98444b","cf6247","f49751","ffd267","1a484d","216363","499279","81c48f","229b78",
	"4cc478","70c955","299977","48ac82","72bf81","f984a8","ffb6c7","ffd9ed","36bc93","62ce78"]
const BEDROCK := {
	"Harbour_Sand":"f7d693","Harbour_Asphalt":"506884","Harbour_Quarry":"ebddcf"
}
static var paints := {}

static func _linear(c: Color) -> Vector3:
	c = c.srgb_to_linear()
	return Vector3(c.r,c.g,c.b)

static func publish(sky, anchor := Vector3.ZERO) -> void:
	if DisplayServer.get_name()=="headless":
		return
	RenderingServer.global_shader_parameter_set("kivotos_origin",anchor)
	RenderingServer.global_shader_parameter_set("kivotos_night",sky.night)
	RenderingServer.global_shader_parameter_set("kivotos_sun",sky.sun_dir)
	RenderingServer.global_shader_parameter_set("kivotos_time",sky.wind)
	RenderingServer.global_shader_parameter_set("kivotos_hour",sky.get_hour())
	RenderingServer.global_shader_parameter_set("kivotos_horizon",_linear(sky.horizon_color))
	RenderingServer.global_shader_parameter_set("kivotos_zenith",_linear(sky.zenith_color))
	RenderingServer.global_shader_parameter_set("kivotos_key",_linear(sky.sun_color))

static func swatch(tag: String, albedo: Color) -> Material:
	if paints.has(tag):
		return paints[tag]
	var tint := tag.get_slice("_",1).get_slice(".",0)
	var light := tag.begins_with("Glow_") or tag=="Harbour_Lantern" or tint in ["ffefba","e1fbff"]
	var verandah := tag=="Harbour_CanopyGlass"
	var glass := not light and (verandah or tint in PANE or tag=="Harbour_Pane")
	var foliage := tint in LEAVES or tag=="Harbour_Tree"
	if tag=="Harbour_Prism":
		var gem := ShaderMaterial.new()
		gem.shader=PRISM
		gem.set_shader_parameter("field",FIELD)
		SkyRig.bind_clouds(gem)
		gem.set_shader_parameter("pigment",GRAIN)
		paints[tag]=gem
		return gem
	if not (light or glass or foliage):
		var material := Surfaces.finish(BEDROCK.get(tag,tint), Color.WHITE if tag in BEDROCK else albedo)
		if material:
			paints[tag] = material
			return material
	var paint := ShaderMaterial.new()
	paint.resource_name = tag
	paint.shader = WINDOW if glass else (LEAF if foliage else INK)
	paint.set_shader_parameter("tint",Color.WHITE if tag.begins_with("Harbour_") else albedo)
	paint.set_shader_parameter("pigment",GRAIN)
	SkyRig.bind_clouds(paint)
	if glass:
		paint.set_shader_parameter("field",FIELD)
		paint.set_shader_parameter("skyline",Surfaces.RELIEF)
		paint.set_shader_parameter("curtain_wall",tag=="Harbour_Pane")
		paint.set_shader_parameter("display_case",tint in SHOP)
		paint.set_shader_parameter("verandah",verandah)
	elif not foliage:
		paint.set_shader_parameter("spill",Surfaces.LAMPS)
		paint.set_shader_parameter("skyline",Surfaces.RELIEF)
		paint.set_shader_parameter("signal_paint",light)
		paint.set_shader_parameter("mountain",tag=="Harbour_Highland")
		paint.set_shader_parameter("enamel",tag=="Harbour_Enamel")
		paint.set_shader_parameter("waterline",tag=="Harbour_Riprap")
	paints[tag] = paint
	return paint

static func contours(camera: Camera3D) -> MeshInstance3D:
	if DisplayServer.get_name()=="headless" or RenderingServer.get_current_rendering_method()!="forward_plus":
		return null
	var sheet := MeshInstance3D.new()
	var canvas := QuadMesh.new()
	canvas.size = Vector2(2,2)
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://src/world/contours.gdshader")
	ink.set_shader_parameter("paper",GRAIN)
	ink.render_priority = -100
	sheet.name = "ChromaticContour"
	sheet.mesh = canvas
	sheet.material_override = ink
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.layers = 1 << 2
	sheet.extra_cull_margin = 16384.
	camera.add_child(sheet)
	return sheet
