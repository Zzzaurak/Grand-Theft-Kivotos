shader_type spatial;
render_mode unshaded, depth_draw_never, cull_back, shadows_disabled;
global uniform float kivotos_time;
global uniform float kivotos_night;
varying float height;
varying float curl;
varying float breath;

void vertex() {
    float s=VERTEX.y+.5;
    float phase=INSTANCE_CUSTOM.x*6.283185;
    float flow=2.13*kivotos_time+phase;
    float v=s*9.-flow;
    float bend=sin(v+1.21*sin(.77*flow));
    vec2 wake=vec2(.063*cos(v*.68),.09*bend)+.034*vec2(sin(1.83*v),cos(v));
    float plume=sin(v*.63)+.4*cos(1.944*v+phase);
    VERTEX.xz*=.84+.46*bend+.21*plume;
    VERTEX.xz+=s*(wake+vec2(.19+.19*sin(phase*2.),.24*cos(phase)));
    VERTEX.y*=1.+.075*sin(.81*flow);
    height=s;
    curl=plume;
    breath=sin(flow*.81+s);
}

void fragment() {
    float glow=smoothstep(.01,.28,height)*(1.-smoothstep(.31,.97,height));
    glow*=.58+.16*curl+.2*breath;
    float facing=abs(dot(NORMAL,VIEW));
    ALBEDO=mix(vec3(.81,1.14,1.35),vec3(1.84,1.04,.74),kivotos_night);
    ALPHA=glow*.282*smoothstep(.019,.88,facing);
}
