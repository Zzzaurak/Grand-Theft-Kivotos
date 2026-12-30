shader_type sky;
render_mode disable_fog;
#include "res://src/world/cloudlight.gdshaderinc"

// Colours arrive in scene-linear space. CC0 panoramas supply the high, translucent
// cirrus and the Milky Way only. The lower cumulus has its own sculpted relief.
uniform sampler2D first_sky : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D next_sky : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D cumulus : filter_linear_mipmap, repeat_enable;
uniform sampler2D weather : filter_linear_mipmap, repeat_enable;
uniform vec3 horizon;
uniform vec3 middle;
uniform vec3 zenith;
uniform vec3 key_light;
uniform vec3 cloud_lit;
uniform vec3 cloud_dark;
uniform vec3 sun;
uniform vec3 bay_origin;
uniform vec3 sanctum;
uniform float cloud_gain;
uniform float phase;
uniform float night;
uniform float wind;
uniform bool fine_brush;

vec3 shell(vec3 eye, vec3 ray, float radius) {
	vec3 o = eye/radius;
	float b = dot(o,ray);
	return o+ray*(sqrt(max(.0,1.-dot(o,o)+b*b))-b);
}

float gaussian(float r) {
	return exp2(-r*r);
}

float line_aa(float d, float radius, float pixel) {
	float extent = max(radius,pixel*.5);
	return (1.-smoothstep(extent-pixel*.5,extent+pixel*.5,abs(d)))*min(1.,radius/extent);
}

// Project the vector to the current sun onto the local east/up/depth
// axes of a cloud tower. Test three distances along it; distant folds
// cast a softer shadow than the overhang immediately above a roll.
float shelf_light(vec2 uv, float front, vec3 source, float level) {
	vec2 step_uv = source.xy*vec2(1./360.,-1./67.5);
	float shade = .0;
	float travel = .86;
	for(int i=0; i<3; i++){
		float height = textureLod(loft,uv+step_uv*travel,max(level-1.,.4+float(i)*.82)).r;
		float reach = (height-front)*33.-travel*source.z;
		float stop = smoothstep(-.21*travel,.54*travel+.11,reach);
		shade = max(shade,stop*(.95-.165*float(i)));
		travel *= 2.68;
	}
	return 1.-shade;
}

// Broad cool planes, a milky half-tone, then two progressively narrower
// accents. Only the last, warm edge goes above diffuse white in full sun.
vec3 cloud_paint(float value, float height, float veil, float pearl) {
	float noon = smoothstep(.09,.60,sun.y);
	vec3 blue = cloud_dark*mix(vec3(.67,.59,.94),vec3(.66,.56,.89),noon);
	blue += vec3(.071,.005,.098)*noon;
	vec3 bounced = cloud_dark*vec3(.92,1.015,1.07) + horizon*.043*noon;
	vec3 porcelain = mix(cloud_dark,cloud_lit,.335);
	porcelain *= mix(vec3(1.),vec3(1.012,1.033,1.092),noon);
	vec3 warm = cloud_lit*cloud_gain*mix(vec3(1.),vec3(1.074,1.,.944),noon);
	vec3 c = mix(blue,bounced,.20+.58*smoothstep(-.19,-.044,value)+.21*height);
	c = mix(c,porcelain,.84*smoothstep(.01,.094,value));
	c = mix(c,cloud_lit*.86,.64*smoothstep(.172,.245,value));
	c = mix(c,warm,.71*smoothstep(.337,.434,value));
	c = mix(c,warm*1.22,.66*smoothstep(.57,.73,value));
	// A transparent wash runs across adjacent shapes. Reserve the
	// opaque, warmer brush for the sunward edge of a crown.
	vec3 watercolour = mix(blue,warm,smoothstep(-.23,.79,value+.055*height));
	c = mix(c,watercolour,.22+.11*night);
	c += warm*(.13*veil+.285*pearl);
	return c;
}

