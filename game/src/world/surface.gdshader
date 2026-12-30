shader_type spatial;
#include "res://src/world/city_light.gdshaderinc"
#include "res://src/world/relief.gdshaderinc"

uniform sampler2D albedo_map : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D roughness_map : repeat_enable, filter_linear_mipmap;
uniform vec4 tint : source_color;
uniform float tile_size;
uniform float reference;
uniform float contrast;
uniform float relief;
uniform float metalness;

uniform sampler2D spill : filter_linear_mipmap, repeat_disable;
varying vec3 street_pos;
varying vec3 street_normal;

void vertex() {
	// The architectural meshes are flat shaded. Select the dominant plane
	// per face so even sloped road sections share phase at their joints.
	vec3 p = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz + kivotos_origin;
	street_pos = p;
	vec3 n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	street_normal = n;
	vec3 u = abs(n.x)>max(abs(n.y),abs(n.z)) ? vec3(0.,0.,-sign(n.x)) : vec3(1.,0.,0.);
	vec3 v = abs(n.y)>max(abs(n.x),abs(n.z)) ? vec3(0.,0.,1.) : vec3(0.,-1.,0.);
	UV = vec2(dot(p,u),dot(p,v)) / tile_size;
	TANGENT = normalize((u - n*dot(n,u)) * MODEL_NORMAL_MATRIX);
	BINORMAL = normalize((-v + n*dot(n,v)) * MODEL_NORMAL_MATRIX);
}

void fragment() {
	// Compare in the encoded space. Keep the district's painted base value
	// while bringing back grain, mortar and weathering from the source map.
	vec3 texel = texture(albedo_map,UV).rgb;
	float detail = dot(texel,vec3(.25,.65,.1)) / reference - 1.;
	float strength = OUTPUT_IS_SRGB ? contrast*.55 : contrast;
	vec3 brush = texture(pigment,UV*.27).rgb-.5;
	float pool = smoothstep(-.2,.26,brush.r+.22*brush.g);
	vec3 wash = mix(vec3(.85,.92,1.04),vec3(1.06,1.02,.96),pool);
	ALBEDO = clamp(COLOR.rgb*tint.rgb*wash*(1.+clamp(detail,-.74,.71)*strength*.73),vec3(0.),vec3(1.));
	// A paint layer of reflected shop light, collected from each real
	// emissive face in Blender. Its scratches stay locked to the paving.
	vec2 st = street_pos.xz/1024.+.5;
	float yard = (1.-smoothstep(13.,29.,street_pos.y))*(1.-smoothstep(.48,.50,max(abs(st.x-.5),abs(st.y-.5))));
	vec4 lantern = texture(spill,st);
	float horizontal = smoothstep(.32,.83,street_normal.y);
	float ground = yard*(.26+.74*horizontal);
	float shadow = (1.-lantern.a)*ground;
	vec3 under = mix(vec3(.30,.49,.91),vec3(.61,.52,1.),kivotos_night);
	ALBEDO *= mix(vec3(1.),under,shadow*1.43);
	vec3 pos = CAMERA_POSITION_WORLD+kivotos_origin;
	vec3 v = normalize(pos-street_pos);
	// The shadow map is sharp in the first 75 m. Beyond that distance
	// give the high roofs a softer, coherent blue cast from the same sun.
	float aerial=ground*smoothstep(41.,99.,length(pos-street_pos))*(1.-kivotos_night);
	if(aerial>.015 && kivotos_sun.y>.04) {
		float shade=projected_shade(street_pos,kivotos_sun);
		ALBEDO*=mix(vec3(1.),vec3(.218,.379,.667),aerial*shade);
	}
	ALBEDO *= district_light(street_pos,street_normal,pos,cloud_cover(street_pos,kivotos_sun,kivotos_time));
	// Filtered secondary leaf shadows close up. The survey follows the
	// planted street trees, not the camera or the position of the player.
	float tree = ground*horizontal*smoothstep(.06,.26,kivotos_sun.y);
	tree *= 1.-smoothstep(174.,322.,length(pos-street_pos));
	if(tree>.001) {
		vec2 crown=street_pos.xz+3.95*kivotos_sun.xz/max(.32,kivotos_sun.y);
		vec2 sway=vec2(.054,.029)*sin(dot(crown,vec2(.26,.36))+kivotos_time*1.52);
		float cover=textureLod(skyline,(crown-sway)/1024.+.5,.0).b;
		vec3 leaf=texture(pigment,(crown-sway)*vec2(.18,.21)).rgb;
		float pinhole=smoothstep(.42,.62,leaf.b*.62+leaf.r*.38);
		float shade=smoothstep(.058,.61,cover)*(1.-pinhole*.69)*tree;
		ALBEDO*=mix(vec3(1.),vec3(.46,.56,.839),shade);
		ALBEDO+=vec3(.102,.056,.011)*pinhole*cover*tree;
	}
	float grazing = pow(1.-min(1.,abs(dot(street_normal,v))),2.);
	vec3 flake = texture(pigment,street_pos.xz*.19).rgb;
	float chalk = (.68+.44*flake.r+.19*flake.g)*(1.-.41*shadow);
	// A glazed aggregate between the stones. The reverse incidence samples
	// the same lamps as the diffuse pool, stretched along the viewing ray.
	vec3 wash_light=lantern.rgb*lantern.rgb;
	if(ground*kivotos_night>.015) {
		vec2 ray=-v.xz/max(.32,v.y);
		vec2 smear=ray*(.0025+.0014*flake.b);
		vec3 ghost=textureLod(spill,st+smear,1.1).rgb;
		vec3 bleed=textureLod(spill,st+1.48*smear,1.4).rgb;
		vec3 reflected=pow(.55*ghost+.45*bleed,vec3(2.15));
		wash_light+=reflected*grazing*(.42+1.71*smoothstep(.26,.67,flake.g));
	}
	vec3 glow=lantern.rgb*(.098+ALBEDO*.32)+wash_light*(.36+ALBEDO*.64);
	EMISSION=ground*kivotos_night*glow*chalk*(.82+.55*grazing);
	EMISSION+=vec3(.013,.028,.064)*horizontal*grazing*(1.-kivotos_night);
	vec4 air=distance_wash(street_pos,pos);
	ALBEDO*=1.-air.a;
	EMISSION=mix(EMISSION,air.rgb,air.a);
	EMISSION+=cloud_rays(pos,normalize(street_pos-pos),length(street_pos-pos),kivotos_sun,kivotos_time);
	NORMAL_MAP = texture(normal_map,UV).rgb;
	NORMAL_MAP_DEPTH = relief;
	ROUGHNESS = mix(.47,.96,texture(roughness_map,UV).r);
	SPECULAR = .29 + metalness*.46;
	METALLIC = metalness;
}


void light(){
	DIFFUSE_LIGHT+=edge_light(dot(NORMAL,LIGHT),ATTENUATION,ALBEDO)*LIGHT_COLOR/PI;
	vec3 h=normalize(LIGHT+VIEW);
	SPECULAR_LIGHT+=LIGHT_COLOR*ATTENUATION*pow(max(dot(NORMAL,h),.0),16.)*(.04+.12*metalness);
}
