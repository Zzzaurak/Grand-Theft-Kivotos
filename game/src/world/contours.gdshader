shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, depth_test_disabled, cull_disabled;

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D normals : hint_normal_roughness_texture, repeat_disable, filter_nearest;
uniform sampler2D paper : filter_linear_mipmap, repeat_enable;
global uniform vec3 kivotos_origin;
global uniform vec3 kivotos_sun;
global uniform float kivotos_night;

void vertex() {
    POSITION = vec4(VERTEX.xy,1.,1.);
}

float metres(vec2 uv, vec2 row) {
    return 1./max(1e-6,textureLod(depth,uv,0.).r*row.x+row.y);
}

void fragment() {
    vec2 uv=SCREEN_UV;
    vec3 col=textureLod(screen,uv,0.).rgb;
    vec2 row=vec2(INV_PROJECTION_MATRIX[2].w,INV_PROJECTION_MATRIX[3].w);
    float z=metres(uv,row);
    if(z<305.) {
        vec3 n=textureLod(normals,uv,0.).rgb*2.-1.;
        vec3 p=(INV_PROJECTION_MATRIX*vec4(uv*2.-1.,.0,1.)).xyz*z;
        vec3 pos=(INV_VIEW_MATRIX*vec4(p,1.)).xyz+kivotos_origin;
        vec3 dir=(mat3(INV_VIEW_MATRIX)*n);
        float sun=dot(dir,kivotos_sun);
        float lum=dot(col,vec3(.25,.65,.10));
        float hand=textureLod(paper,pos.xy*.12+pos.z*vec2(.064,-.108),max(1.,log2(z*.06+.01))).r;
        float weight=mix(.74,1.22,hand)*mix(1.,.7,smoothstep(.25,.88,sun));
        float pixels=clamp(VIEWPORT_SIZE.y/840.,.85,3.2);
        // Depth curvature, rather than slope, prevents ink on receding pavements.
        // Trace the inside of a silhouette only. Continuous normal changes on
        // fur and leaves stay soft, structural creases get a finer cool line.
        float card=0.;
        float fine=0.;
        for(int j=0;j<2;j++){
            vec2 delta=(j==0?vec2(1.,0.):vec2(0.,1.))/VIEWPORT_SIZE;
            vec2 du=delta*max(1.,round(pixels));
            float z1=metres(uv+du,row);
            float z2=metres(uv-du,row);
            vec3 a=textureLod(normals,uv+du,0.).rgb*2.-1.;
            vec3 b=textureLod(normals,uv-du,0.).rgb*2.-1.;
            float threshold=.023+z*.009;
            float curve=(z1+z2-2.*z)/threshold;
            float corner=max(1.-dot(n,a),1.-dot(n,b));
            float edge=smoothstep(.09,1.1,curve);
            card=max(card,edge);
            fine=max(fine,smoothstep(.21,1.02,corner)*(1.-smoothstep(1.,3.,abs(curve))));
            vec2 wide=delta*max(2.,round(1.65*pixels));
            float outer=(metres(uv+wide,row)+metres(uv-wide,row)-2.*z)/threshold;
            card=max(card,smoothstep(1.22,4.5,outer)*(.09+.29*weight)*(1.-smoothstep(6.,42.,z)));
        }
        float range=1.-smoothstep(26.,283.,z);
        float shade=mix(.44,.84,smoothstep(-.6,.28,-sun));
        float ink=(.60*card+.26*fine)*range*weight*shade;
        // Warm terracotta contours against sunlit plaster; indigo in the shade.
        vec3 dusk=mix(vec3(.021,.043,.105),vec3(.073,.036,.072),smoothstep(-.17,.43,sun));
        vec3 pigment=mix(dusk,col*vec3(.36,.39,.52),.48);
        float edge=1.-smoothstep(.81,1.92,lum);
        col=mix(col,min(col*.87,pigment),clamp(ink*edge,0.,.73));
        col+=vec3(.092,.13,.16)*max(.0,sun)*fine*(1.-card)*range*(1.-kivotos_night);
    }
    ALBEDO=max(col,vec3(0.));
}
