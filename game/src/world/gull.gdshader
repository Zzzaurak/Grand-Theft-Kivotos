shader_type spatial;
render_mode specular_disabled;

uniform float night;
varying float flight;

// The upper wing lifts at the shoulder; the primaries lag the elbow, then
// sweep inward on the recovery stroke. Keep the surface normal on each joint.
vec2 rotate2(vec2 p, float a) {
	float c=cos(a), s=sin(a);
	return vec2(c*p.x-s*p.y,s*p.x+c*p.y);
}

void vertex() {
	flight = 0.0;
	if (UV.x>.5 && UV.x<1.5) {
		float side=sign(VERTEX.x);
		float reach=abs(VERTEX.x);
		float wrist=smoothstep(.32,.55,reach);
		vec2 pivot=vec2(.419*side,.077);
		float bend=side*INSTANCE_CUSTOM.y*wrist;
		VERTEX.y += INSTANCE_CUSTOM.z * (UV.y-.25)*.044 * smoothstep(.13,.55,reach);
		VERTEX.xy=rotate2(VERTEX.xy-pivot,bend)+pivot;
		pivot=vec2(.061*side,.028);
		VERTEX.xy=rotate2(VERTEX.xy-pivot,side*INSTANCE_CUSTOM.x)+pivot;
		NORMAL.xy=rotate2(NORMAL.xy,bend+side*INSTANCE_CUSTOM.x);
		flight=reach;
	} else if (UV.x>1.5 && UV.x<2.5) {
		vec2 neck=vec2(0.,.164);
		VERTEX.xz=rotate2(VERTEX.xz-neck,INSTANCE_CUSTOM.w)+neck;
		NORMAL.xz=rotate2(NORMAL.xz,INSTANCE_CUSTOM.w);
	} else if (UV.x>2.5 && UV.x<3.5) {
		flight=-1.;
		VERTEX.y += INSTANCE_CUSTOM.x*UV.y*.016;
		VERTEX.x *= 1.+.073*INSTANCE_CUSTOM.z*UV.y;
	}
}

void fragment() {
	// The bars and fine quills fade into the mantle before a feather is
	// sub-pixel. The silhouette itself is sculpted in the wing's cross sections.
	vec3 paint=COLOR.rgb;
	vec3 ink=vec3(.011,.023,.064);
	float u = UV.y;
	float reach=max(.0,flight);
	float quill=abs(fract(reach*14.4+u*.18)-.5);
	float aa=min(.54,.55*fwidth(reach)*14.4+.025);
	float detail=1.-smoothstep(.16,.46,aa);
	float feather=(1.-smoothstep(.007,aa,quill))*detail;
	float width=max(.004,fwidth(flight+u*.095)*.65);
	if (flight>0.) {
		float notch=flight+.095*u-.028*quill*detail;
		float tip=smoothstep(.645-width,.645+width,notch);
		paint=mix(paint,ink*(.73+quill*.33),tip);
		float dot1=length(vec2(flight-.777,(u-.5)*.063));
		float dot2=length(vec2(flight-.726,(u-.74)*.13));
		float mirror=1.-smoothstep(.013,.019,min(dot1,dot2*1.58));
		paint=mix(paint,vec3(.88,.92,1.),mirror*detail);
		paint*=1.-feather*.25*smoothstep(.34,.74,u);
	} else if (flight<-.1) {
		float tail=min(.21,.026+width*5.);
		float bar=smoothstep(.62-tail,.62+tail,u)-smoothstep(.83-tail,.83+tail,u);
		paint=mix(paint,ink,bar*.95);
	}
	float rim=smoothstep(.04,.32,dot(NORMAL,VIEW));
	ALBEDO=mix(paint*vec3(.48,.62,.77),paint,rim);
	EMISSION=paint*vec3(.64,.82,1.)*mix(.13,.18,night);
	ROUGHNESS=1.;
}

void light() {
	float facing=dot(NORMAL,LIGHT);
	float light_band=.61*smoothstep(-.02,.22,facing)+.39*max(.0,facing);
	DIFFUSE_LIGHT+=ALBEDO*(light_band+.14*max(.0,-facing))*ATTENUATION*LIGHT_COLOR/PI;
}
