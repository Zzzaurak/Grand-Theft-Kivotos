shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
#include "res://src/world/city_light.gdshaderinc"
#include "res://src/world/heaven.gdshaderinc"

uniform sampler2D field : filter_linear_mipmap, repeat_enable;
varying vec3 window_point;
varying vec3 position;

void vertex() {
    window_point = VERTEX;
    position = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz+kivotos_origin;
}

void fragment() {
    vec3 reflected = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
    vec3 sky = painted_sky(reflected,position,field,1.34);
    float rim = pow(1.-abs(dot(VIEW,NORMAL)),3.);
    // Two slivers of glare follow the polished sheet, fixed to each door.
    float streak = dot(window_point,vec3(.38,-.296,.311));
    float aa = max(.002,.67*fwidth(streak));
    float stripe = 1.-smoothstep(.035-aa,.035+aa,abs(fract(streak)-.238));
    stripe += 1.-smoothstep(.007-aa,.007+aa,abs(fract(streak)-.163));
    stripe *= 1.-smoothstep(.018,.078,aa);
    float angle = smoothstep(-.21,.27,reflected.y);
    vec3 under = mix(vec3(.016,.067,.132),vec3(.018,.134,.219),angle);
    vec3 film = mix(under,sky*vec3(.47,.88,1.04),.17+.32*angle+.24*rim);
    film += stripe*vec3(.12,.198,.22)*(.81-.47*kivotos_night);
    float evening = 1.-.33*kivotos_night;
    ALBEDO = film;
    // Only a faint glint from the opposite pane; the seats and handles are geometry.
    ALPHA = FRONT_FACING ? clamp((.57+.21*rim+.087*stripe+.059*UV.x)*evening,.24,.94) : .081;
}
