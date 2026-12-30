shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform vec4 accent : source_color = vec4(0.93, 0.91, 0.84, 1.);
instance uniform vec4 signal_color : source_color = vec4(0.);
instance uniform float pulse = 0.0;
// x: speed, y: heading, z: local sweep, w: dash. Never mutate the mesh material.
instance uniform vec4 motion = vec4(0.0);
varying vec2 sheet;
varying vec3 stock;
varying float tone;

void vertex() {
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
	ALBEDO = UV.y>0.5 ? paint*tone : mix(base,vec3(1.0,0.94,0.80),lift+pulse*UV.x*0.25);
}
