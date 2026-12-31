shader_type canvas_item;
render_mode unshaded;

uniform sampler2D grain : repeat_enable, filter_linear;
varying vec2 paper_uv;

void vertex() {
	// Local coordinates keep the fibres fixed through scrolling and wrapping.
	paper_uv = VERTEX / 768.0;
}

void fragment() {
	float fibre = texture(grain, paper_uv).r - 0.5;
	COLOR.rgb *= 1.0 + fibre * 0.32;
}

