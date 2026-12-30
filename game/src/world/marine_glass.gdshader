shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform vec3 horizon_light : source_color;
uniform float night;
uniform vec3 upper_sky : source_color;
uniform vec3 solar;
varying vec3 vessel;
void vertex() { vessel = VERTEX; }
void fragment() {
	vec3 reflected = mat3(INV_VIEW_MATRIX) * reflect(-VIEW,NORMAL);
	vec3 colour = mix(vec3(.018,.085,.18),horizon_light,smoothstep(.13,.52,reflected.y)*.64);
	float oblique = pow(1.-max(0.,dot(NORMAL,VIEW)),3.);
	float stripe = fract((vessel.x+vessel.z)*.46-vessel.y*.275);
	float aa = max(.007,fwidth((vessel.x+vessel.z)*.46-vessel.y*.275)*.69);
	float band = 1.-smoothstep(.022-aa,.022+aa,abs(stripe-.745));
	band += .62*(1.-smoothstep(.017-aa,.017+aa,abs(stripe-.812)));
	band *= 1.-smoothstep(.028,.13,aa);
	colour += vec3(.61,.84,.97)*band*(.45-.3*night);
	float lamp = .28+.72*smoothstep(.21,.96,cos(vessel.z*3.89-vessel.x*.57)*.5+.5);
	float arch = smoothstep(.13,.87,fract((vessel.y-.09)/1.85));
	vec3 tea = mix(vec3(.34,.118,.057),vec3(1.9,.93,.28),lamp*arch);
	colour = mix(colour,tea,night*.87);
	float opacity = (FRONT_FACING ? .44 : .10)+.14*band+.14*oblique;
	if (UV.x>8.5) {
		// The smoked observation glass is cooler and denser at the shoulder
		// of the arch. A sliver of sunlight grazes the bent crown.
		float lift = smoothstep(2.51,4.98,vessel.y);
		float glare = max(.0,dot(reflected,solar));
		vec3 sky = mix(horizon_light,upper_sky,smoothstep(.04,.5,reflected.y));
		vec3 ocean = mix(vec3(.008,.041,.107),vec3(.013,.268,.329),smoothstep(-.73,.04,reflected.y));
		vec3 tint = mix(ocean,sky*vec3(.55,.91,1.04),smoothstep(-.06,.11,reflected.y));
		tint += band*vec3(.21,.41,.54);
		tint += vec3(1.38,1.13,.82)*pow(glare,134.)*smoothstep(-.12,.12,solar.y);
		vec3 cabin = mix(vec3(.081,.232,.41),tea,.19+.55*(1.-lift));
		colour = mix(tint,cabin,.94*night);
		opacity = (FRONT_FACING ? .53+.29*lift : .08)+.105*band+.084*oblique;
	}
	ALBEDO = colour;
	ALPHA = min(1.,opacity);
}
