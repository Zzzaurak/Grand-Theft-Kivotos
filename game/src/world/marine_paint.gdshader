shader_type spatial;
render_mode diffuse_toon, specular_schlick_ggx;
#include "res://src/world/cloudlight.gdshaderinc"

uniform float water_clock;
uniform float night;
uniform float phase_offset;
uniform vec3 yard_hull;
uniform vec3 yard_band;
uniform vec3 second_hull : source_color;
uniform vec3 second_band : source_color;
uniform bool alternate;

global uniform vec3 kivotos_sun;
global uniform vec3 kivotos_key;
global uniform vec3 kivotos_origin;
global uniform float kivotos_time;
varying vec3 local_pos;
varying vec3 position;

// The compass is screen-printed on the actual jib in local cloth space.
// Its bearing, piping and seams deform with the same rig as the sail.
vec3 wind_rose(vec3 cloth,vec3 p) {
	float f=(p.z>.72)?1.:-1.;
	vec2 uv=vec2(abs(p.z-.72)-1.691,p.y-8.467)*vec2(1.12,.909);
	float r=length(uv);
	float aa=max(.003,.78*fwidth(r));
	vec3 blue=vec3(.024,.206,.482);
	vec3 saffron=vec3(1.,.36,.046);
	if(f>0.){
		float brass=1.-smoothstep(.091-aa,.091+aa,abs(r-1.189));
		float orbit=1.-smoothstep(.022-aa,.022+aa,abs(r-1.367));
		vec2 quadrant=abs(uv);
		float ray=max(quadrant.x,quadrant.y)+2.91*min(quadrant.x,quadrant.y);
		float compass=1.-smoothstep(.96-aa,.96+aa,ray);
		vec3 dye=mix(blue,saffron,smoothstep(.0,.05,uv.y));
		cloth=mix(cloth,blue,.87*brass+.71*orbit);
		cloth=mix(cloth,dye,compass);
	} else {
		// A lighter companion stripe on the main.
		float flight=p.y-.73*abs(p.z-.72);
		float hem=1.-smoothstep(.084-aa,.084+aa,abs(flight-5.26));
		hem+=1.-smoothstep(.034-aa,.034+aa,abs(flight-4.91));
		cloth=mix(cloth,blue,.61*hem);
	}
	return cloth;
}
void vertex() {
	local_pos = VERTEX;
	if (abs(UV.x-3.)<.1) {
		// Pin the hoist and let the free tip flutter in the vessel's frame.
		float phase = 5.72*water_clock + phase_offset - 7.4*UV.y;
		VERTEX.xy += vec2(.112*sin(phase)+.04*sin(phase*2.3),.045*cos(phase))*UV.y;
	}
	if (abs(UV.x-7.)<.1) {
		// Sailcloth, stitching and battens share a wind field. Keep the
		// luff at the mast and the leech tight, especially near the head.
		float z = VERTEX.z-.72;
		float height = max(.0,14.88-VERTEX.y)/(z>0. ? 11.76 : 10.74);
		float span = clamp((abs(z)-.063)/max(.01,height*6.49),.0,1.);
		float wind = 1.89*water_clock+phase_offset-.85*z-.56*VERTEX.y;
		VERTEX.x += height*sin(span*3.14159)*(.149*sin(wind)+.067*sin(wind*1.73));
	}
	if (abs(UV.x-6.)<.1) {
		float seed = sin(UV.y*1.36);
		float t = fract(water_clock*(.72+.45*abs(sin(UV.y)))+UV.y+phase_offset);
		float burst = 4.*t*(1.-t);
		VERTEX.x += sign(VERTEX.x)*(.49*t+.24*burst+seed*.12);
		VERTEX.y += (.297+.246*seed)*burst-.18;
		VERTEX.z -= (1.39+.53*cos(UV.y))*t;
	}
	position=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz+kivotos_origin;
}
void fragment() {
	vec3 colour = pow(COLOR.rgb,vec3(2.2));
	float mode = UV.x;
	if(alternate) {
		if (distance(COLOR.rgb,yard_hull)<.012) colour=second_hull;
		if (distance(COLOR.rgb,yard_band)<.012) colour=second_band;
	}
	if (abs(mode-4.)<.1) {
		float plank = (local_pos.x+.12)*5.6;
		float resolve = 1.-smoothstep(.016,.087,fwidth(local_pos.x));
		float fine = sin(local_pos.x*154.+sin(local_pos.z*1.77+5.*plank));
		float ink = 1.-smoothstep(.011,.041+fwidth(plank),abs(fract(plank)-.5));
		colour *= 1.+resolve*(.058*sin(61.*floor(plank))+.036*fine - .29*ink);
	}
	if (abs(mode-8.)<.1) {
		vec2 p = local_pos.xz*vec2(5.6,4.7);
		vec2 edge = abs(fract(p)-.5);
		vec2 line = smoothstep(vec2(.432),vec2(.487),edge);
		float mask = 1.-smoothstep(.15,.65,max(fwidth(p.x),fwidth(p.y)));
		colour *= 1.+mask*(.34*max(line.x,line.y)+.104*sin(3.97*floor(p.y)));
	}
	if(abs(mode-7.)<.1){
		colour=wind_rose(colour,local_pos);
	}
	ALBEDO = colour*weather_tint(cloud_cover(position,kivotos_sun,kivotos_time));
	float up = (INV_VIEW_MATRIX*vec4(NORMAL,0.)).y;
	ALBEDO *= mix(vec3(.56,.68,.79),vec3(1.02,.99,.97),smoothstep(-1.,.65,up));
	ROUGHNESS = abs(mode-5.)<.1 || abs(mode-8.)<.1 ? .29 : .56;
	SPECULAR = .32;
	if (abs(mode-7.)<.1) {
		vec3 n=mat3(INV_VIEW_MATRIX)*NORMAL;
		float passing=.68+.32*abs(dot(kivotos_sun,n));
		float fold=.69+.31*cos(1.11*local_pos.z+.39*local_pos.y);
		vec3 transmission=mix(kivotos_key,vec3(.27,.51,1.04),night);
		EMISSION=colour*(transmission*passing*fold*.50+vec3(.067,.069,.096));
	} else if (abs(mode-6.)<.1) {
		EMISSION = mix(vec3(.94,1.,1.12),vec3(.22,.33,.56),night);
	} else if (abs(mode-1.)<.1) {
		EMISSION = colour*(.21+2.55*night);
	} else if (abs(mode-2.)<.1) {
		EMISSION = colour*(.14+3.78*pow(max(0.,sin(water_clock*3.5+phase_offset)),8.));
	} else {
		EMISSION = colour*(.045+.084*night);
	}
	vec3 eye = CAMERA_POSITION_WORLD+kivotos_origin;
	EMISSION += cloud_rays(eye,normalize(position-eye),length(position-eye),kivotos_sun,kivotos_time);
}
