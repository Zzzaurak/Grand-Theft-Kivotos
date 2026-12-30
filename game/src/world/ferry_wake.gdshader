shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;
#include "res://src/world/tidal.gdshaderinc"

// The stern cuts a different curve from the centre of the launch. Use
// positions along that curve for the old foam, not the current boat's yaw.
uniform vec2 radii;
uniform float motion;
uniform float heading;
uniform float beam;
uniform float axis;
uniform float length_from_centre;
uniform float trail;
uniform vec2 atlas_point;
uniform vec3 water_foam : source_color;
uniform vec3 water_light : source_color;
varying vec2 path;
varying vec2 location;
varying float border;

void vertex() {
	float s = mix(-length_from_centre-1.3, length_from_centre+trail,UV.y);
	float astern = max(0.,s-length_from_centre);
	float omega = sign(motion);
	// Four arc-length steps even out the washes on the tighter bends.
	float past = heading;
	float stride = -.25*omega*astern;
	for (int i=0; i<4; i++) {
		vec2 tangent = vec2(-sin(past),cos(past))*radii;
		float turn = radii.x*radii.y/dot(tangent,tangent);
		past += stride/length(vec3(tangent,length_from_centre*turn));
	}
	vec2 v = vec2(cos(past),sin(past));
	vec2 offset = (v - vec2(cos(heading),sin(heading)))*radii;
	vec2 tangent = vec2(-v.y,v.x)*radii;
	vec2 front = normalize(tangent)*omega;
	float curvature = pow(length(tangent),3.)/(radii.x*radii.y);
	float span = (beam+axis+2.87+astern*.39);
	float across = UV.x*2.-1.;
	// A wake cannot be wider on the inside than the turning radius.
	float inside = min(span,curvature*.86);
	border = abs(across);
	across *= across*omega<0. ? inside : span;
	VERTEX.xz = offset-front*min(length_from_centre,s)+across*vec2(front.y,-front.x);
	location = atlas_point+VERTEX.xz;
	vec3 world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float distance_to_eye = distance(world,CAMERA_POSITION_WORLD);
	VERTEX.y = tide(location, water_clock)+.016+.065*smoothstep(6.,70.,distance_to_eye);
	path = vec2(across,s);
}

