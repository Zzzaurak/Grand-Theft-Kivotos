shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;

instance uniform vec3 left_sole;
instance uniform vec3 right_sole;
global uniform float kivotos_night;
varying vec2 local;

void vertex() {
    local=VERTEX.xz;
}

float contact(vec3 foot) {
    vec2 shift=(local-foot.xz-vec2(0.,.019))/vec2(.075,.11);
    float reach=length(shift);
    float umbra=.28*(1.-smoothstep(.55,1.62,reach));
    umbra+=.44*(1.-smoothstep(.46,1.06,reach));
    return umbra*(1.-smoothstep(.059,.209,foot.y));
}

void fragment() {
    vec2 mid=(left_sole.xz+right_sole.xz)*.5;
    float penumbra=.43*(1.-smoothstep(.02,.414,length(local-mid)));
    float stamp=max(contact(left_sole),contact(right_sole));
    ALBEDO=mix(vec3(.022,.037,.093),vec3(.015,.011,.047),kivotos_night);
    ALPHA=penumbra+stamp*(1.-penumbra);
}
