shader_type canvas_item;
render_mode unshaded, blend_add;
// One lamp drawn into a light map. Every lit texel walks the tile grid back to the lamp,
// so walls, windows and sliding doors block light exactly where they stand.
// floor_pass: light on the ground, with character shadows cut out.
// otherwise: light on things that face the camera, weaker when the lamp is behind them.
#include "res://shaders/common.gdshaderinc"

uniform sampler2D walls : filter_nearest;
uniform sampler2D shade : filter_nearest;
uniform vec2 at;
uniform float radius = 100.0;
uniform float core = 40.0;
uniform vec3 color = vec3(1.0);
uniform vec3 channel = vec3(0.0);
uniform bool floor_pass = true;
uniform float behind = 0.3;
uniform vec2 beam = vec2(0.0);
uniform float beam_back = 1.0;
uniform vec2 box = vec2(0.0);
uniform vec4 leaf[4];
uniform vec4 leaf_pass = vec4(0.0);
uniform int leaves = 0;

varying vec2 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hits(vec2 a, vec2 d, vec4 r) {
	vec2 inv = 1.0 / (abs(d) + 0.0001) * sign(d + 0.00001);
	vec2 t0 = (r.xy - a) * inv;
	vec2 t1 = (r.xy + r.zw - a) * inv;
	vec2 lo = min(t0, t1);
	vec2 hi = max(t0, t1);
	return max(lo.x, max(lo.y, 0.0)) < min(hi.x, min(hi.y, 1.0)) ? 1.0 : 0.0;
}

float reach(vec2 a, vec2 b) {
	vec2 d = b - a;
	ivec2 c = ivec2(floor(a / 16.0));
	ivec2 e = ivec2(floor(b / 16.0));
	if (texelFetch(walls, c, 0).r > 0.6) {
		return 0.0;
	}
	ivec2 s = ivec2(d.x > 0.0 ? 1 : -1, d.y > 0.0 ? 1 : -1);
	vec2 len = max(abs(d), vec2(0.0001));
	vec2 inv = 16.0 / len;
	vec2 t = vec2(d.x > 0.0 ? float(c.x + 1) * 16.0 - a.x : a.x - float(c.x) * 16.0,
			d.y > 0.0 ? float(c.y + 1) * 16.0 - a.y : a.y - float(c.y) * 16.0) / len;
	float v = 1.0;
	for (int i = 0; i < 48; i++) {
		if (c == e || min(t.x, t.y) >= 1.0) {       // the second test matters for lamps on a tile corner
			break;
		}
		if (t.x < t.y) {
			c.x += s.x;
			t.x += inv.x;
		} else {
			c.y += s.y;
			t.y += inv.y;
		}
		float w = texelFetch(walls, c, 0).r;
		if (w > 0.6) {
			return 0.0;
		}
		if (w > 0.1) {
			v = min(v, 0.7);
		}
	}
	for (int i = 0; i < leaves; i++) {
		if (hits(a, d, leaf[i]) > 0.5) {
			v = min(v, leaf_pass[i]);
		}
	}
	return v;
}

void fragment() {
	vec2 p = floor(wp) + 0.5;
	vec2 d = p - at;
	vec2 q = box.x > 0.0 ? max(abs(d) - box, 0.0) : d;
	float l = length(q);
	float k = clamp(1.0 - (l * l) / (radius * radius), 0.0, 1.0);
	float f = k * k / (1.0 + (l * l) / (core * core));
	if (beam != vec2(0.0)) {
		float c = dot(d / max(length(d), 1.0), beam);
		f *= mix(beam_back, 1.0, smoothstep(-0.35, 0.45, c + (1.0 - smoothstep(0.0, 16.0, length(d))) * 0.6));
	}
	if (f > 0.002) {
		f *= reach(p, at);
	}
	if (floor_pass) {
		vec3 s = texture(shade, SCREEN_UV).rgb;
		f *= 1.0 - 0.9 * clamp(dot(s, channel), 0.0, 1.0);
	} else {
		f *= mix(behind, 1.0, smoothstep(-16.0, 24.0, at.y - p.y));
	}
	COLOR = vec4(color * f * 0.5, 1.0);
}
