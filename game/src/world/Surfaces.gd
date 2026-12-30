extends RefCounted
## Shared tiled detail for Blender's colour-batched architecture. Resolve the
## material once per batch, never duplicate a texture or rewrite a GLB resource.
const SkyRig = preload("res://src/world/Sky.gd")
const RELIEF := preload("res://assets/world/relief.png")
const LAMPS := preload("res://assets/world/lamplight.png")
const SHADER := preload("res://src/world/surface.gdshader")
# Metres per tile, reference sRGB luma, colour contrast, normal weight, metalness.
const PROFILES := {
	"asphalt":[4.2,.35,.87,.48,.02], "sidewalk":[4.0,.46,.74,.45,.0],
	"plaster":[3.5,.70,.70,.31,.0], "brick":[3.2,.57,.94,.58,.0],
	"corrugated":[3.0,.69,.91,.65,.38], "metal":[4.5,.23,.54,.38,.36],
	"sand":[5.5,.46,.66,.54,.0], "cobble":[3.0,.39,.69,.53,.0],
	"deck":[3.4,.58,.88,.43,.0],
}
const PAINTS := {
	"asphalt":["657993","537296","a19286","514e64","ae9f9e","3d5966","455171","506884"],
	"sidewalk":["d9dce1","c1d9e8","afa6b4","81a6a6","bacbd4"],
	"plaster":["e9f6fc","fff1d6","fff7df","e8e5fc","e1f4e3","ffebd4","daeeff","ebf6f7",
		"e3fafc","d7edff","fffde5","ffe1ae","fffaf0","fff4db","ffe5d4","fff6e6","ffe6c1"],
	"brick":["d8805f","cc785b","9e6272","9a6774"],
	"corrugated":["ca4448","31779c","8d5256","e5a545","513947","82808a","aa6457"],
	"metal":["7b939b","7f9b9f","6a7889","adcfec","374759","495e78","657d99","5481ac"],
	"sand":["f7d693","f5e1b4","f1cf8c"],
	"cobble":["ebddcf","e1cdb4"],
	"deck":["f1ba84","b4724c","db985a","d99861"]
}

static func finish(color: String, tint: Color) -> Material:
	for kind in PAINTS:
		if color in PAINTS[kind]:
			var profile: Array = PROFILES[kind]
			var material := ShaderMaterial.new()
			material.resource_name = "Surface_"+kind
			material.shader = SHADER
			material.set_shader_parameter("tint",tint)
			material.set_shader_parameter("spill",LAMPS)
			material.set_shader_parameter("skyline",RELIEF)
			SkyRig.bind_clouds(material)
			material.set_shader_parameter("pigment",preload("res://assets/world/pigment.png"))
			material.set_shader_parameter("tile_size",profile[0])
			material.set_shader_parameter("reference",profile[1])
			material.set_shader_parameter("contrast",profile[2])
			material.set_shader_parameter("relief",profile[3])
			material.set_shader_parameter("metalness",profile[4])
			for channel in ["albedo","normal","roughness"]:
				var path := "res://assets/textures/surfaces/%s/%s.jpg"%[kind,channel]
				material.set_shader_parameter(channel+"_map",load(path))
			return material
	return null
