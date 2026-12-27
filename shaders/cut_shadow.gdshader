shader_type canvas_item;
render_mode unshaded, blend_mix;

// Soft occlusion between the printed skyline and the near paper scenery.
// No screen copy, temporal noise or camera shake.
uniform vec2 sun = vec2(0.6, 0.4);
uniform float depth : hint_range(0.0, 0.6) = 0.30;
uniform vec3 tint : source_color = vec3(0.035,0.042,0.074);
void fragment() {
	vec2 d = UV - sun;
	d.x *= SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float soft = smoothstep(0.08, 0.86, length(d));
	float base = smoothstep(0.46, 1.1, UV.y);
	float slit = abs(d.x + 0.43*d.y);
	float beam = smoothstep(0.025, 0.22, slit) * (1.0-smoothstep(0.25,0.62,slit));
	float side = smoothstep(0.36,0.56,abs(UV.x-0.5));
	float contact = max(0.0,0.75*base+0.26*soft+0.22*side-0.16*beam);
	COLOR = vec4(tint, contact * depth);
}
