shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, fog_disabled, cull_disabled;
#include "res://src/world/tidal.gdshaderinc"
#include "res://src/world/cloudlight.gdshaderinc"
global uniform vec3 kivotos_origin;
global uniform float kivotos_time;

uniform sampler2D mirror_map : filter_linear, repeat_disable;
uniform sampler2D coast : filter_linear_mipmap, repeat_disable;
uniform float mirror_radius;
uniform float mirror_amount;
uniform bool estuary = true;
uniform vec2 atlas_offset;
uniform vec3 water_deep : source_color;
uniform vec3 water_light : source_color;
uniform vec3 water_shallows : source_color;
uniform vec3 water_foam : source_color;
uniform vec3 horizon_light : source_color;
uniform vec3 solar;
uniform vec3 pearl;
uniform float night;
varying vec3 surface;
varying vec2 location;

void vertex() {
	// Keep sub-metre quads under the camera while still closing the horizon.
	// Only the sample positions follow the lens. Noise and height stay anchored.
	vec2 u = VERTEX.xz / 2100.;
	vec2 k = u*u;
	VERTEX.xz = u * (41.0 + k*(285.0 + 1774.0*k*k));
	location = (MODEL_MATRIX*vec4(VERTEX,1.)).xz + atlas_offset;
	VERTEX.y = tide(location,water_clock);
	surface = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

// The caissons use a baked signed distance field. At the three moored ships,
// use the same stations as their 3D hulls, projected onto the undulating tide.
float gunwale(vec2 p, vec2 a, vec2 b) {
	vec2 axis = normalize(b-a);
	return dot(p-a,vec2(-axis.y,axis.x));
}
float mooring(vec2 q, vec2 span) {
	if (abs(q.x)>span.x+12. || abs(q.y)>span.y+12.) return 32.;
	q.y = abs(q.y);
	vec2 a = vec2(-1.,.61)*span;
	vec2 b = vec2(-.94,.88)*span;
	vec2 c = vec2(-.84,1.)*span;
	vec2 d = vec2(.59,1.)*span;
	vec2 e = vec2(.76,.86)*span;
	vec2 f = vec2(.90,.54)*span;
	vec2 g = vec2(.97,.22)*span;
	vec2 h = vec2(1.,.028)*span;
	float stern = max(gunwale(q,a,b),gunwale(q,b,c));
	float bow = max(max(gunwale(q,d,e),gunwale(q,e,f)),max(gunwale(q,f,g),gunwale(q,g,h)));
	return max(max(abs(q.x)-span.x,q.y-span.y),max(stern,bow));
}

float glitter(vec3 light_ray,vec3 plane,vec3 ripple_ray,float edge,float chips,float pen) {
	float az = max(0.,dot(normalize(plane.xz+vec2(.00001)),normalize(light_ray.xz+vec2(.00001))));
	float along = exp(-8.5*pow(abs(plane.y-light_ray.y),2.));
	float trail = pow(az,48.)*along;
	float heart = pow(max(0.,dot(ripple_ray,light_ray)),310.);
	return trail*(.06+chips*2.36+edge*.42+pen*.88)+heart*(.19+2.7*chips)+pow(az,8.)*along*pen*.21;
}

// Flecks of light pool briefly on individual wave facets. The 2.3 m
// pattern drifts with the swell, independent of the camera and screen.
// Integrate the narrower stroke over the pixel to avoid a flashing comb.
float glints(vec2 p, vec2 right, float foreshorten, float pixel, float t) {
	vec2 field=p*.4348;
	vec2 block=floor(field);
	vec3 salt=fract(block.xyx*vec3(.1031,.1030,.0973));
	salt+=dot(salt,salt.yzx+33.33);
	salt=fract((salt.xxy+salt.yzz)*salt.zyx);
	vec2 local=fract(field)-(.284+.436*salt.xy);
	float rhythm=.5+.5*sin(t*1.77+salt.z*45.);
	float tide_shift=sin(t*.871+salt.y*15.);
	local+=vec2(.037*tide_shift,.016*rhythm);
	vec2 q=abs(vec2(dot(local,right),dot(local,vec2(-right.y,right.x))));
	q.y*=max(.167,foreshorten);
	float width=.008+.005*salt.x;
	float footprint=min(.038,max(.0019,pixel*.23));
	float fine=exp2(-pow(q.x/(width+footprint*.43),2.)-pow(q.y/.084,2.));
	float long_edge=exp2(-pow(q.y/(.46*width+footprint*.31),2.)-pow(q.x/.095,2.));
	float flare=exp2(-dot(q,q)*871.);
	float alpha=1.-smoothstep(.173,.244,length(local));
	return (long_edge+.71*fine+.62*flare)*alpha*width/(width+.29*footprint)
		 *smoothstep(.72,.98,rhythm)*smoothstep(.28,.59,salt.y);
}

void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD-surface;
	float distance_to_eye = length(eye);
	eye /= max(.0001,distance_to_eye);
	vec2 p = location;
	float t = water_clock;
	// Wide pools and wind shear break up the three smaller, sloping fields.
	mat2 breeze = mat2(vec2(.925,-.380),vec2(.380,.925));
	vec4 pool = texture(whitecaps,breeze*p*vec2(.0037,.0022)+t*vec2(-.0007,.0019));
	vec2 warped = p + (pool.rg-.5)*1.41;
	vec4 swell = texture(whitecaps,warped*vec2(.012,.018)+t*vec2(.001,-.0062));
	vec4 lapping = texture(whitecaps,breeze*warped*vec2(.027,.042)+t*vec2(-.0032,.011));
	vec4 ripple = texture(whitecaps,warped*vec2(.059,.071)+(swell.rg-.5)*.006+t*vec2(.004,-.014));
	vec4 dust = texture(whitecaps,breeze*p*vec2(.11,.165)+(lapping.rg-.5)*.002+t*vec2(-.011,.02));
	// Band-limit the smaller ripples before they move the reflection. In the
	// far distance a whole wave can occupy less than a pixel.
	float pixel = max(length(dFdy(p)),length(dFdx(p)));
	float marble = 1. - smoothstep(.021,.28,pixel);
	float thin = 1. - smoothstep(.008,.105,pixel);
	vec4 grain = texture(whitecaps,breeze*p*vec2(.27,.56)+vec2(.015,-.031)*t);
	float chop = swell.b*.38+lapping.b*.37+ripple.b*.25;
	float fleck = ripple.a*.58+dust.a*.42;
	float far = smoothstep(35.,220.,distance_to_eye);
	float fade = (1.-.92*far);
	float shallow = 0.;
	float shore = 32.;
	if (estuary) {
		shore = (texture(coast,p/1200.+.5).r-.5)*48.;
		shore = mix(shore,32.,smoothstep(582.,602.,max(abs(p.x),abs(p.y))));
		float white_ship = mooring(p-vec2(-50.,156.),vec2(31.4,6.9));
		float tug = mooring(vec2(abs(p.y)-37.,p.x+166.),vec2(21.82,7.31));
		shore = min(shore,min(white_ship,tug));
		shallow = 1.-smoothstep(.05,12.,shore+pool.b*2.7+(swell.b-.5)*1.4);
	}
	// Each value break gets its own hue, with a broad penumbra and a thinner
	// edge. Slopes and the veil of white ink use independent spatial scales.
	float volume = pool.b*.43+swell.b*.34+lapping.b*.15+ripple.b*.08;
	float sunlight = .28*volume+.29*band(.44,volume,.053)+.26*band(.57,volume,.026)
	               + .14*band(.62,chop,.035);
	vec3 water = mix(water_deep,water_light,sunlight);
	// Calm pools carry broad areas of the city. Wind-scoured bands
	// interrupt them with narrower brush marks and a lighter bottom edge.
	float calm=1.-band(.494,pool.b*.73+swell.b*.27,.082);
	float palette=band(.52,.61*pool.b+.31*swell.b+.08*ripple.b,.057);
	water*=mix(vec3(.823,.922,1.),vec3(1.025,1.066,1.042),palette);
	water = mix(water,water_shallows,shallow*(.51+.28*volume));
	// Cool cover from the quay and a painterly edge where sun reaches the
	// water. The shadow fades through twilight as the key crosses the horizon.
	vec3 world = surface+kivotos_origin;
	vec2 cumulus = estuary ? cloud_cover(world,solar,kivotos_time) : vec2(.0);
	float soft_shade = .0;
	if(estuary) {
		vec2 aimed = p+solar.xz*(8.5/max(.36,solar.y));
		float shadow = texture(coast,aimed/1200.+.5).r;
		soft_shade = (1.-smoothstep(.43,.56,shadow+.015*chop))*smoothstep(.08,.41,solar.y);
		soft_shade *= 1.-smoothstep(562.,600.,max(abs(p.x),abs(p.y)));
	}
	water *= mix(vec3(1.),vec3(.46,.71,.87),soft_shade);
	water *= mix(vec3(1.),vec3(.48,.60,.78),cumulus.x)+cumulus.y*vec3(.36,.31,.14);
	float edge = band(.74,chop+.09*dust.b,.034);
	water += water_light*edge*.18*fade;
	water *= 1.0-.18*(1.-band(.24,volume,.047));
	// Mirrored camera has the opposite Y basis. Perturb its rays in world
	// space before projecting, so that a rolled camera rolls the water too.
	vec2 slope = (swell.rg-.5)*.68 + transpose(breeze)*(lapping.rg-.5)*(.21+.43*marble)
			   + (ripple.rg-.5)*.48*marble + transpose(breeze)*(dust.rg-.5)*.21*thin;
	slope += (grain.rg-.5)*(.114*thin*(1.-smoothstep(1.,8.,distance_to_eye)));
	slope *= (.118+.028*(pool.b-.5))*(.38+.62/(1.+pixel*1.65));
	slope *= 1.-.408*calm;
	vec3 planar_ray = reflect(-eye,vec3(0,1,0));
	vec3 reflected = reflect(-eye, normalize(vec3(slope.x,1.,slope.y)));
	vec3 dv = mat3(VIEW_MATRIX)*((reflected-planar_ray)*vec3(1.,-1.,1.));
	vec2 lens = (SCREEN_UV-.5)*vec2(1.,-1.);
	vec2 distortion = (dv.xy*vec2(PROJECTION_MATRIX[0][0],PROJECTION_MATRIX[1][1])*.5+lens*dv.z);
	// As the lens skims a crest, confine the high-frequency component to a
	// fraction of the view. This shields the reflection from subpixel waves.
	distortion *= (1.-.54*far)*smoothstep(.055,1.17,distance_to_eye);
	distortion *= .76+.24*smoothstep(.17,1.36,eye.y*distance_to_eye);
	distortion = clamp(distortion,vec2(-.074),vec2(.074));
	vec2 uv = vec2(.5)+(lens+distortion)*mirror_radius;
	vec2 brush = mat3(VIEW_MATRIX)[1].xy;
	float grazing = 1.-clamp(eye.y,0.,1.);
	float fresnel = .144+.49*grazing*grazing+.155*grazing+.057*calm;
	vec3 veil = mix(water,horizon_light,.20*grazing);
	vec3 mirror = veil;
	if (mirror_amount>0.) {
		vec3 daub = texture(mirror_map,uv).rgb;
		float spread = clamp(length(fwidth(distortion)),.0,.016);
		vec2 smear = brush * (.001+abs(chop-.47)*.009+night*.005+spread*.52);
		vec3 bleed = texture(mirror_map,uv+smear).rgb + texture(mirror_map,uv-smear).rgb;
		vec3 image = mix(daub,.5*bleed,.34+.12*night+spread*15.);
		float luma = dot(image,vec3(.26,.61,.13));
		image = mix(vec3(luma),image,1.12);
		// Twilight lamps stretch into short tiles of coloured light.
		vec3 lamps = max(bleed*.5-vec3(.28),vec3(0.0));
		image += lamps*night*(.62+.71*edge);
		mirror = mix(veil,image * vec3(.87,.94,1.03),mirror_amount);
	}
	water = mix(water,mirror,fresnel*(1.-shallow*.10)*(1.-soft_shade*.08));
	water *= mix(vec3(.51,.63,.88),vec3(1.),smoothstep(.01,3.39,shore));
	float nib = band(.63,.68*grain.a+.52*dust.a+.16*chop,.035)*thin;
	float etching = (1.-band(.037,abs(lapping.b-.54),.02))*ripple.a;
	water += water_foam*(nib*.17+etching*.21)*fade;
	// Flecks of complementary light below the darker façades.
	float reflected_value = dot(mirror,vec3(.28,.62,.10));
	water += water_light*(band(.61,chop+.14*fleck,.043)-.5)*.11*fade;
	float scatter = band(.68,.49*chop+.51*ripple.a+.19*dust.a,.021);
	water += water_foam*scatter*.38*(.24+.76*fade);
	water += mirror*scatter*min(1.0,reflected_value);

	// A narrow trail of sun glitter sits on a broad field of broken specular
	// strokes. Light stays attached to the celestial disk, not the viewport.
	float mote = ripple.a*.44+dust.a*.44+.12*swell.a;
	float flash = band(.62,mote+.49*ripple.b,.04);
	// The two distinct lobes fade independently; interpolating opposite
	// reflection vectors in twilight would cause a sudden reversal.
	float sun = glitter(solar,planar_ray,reflected,edge,flash,scatter)*smoothstep(-.146,.025,solar.y);
	float moon = glitter(-solar,planar_ray,reflected,edge,flash,scatter)*(1.-smoothstep(-.21,-.012,solar.y));
	vec3 gold = mix(vec3(1.5,.73,.24),pearl,smoothstep(.045,.52,solar.y));
	sun *= 1.-.84*cumulus.x;
	water += (gold*sun+vec3(.21,.29,.54)*moon)*(1.-soft_shade*.69)*(.58+.42*fade);
	if(distance_to_eye<83. && pixel<.24) {
		vec2 right=normalize(eye.zx*vec2(1.,-1.)+vec2(.0001));
		float star=glints(p,right,eye.y,pixel,t);
		float air=1.-smoothstep(31.,82.,distance_to_eye);
		float reach=air*(1.-smoothstep(.085,.235,pixel))*(1.-soft_shade*.88);
		float spark=smoothstep(.088,.32,sun+moon+reflected_value*.37);
		vec3 amber=mix(vec3(1.,.62,.175),vec3(.76,1.,1.24),smoothstep(.07,.51,solar.y));
		vec3 opal=mix(amber,vec3(.18,.628,1.71),night);
		water+=opal*star*reach*(.27+3.91*spark);
	}

	if (estuary) {
		float wash = shore + (chop-.5)*1.43 + (pool.b-.5)*1.67;
		float beach = 1.-smoothstep(0.,3.85,shore);
		float crest = .87+.58*sin(t*1.44+swell.b*3.+pool.r*20.);
		float lace = 1.-band(.12+ripple.a*.15,abs(wash-crest),.062);
		float salt = band(.64,(ripple.a+dust.a)*.58+.21*lapping.b,.045)*beach;
		float secondary = 1.-band(.043+.08*fleck,abs(wash-crest-1.29),.06);
		float froth = max(max(lace*beach,salt),1.-band(.17,shore,.09));
		froth = max(froth,secondary*beach*band(.43,swell.b,.14));
		froth *= smoothstep(-1.5,-.13,shore);
		water = mix(water,water_foam,froth*(.94-.25*far));
	}
	float air = smoothstep(232.,1260.,distance_to_eye);
	ALBEDO = mix(max(water,vec3(.0)),horizon_light,air*.85);
	EMISSION = ALBEDO*vec3(.52,.65,.78);
	if(estuary) EMISSION+=cloud_rays(CAMERA_POSITION_WORLD+kivotos_origin,-eye,distance_to_eye,solar,kivotos_time);
}

// Keep painted hues in the penumbra, but let moving vessels and bridges
// cast real contact shadows on the water.
void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		float cover = mix(ATTENUATION,smoothstep(.21,.61,ATTENUATION),.39);
		DIFFUSE_LIGHT += ALBEDO * vec3(.48,.35,.22)*cover;
	}
}
