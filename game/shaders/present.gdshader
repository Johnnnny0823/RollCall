shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Puts the texel picture on the window: whole-number scaling, a sub-texel scroll carried by
// the node position, and grading. Pixels marked in the alpha channel belong to what the
// camera follows and are placed to the nearest window pixel instead of the nearest texel.
uniform sampler2D world : filter_nearest;
uniform vec2 texels = vec2(640.0, 360.0);
uniform float zoom = 2.0;
uniform vec2 mover = vec2(0.0);
uniform vec3 tint = vec3(1.0);
uniform vec3 lift = vec3(0.0);
uniform float contrast = 0.0;
uniform float colorful = 1.0;
uniform float vignette = 0.2;
uniform vec3 flash = vec3(0.0);
uniform float dark = 0.0;
uniform float hurt = 0.0;
uniform float far = 0.0;             // looking down from a window: bluer and darker toward the edges
// People who must never get lost behind the scenery: the player and whoever is with them.
uniform sampler2D sheet_a : filter_nearest;
uniform sampler2D sheet_b : filter_nearest;
uniform sampler2D sheet_c : filter_nearest;
uniform sampler2D sheet_d : filter_nearest;
uniform vec4 ghost[4];        // corner of their frame in the picture, how covered, 1 when mirrored
uniform vec2 ghost_cell[4];   // corner of that frame in their sheet

float solid(sampler2D sheet, vec2 p, int i) {
	vec2 q = p - ghost[i].xy;
	if (q.x < 0.0 || q.y < 0.0 || q.x >= 32.0 || q.y >= 42.0) {
		return 0.0;
	}
	q.x = ghost[i].w > 0.5 ? 31.0 - q.x : q.x;
	return step(0.4, texelFetch(sheet, ivec2(ghost_cell[i] + q), 0).a);
}

vec3 behind(vec3 c, sampler2D sheet, vec2 p, int i, vec3 ink) {
	if (ghost[i].z <= 0.0 || solid(sheet, p, i) < 0.5) {
		return c;
	}
	float core = solid(sheet, p + vec2(1.0, 0.0), i) * solid(sheet, p - vec2(1.0, 0.0), i) * solid(sheet, p + vec2(0.0, 1.0), i) * solid(sheet, p - vec2(0.0, 1.0), i);
	return mix(c, ink, mix(0.92, 0.42, core) * ghost[i].z);
}

void fragment() {
	vec2 q = floor(UV * texels * zoom);
	vec2 t = floor(q / zoom);
	ivec2 last = ivec2(texels) - 1;
	vec4 c = texelFetch(world, clamp(ivec2(t), ivec2(0), last), 0);
	if (mover != vec2(0.0)) {
		vec4 h = texelFetch(world, clamp(ivec2(floor((q - mover) / zoom)), ivec2(0), last), 0);
		if (h.a < 0.75 || c.a < 0.75) {
			c = h;
		}
	}
	vec3 o = c.rgb;
	if (c.a > 0.97) {
		vec2 own = floor((q - mover) / zoom);
		o = behind(o, sheet_a, own, 0, vec3(1.0, 0.72, 0.34));
		o = behind(o, sheet_b, t, 1, vec3(0.62, 0.78, 1.0));
		o = behind(o, sheet_c, t, 2, vec3(0.55, 0.92, 0.72));
		o = behind(o, sheet_d, t, 3, vec3(1.0, 0.93, 0.80));
	}
	float grey = dot(o, vec3(0.299, 0.587, 0.114));
	o = max(mix(vec3(grey), o, colorful) * tint + lift * (1.0 - o), vec3(0.0));
	o = mix(o, o * o * (3.0 - 2.0 * o), contrast);
	vec2 m = (t + 0.5) / texels - 0.5;
	float v = m.x * m.x + m.y * m.y * 0.7;
	o *= 1.0 - vignette * smoothstep(0.08, 0.42, v);
	o *= mix(vec3(1.0), vec3(0.34, 0.44, 0.66), far * (0.18 + 0.82 * smoothstep(0.03, 0.30, v)));
	o = mix(o, vec3(0.42, 0.05, 0.07), hurt * 0.8 * smoothstep(0.13, 0.46, v));
	COLOR = vec4((o + flash) * (1.0 - dark), 1.0);
}
