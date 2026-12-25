shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Light that ignores the lighting, on something the camera may be following.
uniform float mark = 1.0;

void fragment() {
	if (COLOR.a < 0.5) {
		discard;
	}
	COLOR.a = mark;
}
