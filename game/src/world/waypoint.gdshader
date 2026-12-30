shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tint : source_color;

void fragment() {
	// Four low corner brackets keep the usable area visible without a wall
	// between the camera and the player.
	vec2 p = abs(UV-.5)*2.;
	float edge = max(p.x,p.y);
	float corner = min(p.x,p.y);
	float pulse = .5+.5*sin(TIME*3.9);
	float line = 1.-smoothstep(.027,.054,abs(edge-.86));
	float corners = line*smoothstep(.32,.45,corner);
	float inset = (1.-smoothstep(.017,.039,abs(edge-.73)))*smoothstep(.51,.62,corner);
	float dash = (1.-smoothstep(.012,.045,abs(edge-.86)))*(1.-smoothstep(.13,.18,corner));
	float center = 1.-smoothstep(.03,.065,abs(p.x+p.y-.22));
	float fill = (1.-smoothstep(.6,.98,edge))*.12;
	ALBEDO = mix(tint,vec3(1.),inset*.8)*(1.42+.59*pulse);
	ALPHA = clamp(fill+corners+inset*.85+dash*.76+center*.76,0.,1.);
}
