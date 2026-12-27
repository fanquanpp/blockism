shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform vec4 accent : source_color = vec4(0.93, 0.91, 0.84, 1.);
instance uniform vec4 signal_color : source_color = vec4(0.);
instance uniform float pulse = 0.0;

void fragment() {
	vec3 paint = mix(accent.rgb, signal_color.rgb, signal_color.a);
	vec3 base = mix(mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), COLOR.rgb)), paint, UV.x);
	ALBEDO = mix(base, vec3(1.0), pulse * UV.x * 0.25);
}
