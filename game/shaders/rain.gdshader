shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// Falling rain over open ground. Roofed rooms are drawn cut open, so no rain is drawn there.
#include "res://shaders/common.gdshaderinc"

uniform sampler2D light_floor : filter_nearest;
uniform sampler2D info : filter_nearest;
uniform float clock = 0.0;
uniform float rain = 0.0;
uniform float slant = 0.2;
uniform vec3 tint = vec3(0.62, 0.76, 0.96);
uniform vec4 region = vec4(-1e6, -1e6, 2e6, 2e6);      // beyond the storey the picture is on there is only open air

varying vec2 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float layer(vec2 p, float seed, float wide, float tall, float speed, float len, float share) {
	float x = p.x + p.y * slant;
	float col = floor(x / wide);
	float h = hash1(col + seed * 31.0);
	float y = p.y - clock * speed * (0.85 + 0.3 * h) + h * 977.0;
	float n = floor(y / tall);
	if (hash2(vec2(col, n) + seed) > share) {
		return 0.0;
	}
	float lane = floor(hash2(vec2(col + 0.5, n) + seed * 3.0) * wide);
	float on = step(abs(floor(x) - col * wide - lane), 0.1);
	float v = fract(y / tall) * tall;
	return on * step(tall - len, v) * smoothstep(tall - len, tall, v);
}

void fragment() {
	vec2 p = floor(wp) + 0.5;
	bool out_there = p.x < region.x || p.y < region.y || p.x > region.x + region.z || p.y > region.y + region.w;
	if (rain <= 0.0 || (!out_there && texelFetch(info, ivec2(p / 16.0), 0).a > 0.25)) {
		discard;
	}
	float a = layer(p, 1.0, 5.0, 74.0, 430.0, 13.0, rain * 0.85) * 0.55;
	a += layer(p, 2.0, 7.0, 96.0, 520.0, 19.0, rain * 0.8) * 0.75;
	a += layer(p, 3.0, 4.0, 58.0, 340.0, 8.0, rain * 0.7) * 0.32;
	vec2 size = vec2(textureSize(light_floor, 0));
	vec3 lit = texture(light_floor, SCREEN_UV / SCREEN_PIXEL_SIZE / size).rgb * 2.0;
	lit = out_there ? vec3(0.42, 0.48, 0.66) : lit;
	COLOR = vec4(tint * (0.10 + lit * 0.62) * clamp(a, 0.0, 1.0) * (0.55 + 0.35 * rain), 0.0);
}
