shader_type canvas_item;
render_mode unshaded;
#include "res://src/world/cloudlight.gdshaderinc"

uniform vec3 noon;

// Upper half: compare the same roof now, after twenty seconds, and
// after travelling with the wind. The lower half looks into a real gap
// from the south. A wall 120 m away should cut the shaft off completely.
void fragment() {
    if(UV.y<.5) {
        vec3 p = vec3((UV.x-.5)*800.,62.,(UV.y-.25)*1520.);
        vec3 drift = vec3(trade_velocity.x,0.,trade_velocity.y)*20.;
        float now = cloud_cover(p,noon,27.).x;
        float later = cloud_cover(p,noon,47.).x;
        float follow = cloud_cover(p+drift,noon,47.).x;
        COLOR = vec4(now,later,follow,1.);
    } else {
        vec2 direction = trade_slope(noon);
        vec2 slit = vec2(-108.,-599.) + trade_velocity*27.;
        vec2 floor_point = slit-cloud_base*direction;
        float y = (UV.y-.5)*480.;
        vec2 here = floor_point+direction*y;
        vec3 eye = vec3(here.x+(UV.x-.5)*232.,y,here.y+240.);
        vec3 ray = vec3(0.,0.,-1.);
        float open_air = cloud_rays(eye,ray,410.,noon,27.).r;
        float wall = cloud_rays(eye,ray,120.,noon,27.).r;
        float night = cloud_rays(eye,ray,410.,-noon,27.).r;
        COLOR = vec4(open_air,wall,night,1.);
    }
}
