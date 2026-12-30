#include "res://src/world/cloudlight.gdshaderinc"

global uniform vec3 kivotos_origin;
global uniform vec3 kivotos_sun;
global uniform vec3 kivotos_horizon;
global uniform vec3 kivotos_zenith;
global uniform vec3 kivotos_key;
global uniform float kivotos_time;
global uniform float kivotos_night;
global uniform float kivotos_hour;
uniform sampler2D pigment : filter_linear_mipmap_anisotropic, repeat_enable;

// The pigment coordinates are attached to the geometry. Project on the most
// nearly parallel wall, preserving consistent scale even on rotated piers.
vec2 stone_uv(vec3 position,vec3 face) {
    if(abs(face.y)>.74) return position.xz;
    vec2 side=normalize(vec2(face.z+.0001,-face.x));
    return vec2(dot(side,position.xz),position.y);
}

float house_hash(vec2 cell) {
    vec3 a=fract(vec3(cell.xyx)*vec3(.1031,.1030,.0973));
    a+=dot(a,a.yzx+33.33);
    return fract((a.x+a.y)*a.z);
}

// Soft, two-value colour separations on the lit side with cool penumbrae.
// This lighting is evaluated *after* shadow maps, not on a screenshot.
vec3 edge_light(float cosine,float shadow,vec3 rgb) {
    float art=smoothstep(-.022,.128,cosine);
    float cut=smoothstep(.23,.57,shadow);
    float rim=4.*cut*(1.-cut);
    vec3 pool=mix(vec3(.32,.51,.85),vec3(.67,.58,1.),kivotos_night);
    vec3 penumbra=mix(pool,vec3(1.06,1.01,.96),mix(shadow,cut,.38));
    penumbra+=rim*vec3(.33,.16,.12);
    // Godot applies the diffuse albedo once more after light(). Preserve
    // colour in the sunlit asphalt instead of multiplying the paint twice.
    vec3 reflectance=mix(vec3(.92),sqrt(max(rgb,vec3(0.))),.32);
    return reflectance*penumbra*(art*.44+max(.0,cosine)*.56)*mix(shadow,cut,.35);
}

// Atmosphere is denser between low-lying roofs. Looking out to sea into
// the light carries a peach veil, looking back keeps the cobalt blues.
vec4 distance_wash(vec3 p,vec3 eye) {
    vec3 d=p-eye;
    float r=max(length(d),.01);
    float low=1.-smoothstep(7.,81.,p.y);
    float haze=smoothstep(36.,410.,r)*(.34+.20*low)+smoothstep(260.,980.,r)*.20;
    float near_sun=max(0.,dot(d/r,kivotos_sun));
    float rim=near_sun*near_sun*near_sun;
    float evening=1.-smoothstep(.04,.41,abs(kivotos_sun.y));
    vec3 azure=mix(vec3(.122,.323,.65),vec3(.237,.151,.456),evening);
    vec3 rose=mix(kivotos_horizon,kivotos_key,.36);
    vec3 mist=mix(azure,rose,.15+rim*.64);
    mist=mix(mist,vec3(.042,.072,.212),kivotos_night);
    float landmark=1.-smoothstep(12.,35.,length(p.xz-vec2(64.,-360.)));
    float weight=mix(.315,.695,kivotos_night)*(1.-.69*landmark);
    return vec4(mist,haze*weight);
}
