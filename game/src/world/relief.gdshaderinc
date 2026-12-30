// Heights in the same north-up survey as the shore atlas. No camera images.
// Mip footprints grow with the cone to suppress distant subpixel chatter.
uniform sampler2D skyline : filter_linear_mipmap,repeat_disable;

float roof_level(vec2 xz,float level){
    vec2 uv=xz/1024.+.5;
    float hit=textureLod(skyline,uv,level).r*255.;
    vec2 edge=abs(uv-.5);
    return hit*(1.-smoothstep(.482,.5,max(edge.x,edge.y)))-8.;
}

// Work in bay metres. G holds the average cornice within a short walk, so
// a face low in a light well receives a different fill from an open quay.
// The sun breaks through broad cloud gaps, turning a few blocks at a time.
vec3 district_light(vec3 p,vec3 n,vec3 eye,vec2 cover) {
    float day=1.-kivotos_night;
    vec2 offset=n.xz*2.45;
    vec2 uv=(p.xz+offset)/1024.+.5;
    float cornice=textureLod(skyline,uv,1.55).g*255.-8.;
    float city=1.-smoothstep(.45,.495,max(abs(uv.x-.5),abs(uv.y-.5)));
    float street=city*smoothstep(-2.,19.,cornice-p.y);
    float front=smoothstep(-.07,.36,dot(n,kivotos_sun));
    float sunlit=front*(1.-cover.x);
    float reach=smoothstep(8.,51.,length(eye-p));
    float overcast=cover.x*(.75+.25*reach)*(.82+.18*front);
    vec3 blue=mix(vec3(.295,.449,.79),vec3(.57,.54,.83),1.-smoothstep(.12,.52,kivotos_sun.y));
    vec3 pool=mix(vec3(1.),blue,overcast);
    pool*=mix(vec3(1.),vec3(.48,.67,.89),street*(.89-.57*sunlit));
    pool+=sunlit*vec3(.101,.044,.009)+cover.y*vec3(.61,.397,.097)*(.47+.53*front);
    vec3 dusk=mix(vec3(.73,.68,.85),vec3(.48,.56,.87),street);
    return mix(dusk,pool,day);
}

float projected_shade(vec3 p,vec3 towards) {
    float shade=0.;
    float range=1.86;
    for(int k=0;k<7;k++){
        vec3 q=p+towards*range;
        float h=roof_level(q.xz,.05+.385*float(k))-q.y;
        float visibility=smoothstep(.38,1.02+range*.075,h);
        shade=max(shade,visibility*(1.-.054*float(k)));
        range*=1.992;
    }
    return shade;
}

vec2 reflect_block(vec3 p,vec3 r){
    // Upper silhouette and approximate reflected depth of the nearest block.
    // A two-storey box filter at depth, a single mullion's width up close.
    float occlusion=0.;
    float echo=0.;
    float range=3.2;
    for(int k=0;k<10;k++){
        vec3 q=p+r*range;
        float top=roof_level(q.xz,max(.0,float(k)*.35-.5));
        float cover=smoothstep(-.13,.38+range*.016,top-q.y);
        float layer=(1.-occlusion)*cover;
        echo+=(1.-float(k)*.095)*layer;
        occlusion+=layer;
        range*=1.53;
    }
    return vec2(occlusion,echo);
}
