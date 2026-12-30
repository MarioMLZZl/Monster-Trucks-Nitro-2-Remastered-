shader_type spatial;
// Lake water. The original was a still, flat texture; here the same texture
// drifts in two directions and the surface picks up the sky.
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/mtn_color.gdshaderinc"

uniform sampler2D albedo_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 uv_st = vec4(4.0, 4.0, 0.0, 0.0);
uniform vec3 deep = vec3(0.10, 0.25, 0.33);
uniform vec3 sky = vec3(0.50, 0.66, 0.86);
varying vec3 base;
varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Two turned and differently sized layers, plus slow broad swells, so that no
	// tile pattern shows from high up. Fine ripples fade out with distance.
	vec2 p = place.xz * 0.045;
	float a = texture(albedo_tex, p + vec2(0.012, 0.007) * TIME).g;
	float b = texture(albedo_tex, mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * p * 0.61 + vec2(-0.009, 0.006) * TIME).g;
	float swell = sin(place.x * 0.021 + TIME * 0.25 + sin(place.z * 0.013) * 2.0) * sin(place.z * 0.017 - TIME * 0.2 + sin(place.x * 0.009) * 2.0);
	float near = 1.0 - smoothstep(30.0, 170.0, length(VERTEX));
	float ripple = 0.56 + ((a + b) * 0.5 - 0.56) * (0.10 + 0.90 * near) + swell * 0.025;
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float glance = pow(1.0 - facing, 2.0);
	vec3 c = mix(deep, sky, clamp(0.18 + glance * 0.75 + (ripple - 0.56) * 1.3, 0.0, 1.0));
	base = c + smoothstep(0.70, 0.90, ripple) * 0.35;
	ALBEDO = vec3(1.0);
}

void light() {
	DIFFUSE_LIGHT += to_linear(base * mix(0.75, 1.0, ATTENUATION));
}