vec4 billows(vec3 dir, float influence, float sweep, float shift, float stretch, float pixel, bool near_field) {
	float longitude = atan(dir.z,dir.x+.0000001)/TAU;
	float latitude = asin(clamp(dir.y,-1.,1.));
	vec2 uv = vec2(longitude + shift - sweep, (1.047198-latitude*stretch)*.848826);
	float level = max(.0,log2(pixel*1270.));
	if(uv.y<-.02 || uv.y>1.02) return vec4(.0);
	vec2 flow = textureLod(weather,uv*vec2(6.,1.)-wind*vec2(.0015,.00047),level).rg-.5;
	uv += flow*vec2(.00275,.0122);
	float brush = flow.y;
	float dry = .0;
	if(fine_brush && near_field) {
		vec2 wisps = textureLod(weather,uv*vec2(47.,8.)+wind*vec2(.00058,.0011),level+2.).rg-.5;
		uv += wisps*vec2(.00079,.0035);
		brush += wisps.x*.61;
		// A brush catches the raised lip and skips in the cooler hollows.
		// Sample in advected ink space so fine broken accents stay attached.
		vec2 canvas = uv*vec2(116.,19.)+wisps*.047;
		vec2 grain = textureLod(weather,canvas,level+3.65).rb-.5;
		dry = dot(grain,vec2(.61,.66));
		uv += vec2(grain.x*.00024,grain.y*.00111);
	}
	uv.y = clamp(uv.y,.005,.995);
	vec4 body = textureLod(cumulus,uv,level);
	if(body.r<.018) return vec4(.0);
	vec2 n = body.gb*2.-1.;
	vec3 right = normalize(vec3(-dir.z,.00001,dir.x));
	vec3 up = cross(right,dir);
	// At the handoff the rim cools first. Keep a little light from the
	// zenith while the last warm horizon gives way to moonlight.
	vec3 lamp = sun*influence;
	lamp.y += .34*(1.-influence*influence);
	vec3 source = vec3(dot(right,lamp),dot(up,lamp),-dot(dir,lamp));
	vec3 normal = vec3(n,sqrt(max(.0,1.-dot(n,n))));
	float incident = dot(normal,source);
	float back = -source.z;
	float glint = pow(max(.0,back),6.);
	vec4 form = textureLod(loft,uv,max(.0,level-1.));
	float sunlit = .73;
	if(near_field && fine_brush) sunlit=shelf_light(uv,form.r,source,level);
	float height = smoothstep(.023,.52,latitude*stretch);
	float edge = 1.-.57*form.g-.43*form.b;
	float twilight = (1.-smoothstep(.11,.5,abs(sun.y)))*smoothstep(-.35,-.07,sun.y);
	float bounce = body.a-.50;
	float crown = form.a-.50;
	float rim = smoothstep(.18,.57,edge)*smoothstep(-.43,.37,incident+glint);
	rim *= .64+.36*smoothstep(.07,.49,form.g);
	float scoop = smoothstep(.16,.43,bounce)*smoothstep(-.31,.51,incident+.49*glint);
	float value = incident*.32 + bounce*.456 + .15*crown + .063*normal.y;
	value += .113+.198*height+.18*(sunlit-.52)+brush*.113+dry*.119;
	value += .098*back - max(.0,-back)*(.14+.194*twilight);
	value += .31*rim+.125*edge+.015*glint;
	value -= .07*night+.022*(1.-height)*smoothstep(.21,.68,sun.y);
	vec3 c = cloud_paint(value,height,scoop,rim);
	float veil = 1.-smoothstep(.40,.92,form.b);
	vec3 violet = mix(cloud_dark*.88,cloud_lit*.69,smoothstep(-.18,.78,value));
	c = mix(c,violet,night*.53);
	c += cloud_lit*(.07*height+.04)*smoothstep(.2,.56,value)*sunlit;
	c += cloud_lit*glint*veil*.24;
	float bevel = 1.-smoothstep(.008,.048,abs(value-.247));
	float ink = smoothstep(-.01,.23,dry+brush*.16);
	c += cloud_lit*ink*bevel*(.121+.111*glint)*(1.-.58*night);
	c *= .91+.194*body.a+brush*.084+dry*.072;
	c += key_light*glint*(.23*scoop+.81*rim+.017);
	float density = smoothstep(.025,.24,latitude);
	vec3 haze = mix(horizon,cloud_dark,.48);
	c = mix(haze,c,(.40+.60*density)*(near_field?1.:.61));
	return vec4(c,smoothstep(.04,.94,body.r)*(.47+.53*smoothstep(.105,.635,form.b)));
}

