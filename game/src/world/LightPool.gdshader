shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled;

void fragment() {
	float r = length(UV-vec2(0.5))*2.0;
	float rim = 1.0 - smoothstep(0.02,0.069,abs(r-0.77));
	ALBEDO = vec3(1.0,0.86,0.46);
	ALPHA = (1.0-smoothstep(0.12,0.93,r))*0.15 + rim*0.085;
}
