shader_type canvas_item;
render_mode unshaded;
// One bright texel around the current target. The node shows the sprite's region grown by one.
instance uniform vec4 region = vec4(0.0);     // the real sprite rectangle in its sheet, in texels
uniform vec4 ink : source_color = vec4(1.0, 0.95, 0.72, 1.0);

float inside(vec2 px) {
	return px.x < region.x || px.y < region.y || px.x >= region.x + region.z || px.y >= region.y + region.w ? 0.0 : 1.0;
}

// A macro, because the compatibility renderer cannot hand TEXTURE to a function.
#define SOLID(p) (inside(p) * step(0.4, texture(TEXTURE, (p) * TEXTURE_PIXEL_SIZE).a))

void fragment() {
	vec2 px = floor(UV / TEXTURE_PIXEL_SIZE) + 0.5;
	float me = SOLID(px);
	float near = SOLID(px + vec2(1.0, 0.0)) + SOLID(px - vec2(1.0, 0.0)) + SOLID(px + vec2(0.0, 1.0)) + SOLID(px - vec2(0.0, 1.0));
	COLOR = vec4(ink.rgb, ink.a * (1.0 - me) * step(0.5, near));
}
