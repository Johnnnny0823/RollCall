shader_type canvas_item;
render_mode unshaded, blend_mul;
// The dark patch under feet and wheels. mark < 1 when it belongs to what the camera follows.
uniform float mark = 1.0;

void fragment() {
	COLOR = vec4(vec3(1.0 - COLOR.a), COLOR.a > 0.02 ? mark : 1.0);
}
