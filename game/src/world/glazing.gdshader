shader_type spatial;
render_mode unshaded;

#include "res://src/world/city_light.gdshaderinc"
#include "res://src/world/heaven.gdshaderinc"
#include "res://src/world/relief.gdshaderinc"

uniform vec4 tint : source_color = vec4(1.0);
uniform sampler2D field : filter_linear_mipmap,repeat_enable;
uniform bool display_case = false;
uniform bool verandah = false;
uniform bool curtain_wall = false;
varying vec3 face;
varying vec3 pos;
varying vec2 window;

void vertex() {
    pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz+kivotos_origin;
    face=normalize(MODEL_NORMAL_MATRIX*NORMAL);
    window=stone_uv(pos,face);
}

float bar(float x,float width,float aa) {
    return 1.-smoothstep(width-aa,width+aa,abs(fract(x+.5)-.5));
}

// The eye ray enters the window, then meets the first floor, ceiling,
// side or back plane. The furniture silhouettes stay behind the mullions.
vec3 apartment(vec2 unit,vec3 incoming,vec3 wall,float seed,float daylight) {
    vec3 ray=vec3(dot(incoming,vec3(wall.z,0.,-wall.x))*1.1,incoming.y*.79,
                  max(.023,dot(incoming,-wall))*.8);
    vec3 front=vec3(unit,.0);
    vec3 dist=(step(vec3(.0),ray)-front)/(ray+vec3(.000037));
    float along=max(.0,min(dist.z,min(dist.x,dist.y)));
    vec3 hit=front+along*ray;
    vec2 st=vec2(hit.x+hit.z*.031,hit.y);
    float ceiling=step(dist.y,dist.z)*step(dist.y,dist.x)*step(.0,ray.y);
    float floor_plane=step(dist.y,dist.z)*step(dist.y,dist.x)*step(ray.y,.0);
    float side=step(dist.x,dist.z)*step(dist.x,dist.y);
    vec2 aa=max(fwidth(st)*.86,vec2(.009));
    float roll=(1.-smoothstep(.189-aa.x,.19+aa.x,abs(st.x-(.32+seed*.38))))*
               (1.-smoothstep(.135-aa.y,.14+aa.y,abs(st.y-.55)));
    float shelf=1.-smoothstep(.26-aa.y,.27+aa.y,st.y+.11*step(seed,st.x));
    float joinery=max(shelf*.64,roll*.36);
    float rail=1.-smoothstep(.018-aa.y,.031+aa.y,abs(st.y-.81));
    float val=1.-.28*side-.42*floor_plane-.21*ceiling;
    vec3 shade=mix(vec3(.30,.43,.62),vec3(.75,.56,.43),seed);
    vec3 back=mix(shade,vec3(.21,.32,.49),joinery);
    float lamp=ceiling*(1.-smoothstep(.037,.066+aa.x,abs(st.x-.55)))*
               (1.-smoothstep(.25,.35,abs(hit.z-.46)));
    vec3 light=vec3(1.,.816,.62)*(lamp*1.21+rail*.076)*(1.-.69*daylight);
    return back*val*(.52+st.y*.54)+light;
}

