shader_type spatial;
render_mode cull_disabled, specular_disabled;

// The source maps already contain the face drawing and the lightest locks.
// Intervene only on opaque costumes, bags, hair and handheld objects.
global uniform vec3 kivotos_sun;
global uniform vec3 kivotos_key;
global uniform float kivotos_night;
uniform sampler2D fabric : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.);
uniform bool locks = false;
uniform sampler2D light_map : filter_linear_mipmap, repeat_disable;
varying vec3 normal_world;
varying vec3 at;
varying vec3 root;

void vertex() {
    normal_world=normalize(MODEL_NORMAL_MATRIX*NORMAL);
    at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    root=MODEL_MATRIX[3].xyz;
}

void fragment() {
    vec3 n=normalize(normal_world);
    vec3 view=normalize(CAMERA_POSITION_WORLD-at);
    vec3 dye=texture(fabric,UV).rgb*tint.rgb;
    float dusk=kivotos_night;
    vec3 signs=textureLod(light_map,root.xz/1024.+.5,1.1).rgb;
    vec3 bounce=signs*vec3(1.25,.72,.46)*dusk;
    vec3 side=normalize(mix(kivotos_sun,vec3(.53,.79,-.21),dusk));
    float angle=dot(n,side);
    float light=smoothstep(-.08,.030,angle);
    float turn=smoothstep(.16,.68,n.y+.17*angle);
    vec3 blue=mix(vec3(.69,.75,1.),vec3(.38,.49,.93),dusk);
    vec3 chalk=mix(vec3(1.13,1.,.91),vec3(.51,.7,1.),dusk);
    vec3 shade=mix(blue,chalk,.47*light+.49*turn);
    float edge=1.-abs(dot(n,view));
    float rim=smoothstep(.46,.86,edge)*smoothstep(-.51,.72,angle);
    vec3 silver=mix(kivotos_key,vec3(1.,.66,.39)+.24*signs,dusk);
    float sky=smoothstep(-.68,.92,n.y);
    float value=dot(dye,vec3(.27,.64,.09));
    vec3 under=dye*shade;
    ALBEDO=under*.48;
    EMISSION=under*(.415+.147*sky)+bounce*dye*(.46+.47*sky);
    EMISSION+=silver*(.054+.24*value)*rim;
    if(locks) {
        // A broken band follows the sculpted turn of each lock. No moving
        // screen texture, and fine highlights fade on distant pedestrians.
        float spread=max(.026,fwidth(n.y)*1.32);
        float ridge=1.-smoothstep(.055,.086+spread,abs(n.y+.18*angle-.565));
        float lobe=smoothstep(.16,.49,angle+.51*dot(view,n));
        float resolvable=1.-smoothstep(.062,.27,spread);
        vec3 edge_colour=mix(vec3(1.,.77,.39),vec3(.51,.75,1.3),dusk);
        EMISSION+=(ridge*lobe*resolvable*.226+turn*.093+rim*.18)*edge_colour*sqrt(dye);
    }
}

void light() {
    float d=dot(NORMAL,LIGHT);
    float key=.74*smoothstep(.023,.132,d)+.26*max(0.,d);
    DIFFUSE_LIGHT+=LIGHT_COLOR/PI*key*mix(ATTENUATION,smoothstep(.24,.74,ATTENUATION),.54);
}
