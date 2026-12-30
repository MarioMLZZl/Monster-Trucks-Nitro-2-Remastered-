shader_type spatial;
// Original vertex-lit formula, per pixel: texture * 2 * min(1, ambient + sun).
render_mode ambient_light_disabled, specular_disabled, cull_disabled;
#include "res://shaders/mtn_color.gdshaderinc"

uniform sampler2D albedo_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint = vec4(1.0);
uniform vec4 uv_st = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 emit = vec4(0.0);
global uniform vec4 mtn_sun;
global uniform vec4 mtn_ambient;
uniform float cutoff = 0.5;
varying vec3 base;

void fragment() {
	vec4 t = texture(albedo_tex, mtn_uv(UV, uv_st)) * tint;
	base = t.rgb * 2.0;
	ALBEDO = vec3(1.0);
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = cutoff;
}

void light() {
	vec3 l = min(vec3(1.0), mtn_ambient.rgb + mtn_sun.rgb * clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION + emit.rgb);
	DIFFUSE_LIGHT += to_linear(base * l);
}