void fragment() {
    vec3 n=normalize(face);
    vec3 eye=CAMERA_POSITION_WORLD+kivotos_origin;
    vec3 v=normalize(eye-pos);
    vec3 base=tint.rgb*COLOR.rgb;
    vec2 uv=window/(curtain_wall?vec2(2.17,3.14):vec2(2.18,2.83));
    vec2 cell=floor(uv);
    float distance_to_eye=length(eye-pos);
    vec2 footprint=max(fwidth(uv)*.73,vec2(.003));
    float fade=1.-smoothstep(.17,.64,max(footprint.x,footprint.y));
    // A building and its rows of windows have distinct lives. Bias the
    // plane index off exact metre boundaries to keep lighting stable.
    float wall=floor(dot(n,pos)*1.24+.371);
    float seed=house_hash(cell+wall);
    float suite_id=floor(uv.x/4.);
    float group=house_hash(vec2(suite_id+wall,cell.y));
    float address=house_hash(vec2(floor(uv.x/10.),wall));
    float shift=house_hash(vec2(suite_id+wall,floor(uv.y/3.)-wall));
    float edge=pow(1.-clamp(dot(v,n),0.,1.),2.);
    // A slight per-pane change in silvering, and strokes of torn blue and
    // gold. Sky reflection tracks the lens; curtains remain on the inside.
    vec3 r=reflect(-v,n);
    vec3 strokes=texture(pigment,window*vec2(.054,.115)).rgb;
    r.y+=(seed-.5)*.052*fade+(strokes.x-.5)*.034;
    vec3 sky=painted_sky(normalize(r),pos,field,clamp(1.12+distance_to_eye*.008,1.12,4.8));
    float upright=1.-smoothstep(.27,.68,abs(n.y));
    float height=smoothstep(-4.,65.,pos.y);
    float diagonal=window.x*.16-window.y*.123+strokes.y*.10+dot(pos.xz,n.xz)*.18;
    float ribbon=(bar(diagonal,.089,.05)*.105+bar(diagonal+.125,.009,.014)*.145)*fade;
    float rail=max(bar(uv.x,.023,footprint.x),bar(uv.y,.047,footprint.y));
    float sill=bar(uv.y-.15,.105,footprint.y);
    float mullions=(curtain_wall?1.:.36)*upright*fade;
    float soft=smoothstep(-.2,.22,r.y);
    vec3 ink=vec3(.008,.039,.104);
    vec3 coating=base*vec3(.75,1.13,1.29)*(.72+.23*soft+.15*height);
    float room_depth=.7+.29*seed;
    vec2 outline=vec2(0.);
    float local=1.-smoothstep(54.,155.,distance_to_eye);
    if(local>.005 && upright>.1 && r.y<.96) {
        outline=reflect_block(pos+n*.15,normalize(r));
        vec3 return_wash=mix(sky,vec3(.036,.129,.261),.43+.49*outline.y);
        return_wash*=.91+.19*strokes.b;
        sky=mix(sky,return_wash,local*outline.x*.87);
    }
    float rise=smoothstep(-.28,.37,r.y+.13*height);
    float front=smoothstep(-.38,.44,dot(n,kivotos_sun));
    vec3 deep=mix(vec3(.08,.235,.57),vec3(.37,.79,1.04),rise);
    vec3 day=mix(coating,sky,.175+.52*soft+.20*edge);
    day*=mix(deep,vec3(1.),.21+.13*height+.19*front);
    float spec=pow(max(.0,dot(normalize(r),kivotos_sun)),186.);
    day=day*(room_depth+strokes.x*.095)+vec3(.84,1.02,1.16)*ribbon*(.26+.55*front+.21*height);
    vec2 cover=cloud_cover(pos,kivotos_sun,kivotos_time);
    day*=district_light(pos,n,eye,cover);
    // A low sun catches the upper floors first. Below the cornice, hold
    // the brighter reflected cloud and the darker room on separate values.
    day+=kivotos_key*(1.-.90*cover.x)*(spec*2.54+pow(max(.0,dot(normalize(r),kivotos_sun)),9.)*.291*front);
    vec3 night=ink*.37+base*.061+sky*(.083+.27*soft);
    // Nearby flats switch individually, with a shared circadian bias
    // per storey. Offices keep more of their façade dark after midnight.
    float start=.19+.67*seed+.29*group+.25*shift+.18*address+.115*height;
    float curfew=.5-.5*cos((kivotos_hour-1.68)*TAU/24.);
    float after_hours=(1.-smoothstep(.01,.24,curfew))*(.057+.125*height);
    float fired=smoothstep(start-.061,start+.061,kivotos_night-after_hours);
    // Subtle Venetian slats and curtains live behind the structural grid.
    vec2 room=fract(uv);
    vec3 suite=apartment(room,-v,n,seed,1.-kivotos_night);
    float room_view=fade*upright*(1.-smoothstep(29.,97.,distance_to_eye))*(1.-edge*.53);
    day=mix(day,suite*coating*.66+sky*.15,room_view*(display_case?.33:.233));
    float divider=.69+.31*smoothstep(.03,.23,abs(room.x-seed*.48-.26));
    float blinds=bar(uv.y*10.,.105,max(footprint.y*10.,.035))*(1.-smoothstep(.012,.05,footprint.y));
    float glow=fired*(.57+.81*group)*divider*(1.-.34*blinds);
    float temperature=address*.67+group*.33;
    vec3 lit=mix(vec3(1.91,.69,.173),vec3(1.73,1.02,.41),smoothstep(.18,.46,temperature));
    lit=mix(lit,vec3(.072,.61,1.87),smoothstep(.47,.61,temperature));
    lit=mix(lit,vec3(1.73,.14,.41),smoothstep(.78,.97,temperature)*.83);
    if(display_case){
        glow=mix(.05,.68,kivotos_night)*(.39+.4*group);
        day*=.68;
        lit=mix(vec3(1.,.62,.29),base*2.45,group);
        mullions=0.;
    }
    lit*=mix(vec3(1.),suite*1.4+vec3(.28,.29,.32),room_view*.74);
    vec3 pane=mix(day,night,kivotos_night);
    pane+=lit*mix(.105*kivotos_night,glow*(.54+.78*seed),fade)*upright;
    pane=mix(pane,pane*.32+ink*.8,sill*mullions*.71);
    pane=mix(pane,mix(vec3(.21,.32,.47),ink,kivotos_night),rail*mullions*.88);
    if(length(pos.xz-vec2(64.,-360.))<23. && pos.y>9.) {
        float floor_glint=bar((pos.y-51.)/2.97,.044,footprint.y);
        float diadem=smoothstep(123.,129.,pos.y);
        vec3 core=vec3(.004,.184,.45)+vec3(.061,.48,.664)*floor_glint;
        pane=mix(pane,core*(1.+diadem*.56),kivotos_night*.89);
    }
    if(verandah){
        // Tinted entrance glass reflects the opposite block in a quiet
        // range of values, keeping the halo and faces readable against it.
        vec3 pool=mix(vec3(.016,.079,.124),base,smoothstep(-.12,.16,r.y));
        float pane_edge=bar(diagonal,.049,max(fwidth(diagonal),.028));
        vec3 return_light=sky*(.083+.111*edge)+pool;
        return_light+=vec3(.076,.108,.135)*pane_edge;
        vec3 inside=mix(vec3(.045,.043,.117),vec3(.54,.174,.052),smoothstep(-.34,.28,r.y));
        inside+=suite*vec3(.164,.088,.119);
        pane=mix(return_light,inside,kivotos_night);
    }
    vec4 air=distance_wash(pos,eye);
    ALBEDO=mix(pane,air.rgb,air.a)+cloud_rays(eye,-v,distance_to_eye,kivotos_sun,kivotos_time);
}
