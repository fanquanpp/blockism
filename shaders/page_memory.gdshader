shader_type canvas_item;
render_mode unshaded, blend_mix;

// The viewport alpha contains 3D coverage, not the opacity of the final image.
// Soften outgoing type as the next page takes focus. The weights sum to one.
varying float opacity;

void vertex() {
	opacity = COLOR.a;
}

void fragment() {
	vec2 d = TEXTURE_PIXEL_SIZE * (1.0 - opacity) * 4.0;
	vec3 ink = texture(TEXTURE, UV).rgb * 0.2;
	ink += texture(TEXTURE, UV + d).rgb * 0.2;
	ink += texture(TEXTURE, UV - d).rgb * 0.2;
	ink += texture(TEXTURE, UV + vec2(d.x, -d.y)).rgb * 0.2;
	ink += texture(TEXTURE, UV + vec2(-d.x, d.y)).rgb * 0.2;
	COLOR = vec4(ink, opacity);
}