vec3 hash(vec3 p) {
	p = fract(p*vec3(.1031,.1030,.0973));
	p += dot(p,p.zxy+33.33);
	return fract((p.xxy+p.yxx)*p.zyx);
}

// Tiny stars fade within their Voronoi cells, not abruptly at seams.
vec3 star_field(vec3 ray, float pixel) {
	vec3 p = ray*103.;
	vec3 rand = hash(floor(p));
	vec3 offset = fract(p) - (.29+.42*rand);
	float r = length(offset);
	float k = smoothstep(.826,.998,rand.y);
	float width = max(.058,pixel*71.);
	float flux = k*(.85+.15*sin(wind*1.53+rand.z*137.));
	float star = (gaussian(r/width)+.19*gaussian(r/(width*1.62)))*min(1.,.007/(width*width));
	if(rand.y>.975) {
		vec3 side = normalize(vec3(-ray.z,.00001,ray.x));
		float dx=dot(side,offset), dy=dot(cross(ray,side),offset);
		float glint = gaussian(dot(offset,ray)/.1);
		float flare = gaussian(dx/.032)*gaussian(dy/.22) + gaussian(dy/.032)*gaussian(dx/.18);
		star += .52*gaussian(r/.13) + .95*glint*flare;
	}
	return flux*star*mix(vec3(.34,.57,1.),vec3(1.,.92,.88),rand.x)*(1.-smoothstep(.23,.287,r));
}

vec3 celestial_bead(vec2 p, float pixel) {
	float radius = length(p);
	float gleam = line_aa(radius,.0023,pixel)*3. + line_aa(radius-.012,.00061,pixel)*.72;
	float sparks = gaussian(p.x/.0012)*gaussian(p.y/.015) + gaussian(p.y/.0014)*gaussian(p.x/.011);
	return vec3(.84,.98,1.5)*(gleam+sparks*1.3+gaussian(radius/.016)*.23);
}

// Each family is a horizontal annulus concentric with the distant Sanctum.
// Solve projected distance directly; no division by ray.y at the horizon.
vec3 orrery(vec3 ray, vec3 eye, float pixel) {
	float level = max(1.,2060.-eye.y);
	vec2 p = ray.xz+(eye.xz-sanctum.xz)/level*ray.y;
	float angle = atan(p.y,p.x+.000001)/TAU;
	float r = length(p);
	float d = (r-(5960./level)*ray.y)/3.06;
	float inner = (r-(3440./level)*ray.y)/1.96;
	float outer = (r-(8410./level)*ray.y)/4.20;
	float apex = (r-(1570./level)*ray.y)/1.26;
	float season = angle+wind*.000087;
	float missing = abs(fract(season*12.)-.5);
	float stroke = line_aa(d,.00192,pixel);
	stroke += .52*line_aa(d+.006,.00071,pixel);
	stroke += .43*line_aa(d-.005,.00058,pixel);
	stroke += .56*line_aa(d+.016,.00123,pixel)*smoothstep(.09,.10,missing);
	float arcs = smoothstep(.11,.12,abs(fract((angle-wind*.000075)*7.)-.5));
	stroke += line_aa(inner,.00163,pixel)*(.59+.46*arcs);
	stroke += .54*line_aa(inner-.009,.00062,pixel)*arcs;
	stroke += .78*line_aa(outer,.0011,pixel);
	stroke += .65*line_aa(apex,.0014,pixel)+.34*line_aa(apex+.017,.00058,pixel);
	stroke += .62*line_aa(d+.008,.009,pixel)*line_aa(missing,.007,pixel*2.);
	float aura = .17*gaussian(d/.008)+.06*gaussian(d/.041)+.08*gaussian(inner/.008);
	vec3 enamel = mix(vec3(.62,.99,1.42),vec3(.075,.59,1.2),night);
	vec3 result=(stroke+aura)*enamel*mix(.99,1.14,night);
	if(fine_brush) {
		vec2 bead=vec2((fract(season*12.+.5)-.5)*.46,d);
		result += celestial_bead(bead,pixel);
		result += celestial_bead(vec2((fract((angle-wind*.000075)*7.+.5)-.5)*.83,inner),pixel)*.8;
		result += .64*celestial_bead(vec2((fract((angle+wind*.00021)*5.)-.5)*.74,apex),pixel);
		float trace = (r-(879./level)*ray.y)/1.09;
		result += enamel*line_aa(trace,.00065,pixel)*.39;
	}
	return result;
}

