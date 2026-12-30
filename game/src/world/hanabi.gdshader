shader_type spatial;
render_mode skip_vertex_transform, blend_add, unshaded, fog_disabled, cull_disabled, depth_draw_never, shadows_disabled;

// VERTEX is the initial world-scale velocity. The vertex pass integrates
// drag and gravity at both ends of every stitch, including when time moves
// backwards. The UVs describe distance from the burning end, not the image.
uniform sampler2D veil : filter_linear_mipmap, repeat_enable;
instance uniform float age = 0.;
instance uniform float radiance = 1.;
varying vec3 dye;
varying float fire;
varying float stitch;
varying float kind;
varying vec2 box;

vec3 drift(vec3 velocity, float t) {
    float arc = (1.-exp(-1.16*t))*.862069;
    return velocity*arc + vec3(.89*t*t,-5.93*(t-arc),-.37*t*t);
}

void vertex() {
    vec3 base=MODEL_MATRIX[3].xyz;
    vec3 velocity=mat3(MODEL_MATRIX)*VERTEX;
    vec3 world=base;
    vec3 tangent=vec3(0.,1.,0.);
    float phase=fract(UV2.x);
    float delay=(UV2.x>=1. && UV2.x<2. ? .185 : .0)+phase*.059;
    float life=max(age-delay,.0);
    float end=1.34+phase*1.86;
    float core=UV2.y;
    float dash=core<.5 || (core>2.5 && core<3.5) ? UV.x : 0.;
    float taper=1.-dash;
    float alpha=(1.-smoothstep(end-.77,end+.32,life))*smoothstep(0.,.081,age-delay);
    float width=.47;
    float flare=1.;
    vec3 paint=COLOR.rgb;
    if(core>4.5) {
        float smoke=clamp(age/3.2,.0,1.);
        width=UV2.x*(.87+.53*smoothstep(-.1,1.2,age));
        world+=vec3(10.,-4.,2.)*smoke;
        alpha=smoothstep(-.015,.165,age)*(1.-smoothstep(.42,3.46,age));
        flare=1.;
    } else if(core>3.5) {
        // A brief glint, with no persistent light billboard in the sky.
        alpha=smoothstep(-.042,.008,age)*(1.-smoothstep(.019,.344,age));
        width=6.3+19.*smoothstep(-.05,.31,age);
        flare=2.75;
    } else if(core>2.5) {
        float u=clamp(1.+age/1.62-.224*dash,0.,1.);
        world.y-= (1.-u)*(-.36*u+1.)*(base.y+7.35);
        world.x-=sin(PI*u)*4.;
        width=.77;
        flare=2.0;
        alpha=smoothstep(-1.62,-1.32,age)*(1.-smoothstep(-.03,.022,age));
    } else {
        float period=.323+.768*phase;
        float t=max(.0,life-dash*period);
        if(core>1.5) {
            t=max(.0,life-.134-.392*phase);
            alpha*=smoothstep(.43,1.06,life)*smoothstep(.16,.72,cos(15.*t+97.*phase));
            paint=vec3(1.,.74,.32);
            flare=1.92;
            width=.87;
        } else if(core>.5) {
            width=1.04+.49*phase;
            flare=1.79+.39*sin(14.*life+.3*velocity.y);
            paint=mix(paint,vec3(1.,.92,.57),.57*smoothstep(.21,.79,life));
        } else {
            alpha*=smoothstep(0.,.078,t);
            width=.796-.49*dash;
            flare=.66+.49*phase;
            paint=mix(paint,vec3(.86,.158,.035),.51*smoothstep(.66,2.3,life));
        }
        // Ease the ring back a shade so a nearly edge-on ellipse never
        // burns into a white bar. It drifts apart with the perimeter sparks.
        if(UV2.x>=2.) flare*=.616;
        world+=drift(velocity,t);
        tangent=velocity*exp(-1.16*t)+vec3(1.78*t,-5.93*(1.-exp(-1.16*t)),-.74*t);
    }
    vec3 view=(VIEW_MATRIX*vec4(world,1.)).xyz;
    vec3 speed=mat3(VIEW_MATRIX)*tangent;
    vec2 motion=speed.xy+view.xy*(speed.z/max(.1,-view.z));
    vec2 across=normalize(vec2(-motion.y,motion.x)+vec2(.00001));
    vec2 quad=vec2(UV.x*2.-1.,UV.y);
    bool segment=core<.5 || (core>2.5 && core<3.5);
    float pixel=max(.0,-2.*view.z/(PROJECTION_MATRIX[1][1]*VIEWPORT_SIZE.y));
    float radius=max(width,pixel*(segment?1.45:2.81));
    alpha*=mix(.22,1.,width/radius)*smoothstep(2.,25.,-view.z);
    view.xy+=(segment?across*UV.y:quad)*radius;
    VERTEX=view;
    box=quad;
    stitch=taper;
    dye=paint*flare;
    kind=core;
    fire=alpha*radiance;
}

void fragment() {
    bool trail = kind<.5 || (kind>2.5 && kind<3.5);
    float d=trail?abs(box.y):length(box);
    float outer=exp2(-5.*d*d);
    float core=exp2(-24.*d*d);
    float spark=trail?.80*outer+2.26*core:outer*.78+3.14*core;
    if(kind>4.5) {
        // Light diffuses through a ragged pocket of sea air around the shell.
        vec2 flow=box*.54+vec2(-.03,.02)*age;
        float wash=texture(veil,flow).x;
        float breath=.58+.52*smoothstep(.31,.54,wash);
        spark=(outer*.243+.106*core)*breath;
    } else if(kind>3.5) spark=outer*.43+core*1.16;
    ALBEDO=dye*spark;
    ALPHA=fire*stitch*(1.-smoothstep(.84,1.,d));
}
