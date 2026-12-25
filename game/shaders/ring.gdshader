shader_type canvas_item;
render_mode unshaded;
// A sound spreading over the ground. The node is a unit square scaled to the ring's radius.
#include "res://shaders/common.gdshaderinc"

uniform int style = 0;   // 0 dotted: people and things, 1 zigzag: infected, 2 wide band: the song
varying vec2 wp;
varying flat vec2 mid;
varying flat float rad;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	mid = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	rad = MODEL_MATRIX[0][0] * 0.5 - 2.0;
}

void fragment() {
	vec2 d = floor(wp) + 0.5 - mid;
	float l = length(d);
	float a = atan(d.y, d.x);
	float on = 0.0;
	if (style == 0) {
		float n = max(6.0, floor(rad * 1.05));
		on = step(abs(l - rad), 0.55) * step(fract(a / 6.2831853 * n), 0.42);
	} else if (style == 1) {
		float n = max(8.0, floor(rad * 0.45));
		float saw = abs(fract(a / 6.2831853 * n) * 2.0 - 1.0);
		on = step(abs(l - rad + saw * 5.0 - 2.5), 0.8);
	} else {
		float edge = step(abs(l - rad), 1.0);
		float inner = step(abs(l - rad + 7.0), 0.5) * 0.7;
		float body = smoothstep(rad - 46.0, rad, l) * step(l, rad);
		on = max(max(edge, inner), body * 0.34 * step(bayer4(floor(wp)), body * 0.8));
	}
	COLOR = vec4(COLOR.rgb, COLOR.a * on);
}
