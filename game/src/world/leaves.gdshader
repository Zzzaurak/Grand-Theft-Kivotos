shader_type spatial;
render_mode specular_disabled, cull_disabled;
#include "res://src/world/city_light.gdshaderinc"

uniform vec4 tint : source_color = vec4(1.0);
varying vec3 rest;
varying vec3 coat;

void vertex() {
    // Undisturbed coordinates make twig shadows and brush flecks travel with
    // the leaf, even when the crown bends in opposite directions.
    rest=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz+kivotos_origin;
    coat=normalize(MODEL_NORMAL_MATRIX*NORMAL);
    float wave=sin(dot(rest.xz,vec2(.26,.36))+1.52*kivotos_time);
    float rustle=sin(dot(rest,vec3(2.7,3.3,-1.9))+3.1*kivotos_time);
    VERTEX+=vec3(.058,.007,.021)*wave+vec3(.019,.021,-.009)*rustle;
}

void fragment() {
    vec3 base=tint.rgb*COLOR.rgb;
    vec3 marks=texture(pigment,rest.xy*.34+rest.z*vec2(-.19,.079)).rgb;
    float wisps=texture(pigment,rest.zy*.16-rest.x*vec2(.03,.14)).b;
    vec3 n=normalize(coat);
    vec3 toward=normalize(mix(kivotos_sun,vec3(.25,.76,-.5),kivotos_night));
    // Plane changes in a crown are clusters of little fan-shaped marks.
    // A large wash carries their shadow past the last readable leaf.
    vec2 plane=rest.xy+rest.z*vec2(.61,.52);
    vec3 clump=texture(pigment,plane*vec2(.133,.152)).rgb;
    float vein=texture(pigment,rest.xz*vec2(.4,.31)-rest.y*.197).b;
    float val=.47*dot(n,toward)+.294*n.y+(marks.b-.379)*1.19+(wisps-.37)*.71;
    val+=(clump.r-.52)*1.23+(vein-.37)*.74;
    float d=clamp(fwidth(val)*.36,.047,.24);
    float lit=smoothstep(.08-d,.08+d,val);
    float glint=smoothstep(.75-d,.75+d,val);
    vec3 shade=mix(base*vec3(.46,.67,.76),vec3(.015,.11,.16),.17);
    float paint=marks.b*.61+wisps*.39;
    shade*=.71+.36*marks.b+.24*wisps;
    shade+=vec3(.036,.052,.071)*smoothstep(.42,.73,paint)*(.62-.37*n.y);
    vec3 light=mix(base,base*vec3(1.23,1.14,.75)+vec3(.08,.058,.018),lit*.65);
    float plum=smoothstep(.05,.29,base.r-base.g);
    vec3 bounce=mix(vec3(.008,.089,.146),vec3(.132,.042,.151),plum);
    vec3 ink=mix(shade*.81+bounce*(.17+.32*clump.r),light,lit);
    ink*=.77+marks.r*.29+clump.b*.27;
    float back=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
    vec3 sunrim=mix(vec3(1.0,.84,.46),vec3(.21,.63,1.1),kivotos_night);
    vec3 eye=CAMERA_POSITION_WORLD+kivotos_origin;
    vec4 air=distance_wash(rest,eye);
    vec3 fleck=mix(vec3(.84,1.,.47),vec3(1.,.65,.54),plum);
    float lace=glint*smoothstep(.37,.73,marks.b+vein*.33)*(.34+.66*lit);
    ALBEDO=(ink+fleck*(.17*glint+.47*lace)+sunrim*.131*back*lit)*(1.-air.a);
    vec3 edge=sunrim*(glint*.072+back*.121*lit)+fleck*.098*lace;
    EMISSION=mix(edge*(1.-.82*kivotos_night),air.rgb,air.a);
    vec2 cover=cloud_cover(rest,kivotos_sun,kivotos_time);
    ALBEDO*=mix(vec3(1.),vec3(.44,.68,.91),cover.x)+cover.y*vec3(.29,.19,.05);
    EMISSION+=cloud_rays(eye,normalize(rest-eye),length(rest-eye),kivotos_sun,kivotos_time);
    ROUGHNESS=1.;
}
void light() {
    DIFFUSE_LIGHT+=(edge_light(dot(NORMAL,LIGHT),ATTENUATION,ALBEDO)*.86+
        ALBEDO*.12*max(0.,dot(-NORMAL,LIGHT))*ATTENUATION)*LIGHT_COLOR/PI;
}
