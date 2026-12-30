// Trace from the reflecting surface, not from the moving camera. The
// curved towers are far away. The lower bank has visible parallax even
// between two windows on different floors of the same building.
vec3 painted_sky(vec3 direction, vec3 point, sampler2D field, float lod) {
	vec3 eye = point/RIDGE_RADIUS;
	float b = dot(eye,direction);
	vec3 p = eye+direction*(sqrt(max(0.,1.-dot(eye,eye)+b*b))-b);
	float h = clamp(p.y,0.,1.);
	vec3 blue = mix(kivotos_horizon,kivotos_zenith,smoothstep(.0,.64,h));
	float toward = max(.0,dot(direction,kivotos_sun));
	float day = smoothstep(-.13,.04,kivotos_sun.y);
	float wake = day*pow(toward,7.);
	blue += kivotos_key*(wake*.16+.42*day*pow(toward,122.));
	vec2 uv = vec2(atan(p.z,p.x+.000001)/TAU-kivotos_time*RIDGE_DRIFT,
			clamp((1.047198-asin(h))*.848826,.005,.995));
	vec4 ridge = textureLod(field,uv,lod);
	float sunward = mix(-1.,1.,smoothstep(-.20,-.035,kivotos_sun.y));
	float light = ridge.a+.6*(ridge.b-.5)*kivotos_sun.y*sunward;
	vec3 shade = mix(kivotos_zenith,kivotos_horizon,.53);
	vec3 lit = mix(kivotos_key,vec3(1.,1.17,1.32),.38)*(1.29-kivotos_night*.83);
	vec3 cloud = mix(shade,lit,smoothstep(.30,.70,light));
	float amount = smoothstep(-.012,.17,p.y)*(1.-smoothstep(.70,.94,h));
	vec3 sky = mix(blue,cloud,ridge.r*amount*.78);
	if (direction.y>.27) {
		vec2 q = trade_uv(point,trade_slope(direction),kivotos_time);
		vec4 low = textureLod(cloud_deck,q,lod+1.13);
		float value = clamp(.88-.84*low.g+.39*(low.b-.5),.0,1.);
		float weight = low.r*smoothstep(.27,.615,direction.y)*(.74-.31*kivotos_night);
		sky = mix(sky,mix(shade,lit,value),weight);
	}
	return sky;
}
