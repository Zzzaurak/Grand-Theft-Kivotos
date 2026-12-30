shader_type spatial;
render_mode specular_schlick_ggx;
#include "res://src/world/city_light.gdshaderinc"

varying vec3 local_point;
varying vec3 position;
varying vec3 facing;

void vertex() {
    local_point = VERTEX;
    position = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz+kivotos_origin;
    facing = MODEL_NORMAL_MATRIX*NORMAL;
}

void fragment() {
    // UV.x selects the physical finish on the same indexed paint surface.
    // Project brush marks in carriage space; they cannot slide around a bend.
    vec3 dye = pow(COLOR.rgb,vec3(2.2));
    vec3 n = normalize(facing);
    vec2 uv = vec2(local_point.z+local_point.x*.57, local_point.y+local_point.x*.26);
    float fleck = texture(pigment,uv*.47).r;
    float sunward = max(0.,dot(n,kivotos_sun));
    float up = smoothstep(-.76,.88,n.y);
    vec3 fill = mix(vec3(.35,.51,.78),vec3(1.,.97,.91),up);
    float fresnel = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
    float finish = UV.x;
    vec3 enamel = dye*mix(fill,vec3(1.),.38)*(.964+.084*fleck);
    ALBEDO = enamel*weather_tint(cloud_cover(position,kivotos_sun,kivotos_time));
    EMISSION = enamel*(.047+.082*kivotos_night);
    SPECULAR = .18;
    ROUGHNESS = .56;
    if (finish<.5) {
        float strip = smoothstep(.68,.83,sunward);
        EMISSION += (.046*fresnel+.017*strip)*dye*mix(vec3(.46,.81,1.),vec3(.27,.69,1.),kivotos_night);
    } else if (finish<1.5) {
        // Anodised trim.
        METALLIC = .36;
        ROUGHNESS = .31;
        SPECULAR = .32;
        EMISSION += (.05+.17*fresnel)*dye*vec3(.59,.81,1.);
    } else if (finish<2.5) {
        // Cabin furnishings keep a little diffuse evening light.
        ALBEDO = dye*.8;
        EMISSION = dye*(.17+.44*kivotos_night)*mix(vec3(.71,.88,1.),vec3(1.,.76,.58),kivotos_night);
    } else if (finish<3.5) {
        // Destination matrix, outline lights and handrail locators.
        ALBEDO = dye*.52;
        EMISSION = dye*(.86+1.32*kivotos_night);
    } else {
        // Headlamps.
        ALBEDO = dye*.52;
        EMISSION = dye*(1.61+2.61*kivotos_night);
    }
    vec3 eye = CAMERA_POSITION_WORLD+kivotos_origin;
    EMISSION+=cloud_rays(eye,normalize(position-eye),length(position-eye),kivotos_sun,kivotos_time);
}

void light() {
    DIFFUSE_LIGHT += edge_light(dot(NORMAL,LIGHT),ATTENUATION,ALBEDO)*LIGHT_COLOR/PI;
}