void fragment() {
	float s = path.y;
	// Distance to the nearer float. The two inner shoulders meet in a
	// cusp under the bridge deck, then split into two long jet traces.
	float a = abs(abs(path.x)-axis);
	float astern = max(0.,s-length_from_centre);
	float run = astern/trail;
	float t = water_clock;
	float v = s/length_from_centre;
	float slip = s - t*abs(motion)*(radii.x+radii.y)*.48;
	vec4 roll = texture(whitecaps,location*.084+vec2(-.009,.011)*t);
	vec4 small = texture(whitecaps,location*.25-vec2(.015,-.026)*t);
	vec4 ink = texture(whitecaps,vec2(path.x*.124,slip*.077));
	vec4 grain = texture(whitecaps,location*vec2(.38,.56)+vec2(-.061,.026)*t);
	float plume = dot(vec3(roll.b,small.b,ink.b),vec3(.43,.18,.39));
	float noise = (plume-.5)*1.29+.24*(small.r-.5);
	// Stem, shoulder, straight side and narrowing transom are matched to
	// the waterline of the loft. The bow has a separate short bow wave.
	float u = min(1.,max(0.,(-v-.315)/.664));
	float half_width = beam*(.927-.21*pow(u,1.4)-.72*pow(u,4.9));
	half_width *= 1.0-.28*smoothstep(.7,.985,v);
	float shoulder = a-half_width;
	float bow = smoothstep(0.,.73,-v);
	float diverge = .298*astern + .55*smoothstep(0.,2.,astern);
	float kite = shoulder-diverge+noise*(.54+1.72*run)+.07*cos(1.84*s-3.53*t);
	float comb = sin(3.7*slip-2.52*shoulder+noise*4.);
	float cusp = sin(1.74*slip+1.93*shoulder+noise*3.82);
	float join = smoothstep(-1.09,-.94,v);
	float chips = band(.47,.48*small.a+.74*ink.a+.32*grain.a+.12*plume,.05);
	float fine = band(.43,.59*grain.a+.33*ink.a+.25*plume,.044);
	float toe = 1.-band(.064+.18*plume+.088*bow,abs(kite-.17),.052);
	toe *= .31+.69*band(.37+.173*run,plume+.097*cusp,.088);
	float lace = 1.-band(.034+.143*small.a,abs(kite-.57-.28*run-.087*comb),.043);
	lace *= band(.46,.56*ink.b+.51*roll.b+.29*small.a+.11*cusp,.11);
	float surf = max(toe,lace);
	surf += .39*chips*(1.-smoothstep(.22,1.32,abs(kite-.51)));
	surf = max(surf,fine*(1.-smoothstep(.27,1.09,abs(kite-.32))));
	// Diverging crescents are broadest in the middle, disappearing into
	// strands of bubbles at either tip. Stagger the two sides of the wash.
	float branch = .5+.5*sin(1.47*slip-.69*kite+.33*path.x+noise*2.4);
	float arm = kite-1.2-.74*branch-.17*comb-.34*run;
	float reach = smoothstep(-.91,-.31,v)*(1.-smoothstep(.03,.94,run));
	float arc = 1.-band(.018+.095*roll.a+.058*branch,abs(arm),.032);
	float arclets = 1.-band(.024+.052*small.a,abs(arm+.21+branch*.16),.038);
	float glint = max(arc,arclets*chips)*smoothstep(.22,.83,branch+.83*ink.a);
	surf = max(surf,reach*glint);
	// Two screw jets separate into broad brushstrokes, with holes through
	// which the city's reflection remains visible all the way to the stern.
	float aft = smoothstep(.79,1.04,v);
	vec2 shear = vec2(slip*.059,path.x*.139)+vec2(-.023,.020)*(roll.rg-.5);
	vec4 streaks = texture(whitecaps,shear);
	float streak = abs(a-beam*(.446+.26*run)-.29*sin(.67*slip+noise*2.91+path.x));
	if (axis>0.) {
		streak = abs(abs(path.x)-axis*(1.-.23*run)+.21*sin(.57*slip+noise*3.1+path.x));
	}
	float fans = aft*(1.-smoothstep(.126,1.06+run*2.06,streak+noise*.38));
	float curved = sin(slip*2.13-.94*a*a/(1.+3.*run)+noise*2.3+1.58*path.x);
	float wash = .47*plume+.34*streaks.b+.19*grain.b+.057*comb+.04*curved;
	float milky = band(.406+run*.26,wash,.035);
	float rim = 1.-band(.016,abs(wash-.324-run*.26),.023);
	float spindrift = band(.46,.45*streaks.a+.39*ink.a+.38*grain.a+.32*small.a+.28*roll.b,.036);
	float bubbles = max(milky,.61*max(rim,.88*fine));
	float traces = aft*(1.-smoothstep(.42,2.66+run,streak));
	float grooves = band(.7,streaks.b*.64+small.r*.26+grain.b*.34,.034);
	bubbles *= 1.-.58*grooves;
	surf = max(surf,bubbles*fans);
	float sheet = aft*(1.-smoothstep(.63,2.79,abs(kite+1.34)));
	float lift = max(surf,max(.72*sheet*chips,.89*traces*spindrift));
	float dark = (1.-smoothstep(-.41,.46,shoulder))*(1.-smoothstep(.88,1.09,v));
	if (axis>0.) {
		float tunnel = (1.-smoothstep(axis,axis+.17,abs(path.x)))*(1.-smoothstep(.75,.93,abs(v)));
		dark = max(dark,tunnel*.68);
	}
	float blush = 1.-smoothstep(.21,1.41+run,abs(kite-.17));
	float filmy = .31*dark+.37*blush+.14*sheet+.45*fans+.15*reach*branch*(1.-smoothstep(.03,.55,abs(arm)));
	float shade = filmy*(.38+.46*plume+.25*streaks.b);
	float edge = (1.-smoothstep(.41,1.,run))*(1.-smoothstep(.843,1.,border));
	vec3 cool = mix(water_light,water_foam,.13+.26*wash);
	vec3 colour = mix(cool,water_light*.108,dark*.91);
	colour = mix(colour,water_foam*1.27,smoothstep(.05,.78,lift));
	ALBEDO = colour;
	ALPHA = min(1.,max(lift,shade))*join*edge;
}
