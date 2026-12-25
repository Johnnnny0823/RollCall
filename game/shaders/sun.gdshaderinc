// Where the sun gets to. One picture belongs to the morning and one to the afternoon; around noon the
// light goes over from one to the other.
uniform sampler2D sun : filter_nearest;
uniform sampler2D sun_late : filter_nearest;
uniform float sun_mix = 0.0;
uniform vec3 sun_color = vec3(0.0);

float sunlit(vec2 p) {
	ivec2 q = clamp(ivec2(floor(p)), ivec2(0), textureSize(sun, 0) - 1);
	float s = texelFetch(sun, q, 0).r;
	if (sun_mix > 0.0) {
		s = mix(s, texelFetch(sun_late, q, 0).r, sun_mix);
	}
	return s;
}
