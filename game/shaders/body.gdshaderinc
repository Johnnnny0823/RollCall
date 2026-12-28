// Everything that stands on the ground: lit by the light at its own feet, so a sprite never
// picks up light from the floor that happens to be drawn behind its head.
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/sun.gdshaderinc"

uniform sampler2D light_face : filter_nearest;
uniform sampler2D light_floor : filter_nearest;
uniform vec2 sun_dir = vec2(0.9, 0.5);
uniform int sun_mode = 0;               // 0 mask in place, 1 mask followed down the ray, 2 constant
uniform float sun_flat = 0.8;
uniform float eyes = 0.0;               // how much pale eye pixels ignore the dark
uniform float rim = 0.0;
instance uniform vec4 fx = vec4(0.0);   // flash, flat silhouette, red tell, extra light
instance uniform vec4 lamp_way = vec4(0.0, -1.0, 0.0, 0.0);   // one texel toward the strongest lamp, in sheet space; z: how deep in water

#ifdef MOVER
uniform float mark = 0.5;
#endif

varying vec2 wp;
varying flat vec2 foot;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	foot = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 t = COLOR;
	vec2 here = SCREEN_UV / SCREEN_PIXEL_SIZE;
	vec2 size = vec2(textureSize(light_face, 0));
	vec3 lit = texture(light_face, (here + vec2(0.0, foot.y + 1.5 - wp.y)) / size).rgb * 2.0;
	float s = sun_flat;
	if (sun_mode == 0) {
		s = sunlit(wp);
	} else if (sun_mode == 1) {
		float z = max(foot.y - wp.y, 0.0);
		s = sunlit(vec2(wp.x, foot.y) + sun_dir * z);
	}
	vec3 c = t.rgb * (lit + sun_color * s + fx.w);
	c = soft(c);
	float open = texture(TEXTURE, UV + lamp_way.xy * TEXTURE_PIXEL_SIZE).a;
	float edge = step(0.5, t.a) * step(open, 0.4);
	if (rim > 0.0) {
		vec3 back = texture(light_floor, (here + vec2(0.0, foot.y - 5.0 - wp.y)) / size).rgb * 2.0;
		c += max(back - lit, vec3(0.0)) * edge * rim;
	}
	if (eyes > 0.0) {
		vec3 raw = texture(TEXTURE, UV).rgb;
		c = mix(c, raw, step(distance(raw, vec3(0.918, 0.965, 0.847)), 0.07) * eyes);
	}
	c = mix(c, mix(vec3(0.05, 0.045, 0.085), vec3(0.62, 0.42, 0.22), edge * 0.7), fx.y);
	if (distance(t.rgb, vec3(0.918, 0.965, 0.847)) < 0.03) {      // the eyes of the infected keep a little light, behind glass too
		c = max(c, vec3(0.50, 0.58, 0.40) * mix(0.75, 1.15, fx.y));
	}
	if (lamp_way.z > 0.0 && wp.y > foot.y - 1.0) {               // where the water meets them
		c = mix(c, vec3(0.62, 0.80, 0.86) * clamp(lit + 0.15, 0.0, 1.0), 0.75);
	}
	c = mix(c, vec3(0.86, 0.2, 0.18), fx.z);
	c = mix(c, vec3(1.0, 0.97, 0.88), fx.x);
#ifdef MOVER
	if (t.a < 0.5) {
		discard;
	}
	if (lamp_way.z > 0.0 && wp.y > foot.y) {
		discard;
	}
	COLOR = vec4(c, mark);
#else
	COLOR = vec4(c, lamp_way.z > 0.0 && wp.y > foot.y ? 0.0 : t.a);
#endif
}
