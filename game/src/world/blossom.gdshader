shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform float air_time;
uniform float night;
varying float pollen;
varying float flare;

void vertex() {
	vec4 seed=INSTANCE_CUSTOM;
	float t=fract(seed.x+air_time*(.119+.063*seed.y));
	float flutter=seed.z*19.+t*32.;
	float drift=seed.w*17.+t*6.;
	pollen=step(.80,seed.y);
	flare=.56+.44*cos(flutter*.76);
	float lift=.12*sin(flutter)+.16*cos(drift);
	float size=smoothstep(.0,.09,t)*(1.-smoothstep(.84,1.,t));
	float distance_fade=smoothstep(17.,42.,distance(MODEL_MATRIX[3].xyz,CAMERA_POSITION_WORLD));
	vec3 spin=normalize(vec3(cos(flutter*.68),.5+seed.y,sin(flutter*.68)));
	vec3 tangent=normalize(cross(spin,vec3(0.,1.,.0)));
	vec3 up=cross(tangent,spin);
	mat3 turn=mat3(tangent,spin,up);
	VERTEX=turn*VERTEX*(size*(1.-distance_fade))*(1.05+.44*seed.x)*mix(1.,.52,pollen);
	NORMAL=turn*NORMAL;
	VERTEX+=vec3(t*(3.2+seed.z*3.4)+.42*sin(drift),lift-t*seed.w*3.6+pollen*.93*sin(t*3.14),
			t*1.38+.56*sin(drift*.8)+.19*cos(flutter*.43));
}

void fragment() {
	vec3 petal=mix(vec3(.97,.23,.46),vec3(1.,.87,.88),UV.y);
	vec3 pollen_light=vec3(1.,.76,.36)*(.83+.41*flare);
	ALBEDO=mix(petal,pollen_light,pollen);
	EMISSION=mix(petal*(.26-.13*night),pollen_light*(.52+.69*flare),pollen);
}
