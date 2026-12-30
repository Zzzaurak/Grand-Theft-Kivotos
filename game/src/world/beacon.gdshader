shader_type spatial;
render_mode blend_add, depth_draw_never, unshaded, cull_front, shadows_disabled;

// Integrate a soft shaft around the nearest point on the lamp's optical
// axis. Local ray coordinates keep the light continuous inside the beam,
// above it and on an oblique reflection through the second camera.
uniform float night = 0.0;
varying vec3 eye;
varying vec3 wall;

void vertex() {
    wall = VERTEX;
    eye = (inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
}

void fragment() {
    vec3 v = wall-eye;
    float t = clamp(-dot(v.xz,eye.xz)/max(.00001,dot(v.xz,v.xz)),0.,1.);
    vec3 p = eye+t*v;
    float along = clamp(.5+p.y/94.,0.,1.);
    float rho = length(p.xz)/mix(.84,7.8,along);
    float fringe = 1.-smoothstep(.06,.974,rho);
    float centre = 1.-smoothstep(.0,.34,rho);
    float fade = (1.-smoothstep(.10,.98,along))/(1.+3.*along);
    float glare = .48+.52*pow(abs(normalize(v).y),6.);
    ALBEDO = mix(vec3(1.,.56,.2),vec3(1.,.92,.62),centre);
    ALPHA = (fringe*.8+centre*.36)*glare*fade*smoothstep(0.,.48,night);
}
