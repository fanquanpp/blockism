shader_type canvas_item;
render_mode unshaded, blend_mix;

// Soft occlusion between the printed skyline and the near paper scenery.
// No screen copy, temporal noise or camera shake.
uniform vec2 sun = vec2(0.6, 0.4);
uniform float depth : hint_range(0.0, 0.6) = 0.30;
uniform vec3 tint : source_color = vec3(0.035,0.042,0.074);
uniform vec3 light_color : source_color = vec3(1.0,0.57,0.3);
void fragment() {
	vec2 d = UV - sun;
	d.x *= SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float radius = length(d);
	float soft = smoothstep(0.08, 0.86, radius);
	float base = smoothstep(0.46, 1.1, UV.y);
	float side = smoothstep(0.36,0.56,abs(UV.x-0.5));
	float contact = max(0.0,0.75*base+0.26*soft+0.22*side);
	// A warm, diffuse penumbra outside the printed solar disc.
	float outer = max(0.0,radius-0.188);
	float halo = exp(-outer*outer*46.0)*smoothstep(0.174,0.20,radius);
	float rim = 1.0-smoothstep(0.0,0.007,abs(radius-0.188));
	float haze = smoothstep(0.18,0.54,UV.y)*(1.0-smoothstep(0.54,0.81,UV.y));
	float glow = (0.06*halo+0.038*rim)*(1.0-base)+0.026*haze*(1.0-side);
	float shade = contact*depth;
	COLOR = vec4(mix(tint,light_color,glow/max(0.001,shade+glow)),shade+glow);
}
