shader_type spatial;
render_mode specular_disabled;
#include "res://src/world/city_light.gdshaderinc"
#include "res://src/world/heaven.gdshaderinc"

uniform sampler2D field : filter_linear_mipmap, repeat_enable;
uniform float flight_clock = 0.;
varying vec3 cloth;
varying vec3 city;
varying vec3 exposed;

vec2 spin(vec2 p, float angle) {
	float c=cos(angle),s=sin(angle);
	return vec2(c*p.x-s*p.y,s*p.x+c*p.y);
}

void vertex() {
	// Opposed screw rotation around the actual shafts. The simulation may
	// be held or scrubbed; a change of cameras never moves the blades.
	if(abs(UV.y)>.5) {
		vec2 hub = vec2(9.28*UV.y,-5.47);
		float a=UV.y*flight_clock*9.46;
		VERTEX.xy=spin(VERTEX.xy-hub,a)+hub;
		NORMAL.xy=spin(NORMAL.xy,a);
	}
	cloth=VERTEX;
	city=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz+kivotos_origin;
	exposed=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

float segment(vec2 p,vec2 a,vec2 b) {
	vec2 v=b-a;
	return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.,1.));
}

float paint(float dist,float aa) {
	return 1.-smoothstep(-aa,aa,dist);
}

// Freehand block lettering laid out on the silk in metres. Stroke
// derivatives soften the smallest details as they approach a pixel.
float logotype(vec2 p) {
	p.x-=.126*p.y;
	if(p.x < -4.94) {
		p.x+=6.25;
		float stem=segment(p,vec2(-.74,-1.),vec2(-.74,1.));
		float arm=segment(p,vec2(-.65,-.28),vec2(.71,1.));
		return min(min(stem,arm),segment(p,vec2(-.15,.13),vec2(.76,-1.)));
	}
	if(p.x < -3.89)
		return segment(p,vec2(-4.4,-1.),vec2(-4.4,1.));
	if(p.x < -1.45)
		return segment(vec2(abs(p.x+2.6),p.y),vec2(0.,-1.06),vec2(.79,1.));
	if(p.x < 1.01 || (p.x>3.22 && p.x<5.48)) {
		p.x+=p.x<1.01?.255:-4.33;
		return abs(length(vec2(p.x,p.y-clamp(p.y,-.155,.155)))-.87);
	}
	if(p.x < 3.22) {
		p.x-=2.11;
		return min(segment(p,vec2(-.83,1.),vec2(.83,1.)),
				segment(p,vec2(0.,.96),vec2(0.,-1.)));
	}
	p.x-=6.6;
	float spine=segment(p,vec2(-.49,.13),vec2(.49,-.13));
	if(p.y<0.) p=-p;
	float ends=segment(p,vec2(.703,.87),vec2(.411,1.012));
	float top=segment(p,vec2(.411,1.012),vec2(-.43,1.012));
	float hook=segment(p,vec2(-.43,1.012),vec2(-.774,.73));
	float bowl=segment(p,vec2(-.774,.73),vec2(-.74,.34));
	float link=segment(p,vec2(-.74,.34),vec2(-.49,.13));
	return min(min(min(ends,top),min(hook,bowl)),min(link,spine));
}

vec3 emblem(vec3 base,vec2 p,float aa,vec3 blue,vec3 gold) {
	float circle=length(p);
	float rim=paint(abs(circle-1.99)-.081,aa);
	float disc=paint(circle-1.72,aa);
	vec3 c=mix(mix(base,gold,rim),blue,disc);
	vec2 v=spin(p,-.39);
	float sweep=length(vec2(v.x*.257,v.y));
	float ring=paint(abs(sweep-.655)-.102,aa);
	c=mix(c,gold,ring*(v.y<0.?1.:1.-disc));
	vec2 star=abs(p)/vec2(1.04,1.37);
	float spark=pow(star.x,.61)+pow(star.y,.61);
	return mix(c,vec3(1.,.96,.793),paint(spark-1.,aa*.83));
}

