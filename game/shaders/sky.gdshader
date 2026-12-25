shader_type canvas_item;
render_mode unshaded, blend_disabled;
// First layer of both light maps: what the sky gives, dimmer the deeper indoors.
#include "res://shaders/common.gdshaderinc"

uniform sampler2D info : filter_nearest;
uniform sampler2D depth_map : filter_linear;
uniform vec3 open_air = vec3(0.6);
uniform vec3 indoors = vec3(0.4);
uniform float clock = 0.0;
uniform float clouds = 0.1;

varying vec2 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 p = floor(wp) + 0.5;
	float roof = texelFetch(info, ivec2(max(p, vec2(0.0)) / 16.0), 0).a;
	float reach = roof > 0.75 ? texture(depth_map, p / (vec2(textureSize(depth_map, 0)) * 16.0)).r : 1.0;
	// slow, wide clouds keep large floors from looking like one flat colour
	float cloud = noise2(p * vec2(0.0062, 0.0088) + vec2(clock * 0.021, clock * 0.008)) - 0.5;
	COLOR = vec4(mix(indoors, open_air * (1.0 + cloud * 2.0 * clouds), reach) * 0.5, 1.0);
}
