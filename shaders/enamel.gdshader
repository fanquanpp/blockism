shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform vec4 accent : source_color = vec4(0.93, 0.91, 0.84, 1.);
instance uniform vec4 signal_color : source_color = vec4(0.);
instance uniform float print_pass = 0.0;
instance uniform float pulse = 0.0;
// x: speed, y: heading, z: local sweep, w: dash. Never mutate the mesh material.
instance uniform vec4 motion = vec4(0.0);
varying vec2 sheet;
varying vec2 grain_uv;
varying vec3 stock;
#include "res://shaders/cast_ink.gdshaderinc"
varying float tone;
varying float facet_light;

void vertex() {
	grain_uv = VERTEX.xy;
	facet_light = 0.83 + 0.21*NORMAL.y - 0.24*NORMAL.x + 0.17*max(0.0,NORMAL.z-0.58);
	tone = 0.64 + 0.19*abs(NORMAL.y) + 0.36*abs(NORMAL.z);
	// Project the paper highlight into the same moving frame as the wake.
	vec2 forward = vec2(cos(motion.y), sin(motion.y));
	sheet = vec2(dot(VERTEX.xy, forward), dot(VERTEX.xy, vec2(-forward.y,forward.x)));
	stock = mix(COLOR.rgb/12.92,pow((COLOR.rgb+0.055)/1.055,vec3(2.4)),step(vec3(0.04045),COLOR.rgb));
}

void fragment() {
	vec3 paint = mix(accent.rgb,signal_color.rgb,signal_color.a);
	vec3 base = mix(stock,paint,UV.x);
	float lead = sheet.x;
	float cut = smoothstep(0.17,0.49,lead+sheet.y*0.24);
	float sweep = 1.0-smoothstep(0.0,0.10,abs(lead+sheet.y*0.42+0.9-1.8*motion.z));
	float lift = motion.x*(0.15*cut+0.09*sweep)+motion.w*cut*0.20;
	// Keep the stationary paper grain independent of the directional ink sweep.
	float crease = grain_uv.x - 0.59*grain_uv.y + 0.06;
	float aa = max(fwidth(crease),0.003);
	float bevel = 1.0-smoothstep(0.0,aa*1.65,abs(crease));
	float facet = smoothstep(-aa,aa,crease);
	vec2 cell = floor(grain_uv*vec2(57.0,128.0));
	float fibre = fract(52.982*fract(dot(cell,vec2(0.06711,0.005837))));
	float detail = 1.0-smoothstep(0.011,0.026,aa);
	vec3 paper = base*(0.944+0.056*facet+(fibre-0.5)*0.045*detail);
	paper += vec3(0.052,0.038,0.019)*bevel*UV.x;
	if (UV.y>1.5) {
		vec3 face=cast_ink(grain_uv,UV.y,paint,facet_light,mix(fibre,0.5,print_pass));
		ALBEDO=mix(face,vec3(1.0,0.94,0.8),lift+pulse*0.25);
	} else ALBEDO = UV.y>0.5 ? paint*tone : mix(paper,vec3(1.0,0.94,0.80),lift+pulse*UV.x*0.25);
}
