shader_type canvas_item;
render_mode unshaded, blend_mul;
// Last layer of both light maps: rooms nobody on this side can look into sink into the dark.
uniform sampler2D sight : filter_linear;
uniform vec3 dark = vec3(0.4);
uniform float grain = 4.0;

void fragment() {
	vec2 size = vec2(textureSize(sight, 0));
	vec2 at = SCREEN_UV / SCREEN_PIXEL_SIZE / grain / size;
	vec2 d = 1.15 / size;              // the edge of what one sees is soft
	float v = texture(sight, at).r * 0.2 + (texture(sight, at + d).r + texture(sight, at - d).r + texture(sight, at + vec2(d.x, -d.y)).r + texture(sight, at + vec2(-d.x, d.y)).r) * 0.2;
	COLOR = vec4(mix(dark, vec3(1.0), smoothstep(0.0, 1.0, v)), 1.0);
}
