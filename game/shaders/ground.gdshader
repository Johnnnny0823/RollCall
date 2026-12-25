shader_type canvas_item;
render_mode unshaded, blend_disabled;
// The painted campus. Floors take the floor light with shadows, wall faces take whatever
// light reaches the floor in front of them, wall tops only see the sky.
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/sun.gdshaderinc"

uniform sampler2D paint : filter_nearest;
uniform sampler2D light_face : filter_nearest;
uniform sampler2D light_floor : filter_nearest;
uniform sampler2D shade : filter_nearest;
uniform sampler2D info : filter_nearest;
uniform sampler2D wet : filter_nearest;
uniform sampler2D arrows : filter_nearest;     // paint that glows, cut out of the old quad
uniform vec2 arrows_at = vec2(0.0);
uniform float sun_shadows = 1.0;
uniform float clock = 0.0;
uniform float film = 0.0;
uniform float pool = 0.0;
uniform float rain = 0.0;
uniform vec3 mirror = vec3(0.3);
uniform vec3 panes[16];
uniform float arrow_glow = 0.0;
uniform vec4 streak[8];
uniform vec3 streak_color[8];
uniform int streaks = 0;
uniform vec4 socket[2];

varying vec2 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

vec3 light_streaks(vec2 p) {
	// Lamps mirrored in wet ground: long broken strokes running toward the viewer.
	vec3 sum = vec3(0.0);
	for (int i = 0; i < streaks; i++) {
		vec2 d = p - streak[i].xy;
		float len = streak[i].w;
		if (d.y < 0.0 || d.y > len) {
			continue;
		}
		float v = d.y / len;
		float fi = float(i);
		float wob = (noise1(p.y * 0.45 + clock * 2.4 + fi * 9.0) - 0.5) * (2.0 + d.y * 0.09);
		float x = (d.x + wob) / (streak[i].z + d.y * 0.045);
		float body = clamp(1.0 - x * x, 0.0, 1.0);
		float dash = step(v * 0.85, noise1(floor(p.y / 2.0) * 1.7 + floor(clock * 6.0) * 3.1 + fi * 5.0));
		sum += streak_color[i] * (body * mix(0.35, 1.0, dash) * (1.0 - v));
	}
	return sum;
}

vec2 drops(vec2 p, float size, float rate, float share) {
	// x: ring on standing water, y: the crown of a drop hitting hard ground
	vec2 c = floor(p / size);
	float t = clock * rate + hash2(c + 3.7) * 17.0;
	float n = floor(t);
	if (hash2(c + vec2(n * 0.37, 7.0)) > share) {
		return vec2(0.0);
	}
	vec2 o = floor((c + 0.2 + 0.6 * vec2(hash2(c + n * 1.3), hash2(c.yx + n * 2.1 + 5.0))) * size) + 0.5;
	float age = fract(t);
	vec2 d = p - o;
	float ring = step(abs(length(d * vec2(1.0, 1.35)) - 0.6 - age * size * 0.42), 0.5) * (1.0 - age);
	float f = floor(age * 9.0);
	float crown = 0.0;
	if (f < 3.0) {
		float ax = abs(d.x);
		crown = f < 1.0 ? step(length(d), 0.6) : step(abs(ax - f), 0.1) * step(abs(d.y + f - 1.0), 0.1);
	}
	return vec2(ring, crown * (1.0 - age));
}

