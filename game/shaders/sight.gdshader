shader_type canvas_item;
render_mode unshaded, blend_disabled;
// What can be seen from one point, one texel for four of the picture. Only rooms of the new
// buildings ask for it (green of the wall grid); the blue of a door cell says how far it is shut.
uniform sampler2D walls : filter_nearest;
uniform sampler2D info : filter_nearest;
uniform vec2 from;

varying vec2 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float see(vec2 a, vec2 b) {
	vec2 d = b - a;
	ivec2 c = ivec2(floor(a / 16.0));
	ivec2 e = ivec2(floor(b / 16.0));
	ivec2 s = ivec2(d.x > 0.0 ? 1 : -1, d.y > 0.0 ? 1 : -1);
	vec2 len = max(abs(d), vec2(0.0001));
	vec2 inv = 16.0 / len;
	vec2 t = vec2(d.x > 0.0 ? float(c.x + 1) * 16.0 - a.x : a.x - float(c.x) * 16.0,
			d.y > 0.0 ? float(c.y + 1) * 16.0 - a.y : a.y - float(c.y) * 16.0) / len;
	float v = 1.0;
	for (int i = 0; i < 90; i++) {
		if (c == e || min(t.x, t.y) >= 1.0) {
			break;
		}
		if (t.x < t.y) {
			c.x += s.x;
			t.x += inv.x;
		} else {
			c.y += s.y;
			t.y += inv.y;
		}
		if (c == e) {
			break;                          // a wall or a door leaf is seen by whoever sees as far as it
		}
		vec4 w = texelFetch(walls, c, 0);
		if (w.r > 0.6) {
			return 0.0;
		}
		v = min(v, 1.0 - w.b);
	}
	return v;
}

void fragment() {
	vec2 p = max(wp, vec2(0.0));
	ivec2 cell = min(ivec2(p / 16.0), textureSize(walls, 0) - 1);
	float v = 1.0;
	if (texelFetch(walls, cell, 0).g > 0.5) {
		vec4 k = texelFetch(info, cell, 0);
		int kind = int(k.r * 255.0 + 0.5);
		if (kind == 2) {
			v = 0.62;                       // wall tops belong to both sides
		} else {
			if (kind == 1) {                // a wall face is seen by whoever sees the floor below it
				p.y = (float(cell.y) + k.g * 255.0) * 16.0 + 4.0;
			}
			v = see(from, p);
		}
	}
	COLOR = vec4(v, v, v, 1.0);
}
