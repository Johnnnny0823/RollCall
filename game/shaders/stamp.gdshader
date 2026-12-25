shader_type canvas_item;
render_mode unshaded, blend_add;
// Adds a finished light picture (the mains lighting, painted once) to a light map.
uniform sampler2D baked : filter_nearest;
uniform vec3 level = vec3(1.0);

void fragment() {
	COLOR = vec4(texture(baked, UV).rgb * level, 1.0);
}
