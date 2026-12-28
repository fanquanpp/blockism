shader_type canvas_item;
render_mode blend_mix, unshaded;

// Light and dark fibres are printed over the canvas, without reading screen data.
// UV and grain are fixed to the sheet. The travelling fold alone eases between acts.
uniform sampler2D stock : repeat_enable, filter_linear;
uniform float weight : hint_range(0, 0.3) = 0.12;
uniform bool rich = false;
uniform vec2 source = vec2(0.73, 0.38);
uniform vec3 sunlight : source_color = vec3(1.0, 0.84, 0.65);
uniform float fold = -1.0;
uniform float brightness = 1.0;

void fragment() {
	vec2 px = FRAGCOORD.xy;
	vec2 grain_uv = px * (1.0 / 288.0);
	float primary = texture(stock, grain_uv).r - 0.5;
	float fibre = primary;
	if (rich) {
		vec2 other_axis = vec2(grain_uv.y, -grain_uv.x);
		fibre += (texture(stock, other_axis * 0.38).r - 0.5) * 0.48;
	}
	vec2 d = SCREEN_UV - source;
	d.x *= SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float halo = max(1.0 - dot(d, d) * 3.4, 0.0);
	float shaft = max(0.0, 1.0 - abs(d.x + 0.56*d.y)*4.4);
	// Cross-lit ridges read as fibres without changing the palette of the sky.
	float relief = 0.0;
	if (rich) {
		float flank = texture(stock, grain_uv + vec2(0.0034, -0.0034)).r;
		relief = clamp((flank-0.5-primary)*0.018,-0.009,0.009);
	}
	float light = (0.022 * halo * halo + 0.011 * shaft * shaft) * brightness + relief;
	float ridge = SCREEN_UV.x - SCREEN_UV.y * 0.21 - fold;
	float turn = 1.0 - smoothstep(0.0, 0.14, abs(ridge));
	float crease = 1.0-smoothstep(0.0,0.009,abs(ridge));
	float exposure = weight*fibre*(1.0-0.24*halo) + light + crease*0.023
		+ turn*turn*(ridge > 0.0 ? -0.038 : 0.031);
	vec3 tint = mix(vec3(1.0, 0.95, 0.87), sunlight, halo * 0.30);
	COLOR = vec4(exposure > 0.0 ? tint : vec3(0.026, 0.022, 0.05), abs(exposure));
}
