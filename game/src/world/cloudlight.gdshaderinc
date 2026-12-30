// All distances here are in bay metres. The lower condensation level is
// above even the highest free-flight camera. The mirror can be below sea.
uniform sampler2D cloud_deck : filter_linear_mipmap, repeat_enable;
uniform sampler2D loft : filter_linear_mipmap, repeat_enable;
const float RIDGE_RADIUS = 7100.;
const float RIDGE_DRIFT = .000087;
uniform float cloud_base;
const float TRADE_PERIOD = 3072.;
uniform vec2 trade_velocity;

vec2 trade_slope(vec3 ray) {
    // At the horizon the foothills obscure the bottom of the layer. Ease
    // into that haze instead of chasing an intersection at infinity.
    return ray.xz/max(.15,ray.y);
}

vec2 trade_uv(vec3 p,vec2 slope,float seconds) {
    return .5+(p.xz+(cloud_base-p.y)*slope-trade_velocity*seconds)/TRADE_PERIOD;
}

float deck_light(float altitude) {
    return smoothstep(.33,.58,altitude);
}

// R is the integral of density up through the bank. A records the clear
// slots between adjacent billows. The solar penumbra widens near sea level.
vec2 cloud_cover(vec3 p,vec3 light_dir,float seconds) {
    float day = deck_light(light_dir.y);
    if(day<=0.) return vec2(0.);
    vec2 where = trade_uv(p,trade_slope(light_dir),seconds);
    float pen = 4.36-clamp(p.y*.002,-.15,.76);
    pen += 1.58*(1.-smoothstep(.37,.805,light_dir.y));
    vec4 optical = textureLod(cloud_deck,where,pen);
    float shade = smoothstep(.03,.98,optical.r);
    float gap=smoothstep(.12,.72,optical.a)*(1.-shade);
    return day*vec2(mix(optical.r,shade,.48),mix(optical.a,gap,.54));
}

// Moving subjects retain the blue of the skylight when they enter shade.
// Apply to pigment, never to running lights or their own emission.
vec3 weather_tint(vec2 cover) {
    return mix(vec3(1.),vec3(.55,.68,.91),cover.x)+cover.y*vec3(.19,.116,.041);
}

// A few narrow breaks carry a bright centre that a large integration
// footprint would average away. These are centres in trade.png's metre
// grid, not camera angles. Analytically clip the chord of each shaft to
// the visible segment, including the interval either side of a roof.
float light_break(vec2 aperture, float radius, vec2 middle_uv, vec2 along,
                  float travel, float altitude, float rise) {
    vec2 q = (fract(.5+middle_uv-aperture/TRADE_PERIOD)-.5)*TRADE_PERIOD;
    float axis = dot(q,along);
    float chord = abs(axis)-travel*.5;
    vec2 across = vec2(-along.y,along.x);
    float distance_axis = dot(q,across);
    if(chord>radius*2. || abs(distance_axis)>radius*3.8) return 0.;
    float height = altitude-rise*axis;
    float width = radius*(1.45-.82*smoothstep(0.,cloud_base,height));
    float d = distance_axis/width;
    // Each break is a wide slit, a thin torn lip and a fainter offshoot.
    // Keep that split in cloud space as the camera passes behind the shaft.
    vec2 split = normalize(vec2(aperture.y*.38+295.,aperture.x));
    float angle = dot(across,split);
    float edge = d-.69*angle;
    float hair = d+1.12*angle;
    float broad = max(0.,1.-.141*d*d);
    float ink = 1.-smoothstep(.15,.82,abs(d+.19*angle));
    float profile = broad*broad*.42+.36*ink;
    profile += .45*(1.-smoothstep(.04,.38,abs(edge)));
    profile += .19*(1.-smoothstep(.0,.205,abs(hair)));
    float visible = 1.-smoothstep(-width,width,chord);
    float altitude_fade = (.47+.53*smoothstep(-9.,74.,height))*(1.-smoothstep(340.,745.,height));
    return profile*visible*altitude_fade;
}

float sun_threads(vec2 start_uv, vec2 delta, float range, float height, float vertical) {
    float run = length(delta)*TRADE_PERIOD;
    vec2 axis = delta*TRADE_PERIOD/max(run,.001);
    float rise = vertical*range/max(run,1.);
    float middle_y = height+vertical*range*.5;
    vec2 midpoint = start_uv+.5*delta-.5;
    float sum = .0;
    sum += light_break(vec2(-108.,-599.),24.,midpoint,axis,run,middle_y,rise);
    sum += light_break(vec2(-153.,-749.),9.,midpoint,axis,run,middle_y,rise)*.55;
    sum += light_break(vec2(-208.,-294.),10.,midpoint,axis,run,middle_y,rise)*.72;
    sum += light_break(vec2(224.,-462.),10.,midpoint,axis,run,middle_y,rise)*.73;
    sum += light_break(vec2(398.,-390.),26.,midpoint,axis,run,middle_y,rise)*.83;
    sum += light_break(vec2(894.,-610.),15.,midpoint,axis,run,middle_y,rise)*.76;
    sum += light_break(vec2(1118.,-394.),9.,midpoint,axis,run,middle_y,rise)*.35;
    sum += light_break(vec2(-498.,-571.),20.,midpoint,axis,run,middle_y,rise)*.92;
    sum += light_break(vec2(-948.,-269.),21.,midpoint,axis,run,middle_y,rise)*.74;
    sum += light_break(vec2(-1303.,-536.),9.,midpoint,axis,run,middle_y,rise)*.54;
    return sum*smoothstep(2.,45.,run)*min(1.35,range/(22.+run));
}

