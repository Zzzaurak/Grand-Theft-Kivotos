shader_type spatial;
render_mode specular_disabled;

#include "res://src/world/city_light.gdshaderinc"
#include "res://src/world/relief.gdshaderinc"
uniform vec4 tint : source_color = vec4(1.0);
uniform sampler2D spill : filter_linear_mipmap, repeat_disable;
uniform bool signal_paint = false;
uniform bool enamel = false;
uniform bool mountain = false;
uniform bool waterline = false;
varying vec3 pos;
varying vec3 face;
varying vec2 brush;

void vertex() {
    pos = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz+kivotos_origin;
    face = normalize(MODEL_NORMAL_MATRIX*NORMAL);
    brush = stone_uv(pos,face);
}

void fragment() {
    vec3 base = tint.rgb*COLOR.rgb;
    float daylight=1.-kivotos_night;
    vec3 wash=texture(pigment,brush*(mountain?.012:.089)).rgb-.5;
    float cool=(.5-face.y*.5)*.57+.39*max(0.,dot(-face,kivotos_sun));
    float high=smoothstep(0.,54.,pos.y);
    vec3 indigo=mix(vec3(.67,.78,.99),vec3(.60,.64,.86),kivotos_night);
    vec3 body=base*mix(vec3(1.03,.997,.972),indigo,cool);
    body*=1.+dot(wash,vec3(.16,.075,.025));
    body+=vec3(.009,.024,.046)*cool*(.96-.84*kivotos_night);
    ALBEDO=body*(.81+.14*high);
    ROUGHNESS=.91;
    vec3 lens = CAMERA_POSITION_WORLD+kivotos_origin;
    if(signal_paint) {
        // The same etched neon tube remains a coloured sign in full sun.
        float reach=1.-.46*smoothstep(68.,330.,length(lens-pos));
        EMISSION=base*(.33+2.52*kivotos_night)*reach;
    } else if(waterline && abs(face.y)<.6) {
        vec2 blocks=brush*vec2(.58,1.69);
        blocks.x+=mod(floor(blocks.y),2.)*.5+.037*wash.x;
        vec2 grout=abs(fract(blocks)-.5);
        vec2 joint=smoothstep(vec2(.48,.449)-fwidth(blocks)*.42,vec2(.499)+fwidth(blocks)*.23,grout);
        float tide=1.-smoothstep(-6.84,-5.24,pos.y+.43*wash.x);
        float patina=house_hash(floor(blocks));
        ALBEDO*=mix(.85,1.08,patina)*(1.-.21*max(joint.x,joint.y));
        ALBEDO=mix(ALBEDO,ALBEDO*vec3(.32,.66,.62),tide);
        EMISSION=vec3(.043,.118,.144)*tide*(.49+wash.g)*(.94-.58*kivotos_night);
    } else if(mountain) {
        // The first foothills have chlorophyll and sharp ravines. The
        // distant ridge is carried by two much paler violet-blue washes.
        vec2 hillside=pos.xz+pos.y*vec2(.31,.27);
        vec3 herb=texture(pigment,hillside*.019+vec2(.116,.24)).rgb;
        vec3 fold=texture(pigment,hillside*vec2(.0049,.0031)).rgb;
        float strokes=herb.b*.64+herb.g*.36-.5;
        float height=pos.y+fold.r*39.+wash.x*31.+strokes*26.;
        float sunlight=dot(normalize(face),normalize(kivotos_sun+vec3(.0,.2,.0)));
        vec3 undergrowth=mix(vec3(.062,.189,.198),vec3(.144,.346,.208),smoothstep(.23,.68,fold.r));
        float mottled=strokes*.49+.28*wash.r+fold.g*.17;
        float glade=smoothstep(.3,.56,.48*sunlight+mottled);
        float peak=smoothstep(67.,159.,height);
        vec3 foliage=mix(undergrowth,vec3(.239,.424,.236),glade*.7);
        vec3 cliff=mix(vec3(.142,.223,.426),vec3(.378,.466,.609),glade*.54);
        vec3 crest=mix(vec3(.376,.433,.646),vec3(.527,.685,.846),glade);
        vec3 mountain_dye=mix(mix(foliage,cliff,peak),crest,smoothstep(208.,311.,height));
        float mist=1.-smoothstep(10.,147.,height);
        float near_range=smoothstep(814.,1280.,length(pos.xz));
        // Across the gorge, group the trees into a few brush ridges. The
        // scalloped boundary breaks at terraces, much finer than the mesh.
        float crestline=height+18.*herb.g+fold.r*37.;
        float strata=smoothstep(.04,.53,sin(crestline*.12+fold.b*1.19));
        float face_light=smoothstep(.04,.32,sunlight*.36+mottled);
        vec3 alpine=mix(vec3(.050,.153,.273),vec3(.116,.372,.288),face_light);
        alpine=mix(alpine,vec3(.213,.377,.592),smoothstep(87.,188.,height));
        vec3 slope=mix(alpine,mountain_dye,.31+.44*glade);
        vec3 ink=slope*(.55+.39*herb.r+.13*strata+.11*fold.g);
        float fogbank=1.-smoothstep(7.,94.,pos.y+fold.g*22.+wash.b*10.);
        float facing=pow(max(0.,dot(normalize(pos-lens),kivotos_sun)),4.);
        float lightbank=(.042+.177*near_range+.13*mist+.12*fogbank);
        vec3 haze=mix(kivotos_horizon*vec3(.37,.62,.94),kivotos_horizon,facing);
        vec3 azure=mix(vec3(.18,.46,.87),vec3(.173,.132,.521),kivotos_night);
        ALBEDO=mix(ink,vec3(.156,.247,.494),.35*near_range);
        ALBEDO*=mix(vec3(1.),vec3(.52,.68,.91),cloud_cover(pos,kivotos_sun,kivotos_time).x);
        EMISSION=(haze*.72+azure*.21)*lightbank*(1.-.48*kivotos_night);
        EMISSION+=kivotos_key*facing*(.14+.24*mist)*(1.-kivotos_night);
    } else {
        vec4 lamps=texture(spill,pos.xz/1024.+.5);
        float street=(1.-smoothstep(12.,29.,pos.y))*(1.-smoothstep(479.,507.,max(abs(pos.x),abs(pos.z))));
        float vertical=1.-abs(face.y);
        ALBEDO*=1.-(1.-lamps.a)*street*mix(.48,.15,vertical);
        ALBEDO*=district_light(pos,face,lens,cloud_cover(pos,kivotos_sun,kivotos_time));
        EMISSION=base*vec3(.016,.038,.089)*daylight*(.45+high*.5);
        EMISSION+=lamps.rgb*(.064+.154*base)*kivotos_night*street*(1.-.57*vertical);
        // The civic beacon is lit from below. Preserve a clear uninterrupted
        // ivory spine above the smaller amber lights of the harbour.
        float spire=(1.-smoothstep(29.,36.,length(pos.xz-vec2(64.,-360.))))*smoothstep(8.,23.,pos.y);
        if(spire>.0) {
            float blue=smoothstep(24.,182.,pos.y);
            float brass=smoothstep(.04,.36,base.r-base.b);
            vec3 led=mix(mix(vec3(.038,.39,.874),vec3(.33,1.13,1.57),blue),vec3(1.74,.74,.25),brass);
            float return_light=.64+.36*max(.0,-face.y);
            EMISSION+=mix(base,sqrt(base),.35)*led*return_light*spire*kivotos_night;
        }
        if(enamel) {
            // Under a striped awning the flower display sees the southern
            // sky and a warm practical light, even on the shaded corner.
            float cup=smoothstep(-.8,.79,face.y);
            float rim=pow(1.-min(1.,abs(dot(NORMAL,VIEW))),2.);
            vec3 bounce=mix(vec3(.216,.15,.093),vec3(.62,.255,.087),kivotos_night);
            EMISSION+=base*(bounce*(.6+.64*cup)+.13*rim*vec3(.77,.86,1.));
            EMISSION+=pow(max(0.,base.r-base.b*.62),1.8)*base*vec3(.19,.12,.052);
        }
    }
    if(!mountain) {
        vec4 air=distance_wash(pos,lens);
        ALBEDO*=1.-air.a;
        EMISSION=mix(EMISSION,air.rgb,air.a);
    }
    EMISSION+=cloud_rays(lens,normalize(pos-lens),length(pos-lens),kivotos_sun,kivotos_time);
}

void light(){
    DIFFUSE_LIGHT+=edge_light(dot(NORMAL,LIGHT),ATTENUATION,ALBEDO)*LIGHT_COLOR/PI;
}
