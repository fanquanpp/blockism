shader_type canvas_item;
render_mode unshaded, blend_mix;

// Local UV: head at 1, wake at 0. Each actor owns a material; no screen copy.
uniform vec4 pigment : source_color;
uniform vec4 edge : source_color;
uniform float strength : hint_range(0, 1);
uniform float phase;
uniform float direction;
uniform float burst;

void fragment() {
	float u = direction < 0.0 ? 1.0 - UV.x : UV.x;
	float y = UV.y*2.0-1.0;
	float aa = max(fwidth(y),0.004);
	float across = abs(y);
	float envelope = smoothstep(0.0,0.88,u)*(1.0-smoothstep(0.88,1.0,u));
	float wedge = 1.0-smoothstep(-aa,aa,across-(0.12+0.55*u));
	float notch = smoothstep(-aa,aa,u-0.32+0.55*across);
	float plane = wedge*notch*envelope;
	float crease = smoothstep(-aa,aa,y+0.32-0.43*u);
	float lane = y*3.4;
	float band = floor(lane);
	float streak = 1.0-smoothstep(0.055,0.055+aa*3.4,abs(fract(lane)-0.5));
	float wave = fract(u*1.36+phase+band*0.37);
	float glint = streak*smoothstep(0.42,0.95,wave)*envelope;
	float alpha = strength*(plane*(0.52+0.25*burst)+0.84*glint);
	vec3 dye = mix(pigment.rgb, edge.rgb, clamp(0.24*crease+glint,0.0,1.0));
	COLOR = vec4(dye,clamp(alpha,0.0,0.86));
}