// When the sun grazes the horizon the view beneath the lower bank
// opens onto the distant towers. Project the segment along the shallow
// sun vector onto their local tangent plane. The two scales of coverage
// in loft distinguish a clear sliver inside a tower from empty blue sky.
vec3 evening_air(vec3 eye,vec3 ray,float to_surface,vec3 light_dir,float seconds) {
    float low = smoothstep(.015,.16,light_dir.y)*(1.-smoothstep(.34,.58,light_dir.y));
    float facing = smoothstep(.43,.96,dot(ray,light_dir));
    if (low*facing<=0. || to_surface<=24.) return vec3(0.);
    vec3 east = normalize(vec3(-light_dir.z,0.,light_dir.x));
    vec3 up = cross(east,light_dir);
    float reach = min(to_surface,2050.);
    vec2 offset = vec2(atan(light_dir.z,light_dir.x)/TAU-seconds*RIDGE_DRIFT,
                       (1.047198-asin(light_dir.y))*.848826);
    vec2 scale = vec2(1./(TAU*length(light_dir.xz)),-.848826)/RIDGE_RADIUS;
    offset += vec2(dot(east,eye),dot(up,eye))*scale;
    vec2 length_uv = vec2(dot(east,ray),dot(up,ray))*scale*reach;
    float level = log2(1.6+length(length_uv*vec2(4096.,768.))*.142);
    float softness = .0;
    for (int i=0;i<7;i++) {
        vec2 uv=offset+length_uv*((float(i)+.5)/7.);
        uv.y=clamp(uv.y,.01,.985);
        vec4 plate=textureLod(loft,uv,level);
        float slit=(1.-plate.g)*smoothstep(.055,.72,plate.b);
        softness+=slit;
    }
    vec3 colour=mix(vec3(1.43,.49,.193),vec3(1.36,.872,.51),smoothstep(.06,.45,light_dir.y));
    return colour*(low*facing*smoothstep(24.,973.,reach)*softness*.142);
}

// Single scattering along the visible part of an eye ray. Project both
// ends to the same cloud space as the roofs, then filter each integration
// interval by its footprint on the deck. No frame jitter or history.
vec3 cloud_rays(vec3 eye,vec3 ray,float distance_to_stop,vec3 light_dir,float seconds) {
    float day = deck_light(light_dir.y);
    float forward = max(.0,dot(light_dir,ray));
    float range = min(distance_to_stop,min(1100.,(cloud_base-eye.y)/max(.02,ray.y)));
    vec3 amber = evening_air(eye,ray,distance_to_stop,light_dir,seconds);
    if(day<=0. || range<=10.) return amber;
    vec2 slope = trade_slope(light_dir);
    vec2 start_uv = trade_uv(eye,slope,seconds);
    vec2 delta = (ray.xz-ray.y*slope)*range/TRADE_PERIOD;
    float width = length(delta)*2560./11.;
    float level = log2(2.6+width*.88);
    float sum = .0;
    for(int j=0; j<11; j++){
        float t=(float(j)+.5)/11.;
        float y = eye.y+t*range*ray.y;
        float mist = (.42+.58*smoothstep(-6.,55.,y))*(1.-.76*smoothstep(210.,730.,y));
        vec4 gap = textureLod(cloud_deck,start_uv+t*delta,level);
        sum += gap.a*gap.a*mist;
    }
    float core = forward*forward*forward;
    float air = (1.-exp2(-range*.00265))*smoothstep(10.,76.,range);
    float ray_light = sum/11.;
    float focus = ray_light*(.12+.88*smoothstep(.021,.11,ray_light));
    float thread = sun_threads(start_uv,delta,range,eye.y,ray.y);
    float shaft = focus*air*(.69*smoothstep(.025,.46,forward)+1.56*core+.68*core*core);
    shaft += thread*smoothstep(10.,113.,range)*(.073+.075*forward+.082*core);
    shaft *= day;
    vec3 milk = mix(vec3(1.29,.69,.33),vec3(1.17,.967,.613),smoothstep(.16,.68,light_dir.y));
    return milk*shaft+amber;
}
