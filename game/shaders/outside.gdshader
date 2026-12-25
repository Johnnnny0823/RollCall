shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Whatever lies beyond the region the camera is in. The storeys are kept side by side on one grid,
// so nothing of the picture may show there: darkness around the open ground, and around an upper
// storey the campus far below it, in the haze of the day or the blue of the night.
uniform sampler2D paint : filter_nearest;
uniform vec4 region;             // corner and size in world pixels
uniform vec2 below = vec2(0.0);  // from a place on this storey to the ground under it
uniform float height = 0.0;      // how far the ground lies down, in pixels of wall; 0 = we are on it
uniform vec3 light = vec3(0.5);
uniform vec3 haze = vec3(0.5);
uniform vec3 plain = vec3(-1.0); // a flat colour instead, for tests

varying vec2 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 p = floor(wp) + 0.5;
	vec2 hi = region.xy + region.zw;
	if (p.x > region.x && p.y > region.y && p.x < hi.x && p.y < hi.y) {
		discard;
	}
	vec3 c = vec3(0.071, 0.059, 0.102);
	if (height > 0.0) {
		vec2 off = max(max(region.xy - p, p - hi), vec2(0.0));
		float away = length(off);
		vec2 q = p + below;
		float veil = 0.42;
		if (p.y > hi.y) {
			float d = p.y - hi.y;
			if (d < height) {        // the storeys under this one show their front
				q.y = hi.y + below.y - 32.0 + mod(d, 32.0);
				veil = 0.30;
				if (p.x < region.x || p.x > hi.x) {
					q.y = hi.y + below.y + d;
				}
			} else {
				q.y = hi.y + below.y + d - height;
			}
		}
		vec3 far = texelFetch(paint, clamp(ivec2(q), ivec2(0), textureSize(paint, 0) - 1), 0).rgb * light;
		c = mix(far, haze, veil + 0.35 * smoothstep(0.0, 160.0, away));
		c *= mix(0.62, 1.0, smoothstep(0.0, 14.0, away));      // the edge of the building throws a shadow
		c *= 1.0 - 0.75 * smoothstep(60.0, 260.0, p.y > hi.y ? max(off.x, 0.0) : away);
	}
	COLOR = vec4(mix(c, plain, step(0.0, plain.x)), 1.0);
}
