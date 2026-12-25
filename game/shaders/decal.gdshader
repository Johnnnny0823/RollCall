shader_type canvas_item;
render_mode unshaded;
// Things that lie flat on the floor and stay there: they take the light the floor takes.
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/sun.gdshaderinc"

uniform sampler2D light_floor : filter_nearest;
uniform sampler2D shade : filter_nearest;
uniform float sun_shadows = 1.0;

varying vec2 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 at = SCREEN_UV / SCREEN_PIXEL_SIZE / vec2(textureSize(light_floor, 0));
	vec3 lit = texture(light_floor, at).rgb * 2.0;
	float s = sunlit(wp) * (1.0 - texture(shade, at).r * sun_shadows);
	COLOR = vec4(soft(COLOR.rgb * (lit + sun_color * s)), COLOR.a);
}