vec3 silk(vec3 p,vec3 white) {
	float q=p.z/26.2;
	vec3 blue=vec3(.009,.152,.574);
	vec3 cyan=vec3(.069,.666,.92);
	vec3 gold=vec3(1.,.574,.104);
	float y=p.y+.35*q;
	float wave=y+1.17-3.88*q*q-.38*q+.39*sin(q*4.2);
	float aa=clamp(fwidth(wave)*.62,.007,.73);
	vec3 body=mix(white,blue,paint(wave+.657,aa));
	body=mix(body,cyan,paint(abs(wave+.421)-.165,aa));
	body=mix(body,gold,paint(abs(wave+.095)-.078,aa));
	body=mix(body,vec3(.019,.067,.217),paint(y+5.33-.92*q*q,aa));
	body=mix(body,gold,paint(abs(y+5.197-.92*q*q)-.072,aa));
	// A pair of tapered splashes above the keel stripe: visible when
	// following the car from the quay or flying below the gondola.
	float arc=y+4.67-2.99*pow(abs(q),3.);
	float sweep=paint(abs(arc)-.185*max(.0,1.-q*q*1.91),aa);
	body=mix(body,vec3(.018,.24,.64),sweep*(1.-smoothstep(.53,.732,abs(q))));
	// The name reads upright on each side, with a gold orbital crest.
	vec2 uv=vec2(-sign(p.x)*(p.z-1.67),y-.73);
	float aa_mark=clamp(length(fwidth(uv))*.47,.011,.91);
	if(abs(uv.y)<2.64 && abs(uv.x)<14.7 && abs(p.x)>2.41) {
		float text=paint(logotype(uv)-.224,aa_mark);
		body=mix(body,vec3(.015,.112,.331),text);
		body=emblem(body,uv+vec2(10.23,.0),aa_mark,blue,gold);
		for(int i=0;i<3;i++){
			vec2 a=vec2(8.12+float(i)*.65,-.647);
			float slash=segment(uv,a,a+vec2(.57,1.34));
			body=mix(body,i==1?gold:cyan,paint(slash-.168,aa_mark));
		}
	}
	// Ribbing, patches and broken stitches stay on the envelope under
	// pitch, yaw and roll. Suppress seams near the polar end fittings.
	float angle=atan(y/.961,p.x+.00001);
	vec2 panel=vec2(24.*angle/TAU,(p.z+.73)*.283);
	vec2 line=abs(fract(panel+.5)-.5);
	vec2 derivative=clamp(.49*fwidth(panel),vec2(.002),vec2(.39));
	vec2 seam=1.-smoothstep(vec2(.016,.011)-derivative,vec2(.016,.011)+derivative,line);
	seam*=1.-smoothstep(vec2(.045),vec2(.238),derivative);
	float stitch=paint(abs(fract(p.z*8.)-.5)-.196,clamp(fwidth(p.z)*4.,.04,.99));
	body*=1.-seam.x*(.137-.081*stitch)-.094*seam.y;
	body*=1.+.018*sin(24.*angle+.8)*(.79-seam.x);
	return body;
}

void fragment() {
	vec3 n=normalize(exposed);
	vec3 viewer=CAMERA_POSITION_WORLD+kivotos_origin;
	vec3 view=normalize(viewer-city);
	vec3 c=COLOR.rgb;
	float kind=UV.x;
	float edge=pow(1.-clamp(dot(view,n),0.,1.),3.);
	float day=1.-kivotos_night;
	vec2 brush=cloth.xz*vec2(.061,.079)+cloth.y*vec2(.037,.105);
	vec3 grain=texture(pigment,brush).rgb;
	if(kind>.5 && kind<1.5) c=silk(cloth,c);
	float sky=.5+.5*n.y;
	c*=mix(vec3(.55,.694,.896),vec3(1.,1.,1.),sky);
	c*=.928+grain.r*.123+grain.b*.036;
	vec3 glint=mix(vec3(.41,.726,1.),kivotos_key,.65*day);
	ALBEDO=c*weather_tint(cloud_cover(city,kivotos_sun,kivotos_time));
	ROUGHNESS=.92;
	EMISSION=c*(.027+.083*kivotos_night)+glint*edge*.079;
	if(abs(kind-2.)<.25) {
		vec3 mirror=reflect(-view,n);
		vec3 reflection=painted_sky(mirror,city,field,1.4);
		vec3 pane=mix(vec3(.013,.091,.177),reflection,.31+.45*edge);
		vec2 room=vec2((cloth.z+3.39)/1.455,cloth.y+7.62);
		float cell=house_hash(vec2(floor(room.x+.5),sign(cloth.x)));
		float lights=smoothstep(.04+.5*cell,.38+.54*cell,kivotos_night);
		float diagonal=room.x*.713+room.y*.463+grain.g*.117;
		float aa=clamp(.84*fwidth(diagonal),.013,.44);
		float resolve=1.-smoothstep(.064,.38,aa);
		float sheen=paint(abs(fract(diagonal)-.5)-.077,aa);
		sheen+=.65*paint(abs(fract(diagonal+.147)-.5)-.023,aa);
		float hem=.66+.34*smoothstep(-.28,.12,room.y-.165*sin(cloth.z*4.5));
		float shade=.66+.34*smoothstep(.04,.31,abs(fract(room.x+.65*cell)-.5));
		float cabin=(.47+.42*cell)*mix(.84,hem*shade,resolve);
		float horizon=smoothstep(.13,.32,mirror.y+grain.b*.14);
		pane+=horizon*vec3(.086,.272,.42)*day;
		pane+=vec3(.23,.31,.38)*sheen*resolve;
		EMISSION=pane*(.75*day+.28)+vec3(1.,.58,.181)*cabin*lights*1.54;
		ALBEDO*=.16;
	} else if(abs(kind-3.)<.25 || abs(kind-4.)<.25) {
		float blink=kind>3.5?.26+.74*pow(max(0.,sin(3.7*flight_clock)),5.):1.;
		EMISSION=COLOR.rgb*(.54+2.98*kivotos_night)*blink;
	} else if(kind>4.5) {
		vec3 beam=reflect(-view,n);
		float shine=pow(max(0.,dot(beam,kivotos_sun)),27.);
		EMISSION+=glint*(.064+.19*edge+2.2*day*shine);
	}
	EMISSION+=cloud_rays(viewer,-view,length(viewer-city),kivotos_sun,kivotos_time);
}

void light() {
	DIFFUSE_LIGHT+=edge_light(dot(NORMAL,LIGHT),ATTENUATION,ALBEDO)*LIGHT_COLOR/PI;
}
