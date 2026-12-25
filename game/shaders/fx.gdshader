shader_type canvas_item;
render_mode unshaded;
// Particles that catch the light of the floor they are over.
uniform sampler2D light_floor : filter_nearest;
uniform vec3 sun_color = vec3(0.0);

void fragment() {
	vec2 size = vec2(textureSize(light_floor, 0));
	vec3 lit = texture(light_floor, SCREEN_UV / SCREEN_PIXEL_SIZE / size).rgb * 2.0;
	COLOR = vec4(COLOR.rgb * (lit + sun_color * 0.7), COLOR.a);
}
