shader_type canvas_item;
render_mode unshaded;
// Pieces of wall top drawn over people in a doorway. Lit exactly like the painted wall tops.
#include "res://shaders/common.gdshaderinc"

uniform sampler2D light_floor : filter_nearest;
uniform sampler2D sun : filter_nearest;
uniform vec3 sun_color = vec3(0.0);
instance uniform float beside = 30.0;     // from the middle of the opening to solid wall

varying vec2 wp;
varying flat vec2 foot;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	foot = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
}

void fragment() {
	// the light maps know the doorway below, not the wall that bridges it: borrow from next door
	vec2 wall = vec2(foot.x - beside, wp.y);
	vec2 here = SCREEN_UV / SCREEN_PIXEL_SIZE + wall - wp;
	vec3 lit = texture(light_floor, here / vec2(textureSize(light_floor, 0))).rgb * 2.0;
	COLOR = vec4(soft(COLOR.rgb * (lit + sun_color * texture(sun, wall / MAP).r)), COLOR.a);
}