float shafts(vec3 dir, float dot_sun) {
	vec3 side = normalize(vec3(-sun.z,.0,sun.x));
	vec3 relative = dir-sun;
	float bearing = atan(dot(cross(sun,side),relative),dot(side,relative)+.000001);
	vec2 flow = textureLod(weather,vec2(bearing/TAU+.53,wind*.00054),2.5).rg;
	float broad = smoothstep(.37,.66,flow.r);
	float pen = textureLod(weather,vec2(wind*.00068,bearing/TAU),2.1).b;
	pen = smoothstep(.47,.69,pen);
	float cone = max(.0,dot_sun);
	return (.61*broad+.39*pen)*smoothstep(.58,.95,cone)*smoothstep(.045,.13,length(relative));
}

// Intersect the lower hull first, then the denser, higher slices. Their
// parallax is strongest in oblique views and in the water. The thin sunlit
// edge and the broad blue bounce follow the same billow as the view turns.
vec4 low_cumulus(vec3 eye, vec3 ray, float pixel) {
	if(ray.y<=.27) return vec4(.0);
	vec2 slope = trade_slope(ray);
	vec2 uv = trade_uv(eye,slope,wind);
	float level = max(.0,log2(pixel*(cloud_base-eye.y)*.80/(ray.y*ray.y)));
	vec2 ds = slope/TRADE_PERIOD;
	vec4 base = textureLod(cloud_deck,uv,level);
	vec4 neck = textureLod(cloud_deck,uv+18.*ds,level);
	vec4 peak = textureLod(cloud_deck,uv+54.*ds,level);
	float flank = smoothstep(.125,.31,neck.g);
	float top = smoothstep(.39,.56,peak.g);
	float mass = max(base.r,max(flank,top));
	if(mass<.015) return vec4(.0);
	vec4 foot = textureLod(cloud_deck,uv-13.*ds,level);
	vec4 broad = textureLod(cloud_deck,uv,max(4.,level));
	vec2 upwind = sun.xz-slope*sun.y;
	upwind *= inversesqrt(.031+dot(upwind,upwind));
	float neighbour = textureLod(cloud_deck,uv+.0071*upwind,level+1.).g;
	float plane = clamp((base.g-neighbour)*2.3,-.5,.5);
	float lip = clamp(mass*(1.-.82*base.r-.18*broad.r),.0,1.);
	float turn = mix(peak.b,neck.b,flank);
	turn = mix(turn,base.b,base.r)-.5;
	float under = mix(base.g,foot.g,.33*smoothstep(.29,.5,foot.g));
	float shelf = (base.g-broad.g)*2.3;
	float drag = textureLod(weather,uv*vec2(12.,18.)+base.gb*.018,level+2.31).b-.5;
	float fill = .429-.402*under+.51*turn+.061*(1.-broad.r);
	fill += .167*lip+.112*top*(1.-flank)+.293*plane+.139*shelf+.112*drag;
	float forward = pow(max(.0,dot(ray,sun)),8.);
	float day = smoothstep(-.05,.18,sun.y);
	float edge = smoothstep(.28,.97,lip+.29*turn+.09*top+.136*drag);
	vec3 body = cloud_paint(fill-.16,1.-smoothstep(.1,.98,under),.14*max(.0,shelf),edge*.72);
	vec3 sea_light = mix(cloud_dark,cloud_lit,.28+.31*turn);
	body = mix(body,sea_light,.14*day*(1.-edge));
	body = mix(body,cloud_dark,.21*night);
	body *= .93+.09*turn+.09*(1.-under)+.05*drag;
	body += cloud_lit*cloud_gain*forward*.74*edge*(1.-.71*night);
	body += key_light*day*(.058+.36*edge)*forward;
	float opacity = smoothstep(.27,.615,ray.y)*smoothstep(.12,.91,mass);
	float thick = smoothstep(.18,.62,under+.21*flank+.08*top);
	opacity *= mix(.55-.31*night,1.,thick);
	opacity *= .45+.55*max(day,mix(.21,1.,pow(max(.0,dot(ray,-sun)),36.)));
	return vec4(body,opacity);
}

