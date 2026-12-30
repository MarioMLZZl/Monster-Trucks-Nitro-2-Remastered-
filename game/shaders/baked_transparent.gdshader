shader_type spatial;
// Light is baked into the vertex colours; only the real-time shadows are added.
render_mode ambient_light_disabled, specular_disabled, cull_disabled, depth_draw_never;
#include "res://shaders/mtn_color.gdshaderinc"

uniform sampler2D albedo_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint = vec4(1.0);
uniform vec4 uv_st = vec4(1.0, 1.0, 0.0, 0.0);
varying vec3 base;

void fragment() {
	vec4 t = texture(albedo_tex, mtn_uv(UV, uv_st)) * tint;
	base = t.rgb * COLOR.rgb * 2.0;
	ALBEDO = vec3(1.0);
	ALPHA = t.a * COLOR.a;
}

void light() {
	DIFFUSE_LIGHT += to_linear(base * mix(SHADOW_FLOOR, 1.0, ATTENUATION));
}
