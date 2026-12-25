shader_type canvas_item;
render_mode unshaded;
// Upside-down copies of people and things, visible only where water stands on the ground.
#include "res://shaders/common.gdshaderinc"

uniform sampler2D light_face : filter_nearest;
uniform sampler2D wet : filter_nearest;
uniform float clock = 0.0;
uniform float film = 0.0;
uniform float pool = 0.0;
uniform vec3 water = vec3(0.7, 0.8, 1.0);

varying vec2 wp;
varying flat vec2 foot;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	foot = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 p = floor(wp) + 0.5;
	float down = max(p.y - foot.y, 0.0);
	float wob = floor((noise1(p.y * 0.6 + clock * 3.0) - 0.5) * (1.0 + down * 0.09) * 2.0 + 0.5);
	vec4 t = texture(TEXTURE, UV + vec2(wob * TEXTURE_PIXEL_SIZE.x, 0.0));
	float w = texelFetch(wet, ivec2(max(p, vec2(0.0))), 0).r;
	float pud = step(1.06 - pool * 0.64, w);
	float soak = step(0.04, w) * film;
	vec2 here = SCREEN_UV / SCREEN_PIXEL_SIZE;
	vec2 size = vec2(textureSize(light_face, 0));
	vec3 lit = texture(light_face, (here + vec2(0.0, foot.y + 1.5 - wp.y)) / size).rgb * 2.0;
	float fade = 1.0 - smoothstep(10.0, 60.0, down);
	COLOR = vec4(t.rgb * lit * water, t.a * COLOR.a * (pud * 0.62 + soak * (1.0 - pud) * 0.16) * fade);
}