// High, wind-combed ice: only a few dry strokes inside a much broader
// pale wash. Azimuth repeats at the back seam and fades out at the pole.
float feather(vec3 p,float pixel) {
	float h = p.y;
	if(h<=.095 || h>=.91) return 0.;
	float a = atan(p.z,p.x+.000001)/TAU;
	float layer = smoothstep(.095,.46,h)*(1.-smoothstep(.57,.91,h));
	float level = max(.0,log2(pixel*1430.));
	vec2 paper = vec2(a*3.-wind*.00043,asin(h)*1.06);
	vec4 plume = textureLod(weather,paper+vec2(.007,.146),level+.52);
	vec2 axis = paper*vec2(1.,2.6);
	axis.y += .063*plume.r+.14*sin(TAU*paper.x)+.06*cos(TAU*(paper.x*2.+.34));
	float bristles = textureLod(weather,axis,level+1.).b;
	float wisps = smoothstep(.593,.754,plume.a+.18*(plume.g-.48));
	float dust = .08 + .27*bristles+.55*smoothstep(.59,.74,bristles);
	return layer*wisps*dust;
}

vec3 gradient(vec3 dir) {
	float h = max(0.,dir.y);
	vec3 c = mix(horizon,middle,smoothstep(.0,.24,h));
	return mix(c,zenith,smoothstep(.12,.85,h));
}

