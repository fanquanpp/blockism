// Front printing in model coordinates. Back and side stock never samples grain.
vec3 cast_ink(vec2 p, float code, vec3 pigment, float light, float grain) {
	vec2 q = abs(p);
	float d = code > 5.5 ? q.x + q.y : max(q.x,q.y);
	float aa = clamp(fwidth(d)*0.65,0.001,0.024);
	vec3 carbon = vec3(0.006,0.009,0.017);
	vec3 ivory = vec3(1.0,0.95,0.8);
	float mark = 1.0;
	vec3 ink = carbon;
	if (code < 2.5) {
		vec2 a=abs(p-vec2(-0.24,0.14))-vec2(0.07,0.21);
		mark=max(a.x,a.y);
		ink=ivory;
	} else if (code < 3.5) {
		mark=abs(abs(p.y+0.12)-0.065)-0.023;
	} else if (code < 4.5) {
		mark=max(min(q.x,q.y)-0.06,d-0.235);
		ink=ivory;
	} else if (code < 5.5) {
		mark=max(q.x-0.08,q.y-0.31);
		if(abs(p.y-0.16)<0.045) ink=ivory;
	} else if (code < 6.5) {
		mark=abs(d-0.247)-0.025;
	} else {
		mark=max(q.x-0.054,q.y-0.21);
	}
	vec3 paper=pigment*(light+0.13*(grain-0.5));
	paper=mix(paper,ink,1.0-smoothstep(-aa,aa,mark));
	return mix(paper,carbon,smoothstep(0.45-aa,0.45+aa,d));
}
