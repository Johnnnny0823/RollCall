shader_type canvas_item;
render_mode unshaded, blend_add;
// A flattened silhouette written into one channel of the shadow mask.
instance uniform vec4 cast = vec4(1.0, 0.0, 0.0, 1.0);
instance uniform float tall = 40.0;

varying float up;

void vertex() {
	up = -VERTEX.y;
}

void fragment() {
	float a = step(0.4, COLOR.a);
	float far = clamp(up / max(tall, 1.0), 0.0, 1.0);
	COLOR = vec4(cast.rgb * (a * cast.a * (1.0 - 0.45 * far * far)), 1.0);
}
