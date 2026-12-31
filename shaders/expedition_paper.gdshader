shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec4 pigment : source_color;
uniform sampler2D fibres : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 local_p;
varying vec3 local_n;
void vertex() {
	local_p = VERTEX;
	local_n = NORMAL;
}
void fragment() {
	float tag = floor(UV.x * 6.0);
	vec3 edge = vec3(0.018,0.021,0.038);
	vec3 ochre = vec3(1.0,0.56,0.095);
	vec3 ivory = vec3(1.0,0.89,0.67);
	vec3 paint = tag<0.5 ? pigment.rgb : (tag<1.5 ? ivory : (tag<2.5 ? pigment.rgb*0.54 : ochre));
	if (tag>3.5) {
		ALBEDO = tag>4.5 ? vec3(0.52,0.35,0.20) : mix(edge,pigment.rgb,0.25);
	} else {
		float pulp = texture(fibres,local_p.xy*0.92).r;
		float crease = dot(normalize(local_n),normalize(vec3(-0.56,0.63,0.54)));
		float light = clamp(0.83+0.34*crease,0.56,1.16);
		ALBEDO = paint*(light+0.13*(pulp-0.5))+vec3(0.026,0.019,0.013)*pulp;
	}
}