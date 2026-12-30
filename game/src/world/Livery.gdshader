shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec3 enamel : source_color;
uniform vec3 stripe : source_color;
uniform int pattern;
uniform float density = 1.0;
uniform sampler2D original : source_color, hint_default_white, filter_linear_mipmap;
uniform bool keep_texture = false;
varying vec3 body;

void vertex() {
	// Local coordinates keep the graphics on the moving turret or bicycle frame.
	body = VERTEX * density;
}

float band(float axis, float centre, float half_width) {
	float edge = max(0.002, fwidth(axis)*0.6);
	return 1.0 - smoothstep(half_width-edge, half_width+edge, abs(axis-centre));
}

void fragment() {
	float x = abs(body.x);
	float y = body.y;
	float z = body.z;
	float accent = 0.0;
	vec3 paint = enamel;
	if (pattern == 1) {
		// Cherry blossoms printed in a staggered repeat.
		vec2 cell = vec2(z+x*0.72,y+x*0.86)*2.35;
		cell.x += 0.5*mod(floor(cell.y),2.0);
		vec2 p = fract(cell)-0.5;
		float petal = 0.198 + 0.066*cos(5.0*atan(p.y,p.x+0.00001));
		accent = 1.0-smoothstep(petal-0.02,petal+0.02,length(p));
		accent *= smoothstep(0.03,0.062,length(p));
	} else if (pattern == 2) {
		float wave = y + 0.13*sin(4.9*z+x*1.7);
		accent = band(wave,0.77,0.11) + band(wave,0.55,0.035) + band(x,0.24,0.054);
		paint *= mix(0.54,1.0,smoothstep(0.28,1.32,y));
	} else if (pattern == 3) {
		float flash = fract(0.83*z + 0.61*y + x*0.44);
		accent = band(flash,0.38,0.135) + band(flash,0.605,0.032);
	} else {
		float grid = mod(floor(z*6.0) + floor(y*6.0),2.0);
		accent = band(x,0.27,0.08) + band(x,0.425,0.021)
			   + band(y,0.84,0.165)*grid + band(y,1.083,0.021);
	}
	accent = clamp(accent,0.0,1.0);
	ALBEDO = mix(paint,stripe,accent);
	if (keep_texture) {
		vec3 base = texture(original,UV).rgb;
		ALBEDO *= mix(vec3(0.42),vec3(1.15),sqrt(base));
	}
	ROUGHNESS = 0.36;
	METALLIC = 0.18;
	SPECULAR = 0.32;
	EMISSION = stripe * accent * (pattern==3 ? 1.4 : 0.14);
}