vec3 paint(vec3 dir, vec3 eye, vec2 coords, float pixel) {
	float h = max(.0,dir.y);
	float rising = smoothstep(-.10,.04,sun.y);
	float twilight = smoothstep(-.28,.0,sun.y)*(1.-smoothstep(.08,.43,sun.y));
	float light = smoothstep(-.20,-.035,sun.y)*2.-1.;
	float solar_dot = max(.0,dot(dir,sun));
	float solar_r = length(dir-sun);
	float lunar_r = length(dir+sun);
	vec3 sky_ink = gradient(dir);
	vec3 shell_point = shell(eye,dir,14600.);
	vec2 projected = shell_point.xz/(.19+max(.0,shell_point.y));
	vec2 wind_uv = mat2(vec2(.8,.6),vec2(-.6,.8))*projected*.38 - wind*vec2(.00062,.00036)+vec2(.23,.18);
	vec4 flow = texture(weather,wind_uv);
	vec2 moving = coords+vec2(wind*.000056,0.);
	vec3 photo = mix(textureLod(first_sky,moving,.4).rgb,textureLod(next_sky,moving,.4).rgb,phase);
	float day_veil = smoothstep(.43,.9,photo.r)*(.014+.035*twilight);
	float stars_visible = smoothstep(.70,.99,night)*smoothstep(.0,.4,h);
	float galaxy = gaussian((dot(dir,normalize(vec3(.54,-.16,.41)))+flow.r*.22-.105)*6.);
	sky_ink += photo*stars_visible*.052;
	sky_ink += galaxy*stars_visible*vec3(.042,.052,.139)*(.08+flow.a*.97);
	sky_ink += cloud_lit*(1.-night)*day_veil;
	float drybrush = smoothstep(.54,.91,flow.b)*.013*smoothstep(.095,.55,h);
	if(fine_brush) drybrush += feather(shell_point,pixel)*.225;
	sky_ink = mix(sky_ink,cloud_lit*cloud_gain,drybrush*(1.-.71*night));
	// Orange and lilac meet in the middle of a long, warm horizon.
	sky_ink += vec3(1.,.31,.038)*twilight*pow(solar_dot,6.)*.87;
	sky_ink *= mix(1., .68+.32*solar_dot, twilight);
	if(stars_visible>.0) {
		sky_ink += star_field(dir,pixel)*stars_visible;
	}
	if(dir.y>.025) {
		sky_ink += orrery(dir,eye,pixel)*smoothstep(.025,.15,h);
	}
	float moonlight = smoothstep(-.01,.13,-sun.y);
	vec4 lower = low_cumulus(eye,dir,pixel);
	float sunspot = 1.-smoothstep(.015-pixel*.5,.015+pixel*.5,solar_r);
	float moonspot = 1.-smoothstep(.022-pixel*.5,.022+pixel*.5,lunar_r);
	vec2 lunar_plane = vec2(dot(dir,normalize(vec3(-sun.z,0.,sun.x))),dot(dir,normalize(cross(sun,vec3(-sun.z,0.,sun.x)))));
	vec2 maria = textureLod(weather,lunar_plane*8.+.31,.85).rg;
	float mountain = smoothstep(.32,.52,maria.r*.42+maria.g*.58);
	sky_ink += (key_light+vec3(.29,.25,.15))*rising*(sunspot*smoothstep(-.02,.0,dir.y)*8.*(1.-smoothstep(.21,.69,lower.a))+gaussian(solar_r/.053)*1.28);
	sky_ink += vec3(.68,.88,1.)*moonlight*(moonspot*smoothstep(-.023,.0,dir.y)*(.21+mountain*1.03)+gaussian(lunar_r/.059)*.24);
	if(dir.y<.94) {
		vec4 far_layer = billows(shell_point,light,wind*.000024,.247,2.37,pixel*2.37,false);
		float mist = smoothstep(-.019,.089,dir.y);
		sky_ink = mix(sky_ink,far_layer.rgb,far_layer.a*mist*.88);
		vec4 field = billows(shell(eye,dir,RIDGE_RADIUS),light,wind*RIDGE_DRIFT,.0,1.,pixel,true);
		float cap = 1.-smoothstep(.70,.94,h);
		sky_ink = mix(sky_ink,field.rgb,field.a*mist*cap);
	}
	// The disk burns into gauze, never through the dense underside.
	sky_ink = mix(sky_ink,lower.rgb,lower.a);
	float forward_scatter = gaussian(solar_r/.38)*.273+gaussian(solar_r/.105)*.72;
	if(fine_brush && solar_dot>.58) {
		forward_scatter += shafts(dir, solar_dot)*(.045+.44*twilight)*smoothstep(-.08,.02,dir.y);
	}
	sky_ink += key_light*forward_scatter*rising*(1.-.87*lower.a)*.85;
	float lining = lower.a*(1.-lower.a);
	sky_ink += key_light*rising*lining*gaussian(solar_r/.39)*2.34;
	sky_ink += cloud_rays(eye,dir,2200.,sun,wind)*(.99-.65*lower.a);
	sky_ink += vec3(.15,.36,1.) * gaussian(lunar_r/.25) * .14 * moonlight;
	return max(vec3(.0001),sky_ink);
}

void sky() {
	if(AT_CUBEMAP_PASS) {
		// A soft analytic sky for the roughness lobes. Keep direct discs and
		// small stars out of the low-res reflection map to prevent fireflies.
		COLOR = gradient(EYEDIR)+key_light*pow(max(.0,dot(EYEDIR,sun)),9.)*.37;
	} else {
		float pixel = max(.00004,length(fwidth(EYEDIR))*.57);
		COLOR = paint(EYEDIR,POSITION+bay_origin,SKY_COORDS,pixel);
	}
}