void fragment() {
	vec2 p = floor(wp) + 0.5;
	ivec2 px = ivec2(p);
	ivec2 cell = px / 16;
	ivec2 whole = textureSize(paint, 0);
	if (p.x < 0.0 || p.y < 0.0 || px.x >= whole.x || px.y >= whole.y) {
		COLOR = vec4(0.071, 0.059, 0.102, 1.0);
	} else {
		vec4 k = texelFetch(info, cell, 0);
		int kind = int(k.r * 255.0 + 0.5);
		vec3 base = texelFetch(paint, px, 0).rgb;
		vec2 here = SCREEN_UV / SCREEN_PIXEL_SIZE;
		vec2 size = vec2(textureSize(light_floor, 0));
		float s = sunlit(p);
		vec3 c;
		if (kind == 1) {
			float foot = float(cell.y) * 16.0 + k.g * 255.0 * 16.0;
			vec2 at = (here + vec2(0.0, foot + 1.5 - p.y)) / size;
			vec3 lit = texture(light_face, at).rgb * 2.0;
			s *= 1.0 - texture(shade, at).r * sun_shadows * 0.7;
			c = base * (lit + sun_color * s);
			int g = int(k.b * 255.0 + 0.5);
			if (g > 0 && base.b - base.r > 0.16 && base.g < 0.5) {
				// glass: catches the sky, glows when the room behind it is lit
				vec3 on = panes[g];
				c = c * 1.05 + mirror * 0.10;
				c = mix(c, on * (0.72 + base.g), clamp(max(on.r, max(on.g, on.b)), 0.0, 1.0));
			}
		} else {
			vec3 lit = texture(light_floor, here / size).rgb * 2.0;
			s *= 1.0 - texture(shade, here / size).r * sun_shadows;
			vec3 total = lit + sun_color * s;
			if (kind != 2 && film + pool > 0.0) {
				float w = texelFetch(wet, px, 0).r;
				float soak = step(0.04, w) * film;
				float cut = 1.06 - pool * 0.64;
				float pud = step(cut, w);
				float grey = dot(base, vec3(0.3, 0.5, 0.2));
				base = mix(base, mix(vec3(grey), base, 1.28) * 0.76, soak);
				c = base * total;
				float sheen = noise2(p * vec2(0.09, 0.22) + vec2(clock * 0.15, 0.0));
				c += mirror * soak * 0.10 * smoothstep(0.45, 0.9, sheen);
				if (pud > 0.5) {
					vec3 deep = base * total * 0.42 + mirror * (0.34 + 0.12 * step(0.62, noise2(p * vec2(0.13, 0.5) + clock * 0.4)));
					c = mix(c, deep, 0.88);
					if (texelFetch(wet, max(px - ivec2(0, 1), ivec2(0)), 0).r < cut) {
						c *= 0.7;
					}
					if (texelFetch(wet, min(px + ivec2(0, 1), whole - 1), 0).r < cut) {
						c += mirror * 0.28;
					}
				}
				c += light_streaks(p) * (soak * 0.34 + pud * 0.95);
				if (rain > 0.0 && k.a < 0.25 && w > 0.0) {
					vec2 a = drops(p, 17.0, 1.4, rain * 0.55);
					vec2 b = drops(p + vec2(41.0, 23.0), 25.0, 1.1, rain * 0.7);
					vec3 glint = mirror * 0.75 + total * 0.16;
					c += glint * (pud > 0.5 ? (a.x + b.x) * 0.75 : (a.y + b.y) * 0.9);
				}
			} else {
				c = base * total;
				int g = int(k.b * 255.0 + 0.5);
				if (kind == 2 && g > 0 && base.b - base.r > 0.16) {
					c = mix(c, panes[g] * (0.5 + base.g), clamp(max(panes[g].r, panes[g].b), 0.0, 1.0));
				}
			}
			ivec2 at = px - ivec2(arrows_at);
			if (arrow_glow > 0.0 && at.x >= 0 && at.y >= 0 && at.x < textureSize(arrows, 0).x && at.y < textureSize(arrows, 0).y) {
				// evacuation arrows are painted with paint that glows in the dark
				float g = texelFetch(arrows, at, 0).r;
				c = max(c, (step(0.75, g) * vec3(0.50, 0.84, 0.60) + step(0.25, g) * step(g, 0.75) * vec3(0.04, 0.25, 0.17)) * arrow_glow);
			}
			for (int i = 0; i < 2; i++) {
				if (socket[i].z > 0.0) {
					vec2 d = p - socket[i].xy + vec2(0.0, 1.5);
					float inside = step(abs(d.x), 17.5) * step(abs(d.y), 9.5);
					float yellow = step(distance(base, vec3(0.941, 0.753, 0.298)), 0.22) * step(abs(d.x + -4.0), 30.0) * step(abs(d.y), 14.0);
					c += vec3(0.42, 0.3, 0.08) * inside * socket[i].z * 0.55;
					c = mix(c, vec3(1.0, 0.9, 0.5), yellow * socket[i].z);
				}
			}
		}
		COLOR = vec4(soft(c), 1.0);
	}
}
