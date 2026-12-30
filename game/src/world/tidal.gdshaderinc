// Shared surface used by both the water and the helical wake ribbons. Spatial
// phase follows the surveyed bay, even if a mission has a different local origin.
uniform float water_clock;
uniform sampler2D whitecaps : repeat_enable, filter_linear_mipmap_anisotropic;

float tide(vec2 p, float t) {
	return .038*sin(dot(p,vec2(.16,.68))-t*1.13)
	     + .026*sin(dot(p,vec2(.41,-.26))-t*.81)
	     + .012*sin(dot(p,vec2(.91,.33))-t*1.58);
}

float band(float edge, float value, float feather) {
	float w = max(feather, .73*fwidth(value));
	return smoothstep(edge-w,edge+w,value);
}
