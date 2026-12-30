// The original game computed every colour directly in display space.
// These helpers let the shaders do the same arithmetic and hand the result to
// Godot, which expects linear light.
const float SHADOW_FLOOR = 0.55; // how dark a real-time shadow gets on baked ground

vec3 to_linear(vec3 c) {
	c = clamp(c, 0.0, 1.0);
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

vec2 mtn_uv(vec2 uv, vec4 st) {
	uv = uv * st.xy + st.zw;
	return vec2(uv.x, 1.0 - uv.y);
}
