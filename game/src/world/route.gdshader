shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tint : source_color;
uniform float spacing;
uniform float meters;

void fragment() {
	float x = abs(UV.x);
	float u = UV.y/spacing - TIME*.91;
	float chevron = abs(fract(u+x*.19)-.5);
	float arrow = (1.-smoothstep(.052,.081,chevron))*(1.-smoothstep(.72,.83,x));
	float core = 1.-smoothstep(.12,.25,x);
	float rail = 1.-smoothstep(.018,.087,abs(x-.52));
	float bloom = 1.-smoothstep(.21,.99,x);
	float fade = smoothstep(.18,1.45,UV.y)*(1.-smoothstep(65.,84.,UV.y))*smoothstep(.02,.52,meters-UV.y);
	ALBEDO = mix(tint,vec3(1.),arrow*.82) * (1.29 + arrow*.82);
	ALPHA = fade*clamp(.19*bloom+.32*core+.19*rail+arrow,0.,.96);
}
