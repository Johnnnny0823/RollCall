// Shared by every stage shader. World units are texels: one unit is one drawn pixel. The pictures
// of the campus (paint, wet, sun) have one texel per unit too, so they are read with texelFetch and
// no shader has to know how large the campus is.

float hash1(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

float hash2(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise1(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(hash1(i), hash1(i + 1.0), f * f * (3.0 - 2.0 * f));
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec3 soft(vec3 c) {
	// Bright things keep their stripes instead of clipping to one flat white.
	vec3 over = max(c - 0.80, vec3(0.0));
	return min(c, vec3(0.80)) + 0.20 * (1.0 - exp(-over / 0.20));
}

float bayer4(vec2 p) {
	ivec2 i = ivec2(mod(p, 4.0));
	int b[16] = {0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5};
	return (float(b[i.y * 4 + i.x]) + 0.5) / 16.0;
}
