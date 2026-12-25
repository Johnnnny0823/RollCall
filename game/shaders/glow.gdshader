shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// Added light that leaves the alpha channel (the mover mark) alone.
void fragment() {
	COLOR = vec4(COLOR.rgb * COLOR.a, 0.0);
}
