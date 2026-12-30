shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://src/world/city_light.gdshaderinc"
#include "res://src/world/heaven.gdshaderinc"

// The archive is cut from a single piece. Keep the height gradient in
// stone space, while the planes and the little core move in parallax.
uniform sampler2D field : filter_linear_mipmap, repeat_enable;
varying vec3 stone;
varying vec3 position;
varying vec3 orientation;
varying float loose;

void vertex(){
    position=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz+kivotos_origin;
    stone=position-vec3(229.,30.957,-275.);
    loose=smoothstep(4.43,5.86,length(stone.xz));
    float tip=dot(stone.xz,vec2(.27,-.21))*.73;
    float wind=loose*.174*sin(kivotos_time*.776+tip);
    VERTEX.y+=wind;
    position.y+=wind;
    orientation=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

float split_plane(vec3 coord, vec3 direction, float pitch){
    float face=dot(coord,direction)*pitch;
    float pen=max(.008,.71*fwidth(face));
    float line=1.-smoothstep(.014-pen,.014+pen,abs(fract(face)-.5));
    float side=smoothstep(.19-pen,.21+pen,fract(face));
    return .16*(1.-side)+line*.36;
}

void fragment(){
    vec3 eye=CAMERA_POSITION_WORLD+kivotos_origin;
    vec3 ray=normalize(position-eye);
    vec3 n=normalize(orientation)*(FRONT_FACING?1.:-1.);
    vec3 exit_ray=refract(ray,n,.684);
    float fresnel=pow(1.-min(1.,abs(dot(ray,n))),2.);
    vec3 echo=painted_sky(reflect(ray,n),position,field,1.97);
    float chord=clamp(-dot(stone,exit_ray),.0,8.);
    vec3 heart=stone+exit_ray*chord;
    float pulse=.5+.5*cos(1.79*kivotos_time);
    float radius=length(heart*vec3(1.,.46,1.));
    float glow=exp(-radius*radius*(.69+.12*pulse))*(1.-loose);
    vec3 plane=stone+exit_ray*mix(1.72,.084,loose);
    float vein=split_plane(plane,vec3(.73,.71,-.24),.39);
    vein+=split_plane(plane,vec3(-.56,.32,.48),.46);
    float band=smoothstep(.13,.93,.54+.044*stone.y+.32*n.x);
    float tint=smoothstep(-.91,.99,n.z-.61*n.y);
    vec3 amethyst=mix(vec3(.124,.018,.413),vec3(.432,.052,.74),tint);
    vec3 ice=mix(vec3(.009,.43,.84),vec3(.13,1.15,1.42),band);
    vec3 ink=mix(amethyst,ice,band*.52+fresnel*.35)*(.56+.44*band);
    vec3 dye=COLOR.rgb;
    ink=mix(ink,dye*(.41+1.29*band),.57);
    ink+=mix(vec3(.468,.137,.796),vec3(.142,1.,1.8),tint)*vein;
    ink+=mix(vec3(.68,.14,.91),vec3(.48,1.6,1.97),glow)*glow*(.37+.37*pulse);
    ink+=echo*(.06+fresnel*.59);
    float facet=pow(max(0.,dot(reflect(ray,n),kivotos_sun)),52.);
    ink+=vec3(1.68,1.93,2.05)*facet*(1.-cloud_cover(position,kivotos_sun,kivotos_time).x);
    ink+=dye*vec3(1.46,.58,1.78)*smoothstep(.72,.965,dye.r);
    vec4 air=distance_wash(position,eye);
    ALBEDO=mix(ink*(1.04-.32*kivotos_night),air.rgb,air.a);
    ALBEDO+=cloud_rays(eye,normalize(position-eye),length(position-eye),kivotos_sun,kivotos_time);
}
