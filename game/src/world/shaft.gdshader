shader_type spatial;
render_mode blend_add, depth_draw_never, unshaded, cull_back, shadows_disabled;

varying float along;
varying vec3 toward;
varying vec3 radial;

void vertex() {
	along = VERTEX.y / 960.0 + .5;
	radial = NORMAL;
	toward = CAMERA_POSITION_WORLD - (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	float f = abs(dot(normalize(radial.xz),normalize(toward.xz+vec2(.0001))));
	float ray = pow(f,100.0)*1.35 + pow(f,8.0)*.24;
	float fade = 1.-smoothstep(.01,.76,along);
	ALBEDO = mix(vec3(.10,.58,1.),vec3(.86,1.,1.),pow(f,45.));
	ALPHA = ray*fade;
}
