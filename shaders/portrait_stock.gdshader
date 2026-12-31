shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform vec4 dye : source_color;
uniform sampler2D fibres : source_color, repeat_enable, filter_linear_mipmap;
uniform float separation = 0.0;
varying vec3 paper_position;
varying vec3 stock;
#include "res://shaders/cast_ink.gdshaderinc"
varying float tone;
varying float facet_light;
varying vec3 bary;
varying flat vec3 edges;

void vertex() {
	stock = mix(COLOR.rgb/12.92,pow((COLOR.rgb+0.055)/1.055,vec3(2.4)),step(vec3(0.04045),COLOR.rgb));
	facet_light = 0.83 + 0.21*NORMAL.y - 0.24*NORMAL.x + 0.17*max(0.0,NORMAL.z-0.58);
	tone = 0.64 + 0.19*abs(NORMAL.y) + 0.36*abs(NORMAL.z);
	paper_position = VERTEX;
	bary = vec3(UV2,1.0-UV2.x-UV2.y);
	int mask = int(round(COLOR.a*7.0));
	edges = vec3(float(mask & 1),float((mask >> 1) & 1),float((mask >> 2) & 1));
	// Lift the raised ink and its backing along the depth of the original mesh.
	if (UV.y > 1.5) VERTEX += NORMAL * separation;
	else if (UV.y < 0.5) VERTEX.z += separation * smoothstep(0.43,0.52,VERTEX.z);
}

void fragment() {
	vec3 widths = max(fwidth(bary),vec3(0.00001));
	vec3 px = bary / widths + (1.0-edges)*10.0;
	float seam = min(px.x,min(px.y,px.z));
	if (UV.y > 1.5) {
		ALBEDO=cast_ink(paper_position.xy,UV.y,dye.rgb,facet_light,texture(fibres,paper_position.xy*0.86).r);
	} else if (UV.y > 0.5) {
		// A constant tone per plane, stable under rotation.
		ALBEDO = dye.rgb * tone;
	} else {
		vec2 sheet = paper_position.xy;
		float grain = texture(fibres, sheet*0.86).r;
		float diagonal = sheet.x - sheet.y*0.59 + 0.06;
		float fold = smoothstep(-0.005,0.002,diagonal);
		float ridge = 1.0 - smoothstep(0.0,0.009,abs(diagonal));
		vec3 color = mix(stock,dye.rgb,UV.x);
		ALBEDO = color*(0.93 + 0.07*fold + 0.12*(grain-0.5)) + vec3(0.94,0.86,0.68)*(0.09*ridge+0.025*grain);
	}
	// Constant pixel pen width on the orthographic plate, including foreshortened edges.
	float line = 1.0-smoothstep(1.35,2.55,seam);
	ALBEDO = mix(ALBEDO,vec3(0.005,0.009,0.018),0.91*line);
}
