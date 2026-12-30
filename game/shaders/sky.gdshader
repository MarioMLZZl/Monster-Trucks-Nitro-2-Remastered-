shader_type sky;
// The original six-sided skybox: texture + tint - 0.5, in display space.

uniform sampler2D face_front : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D face_back : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D face_left : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D face_right : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D face_up : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D face_down : filter_linear, repeat_disable, hint_default_black;
uniform vec4 tint = vec4(0.5);
uniform vec4 empty_color = vec4(0.19, 0.30, 0.47, 1.0);
uniform int face_mask = 63;

vec2 face_uv(vec3 d, vec3 dir, vec3 up) {
	vec3 right = cross(up, dir);
	float k = 1.0 / max(1e-4, dot(d, dir));
	// Stay one texel away from the borders: the old textures bleed there.
	return vec2(0.5 + dot(d, right) * k * 0.497, 0.5 - dot(d, up) * k * 0.497);
}

void sky() {
	vec3 d = vec3(-EYEDIR.x, EYEDIR.y, EYEDIR.z); // original axes
	vec3 a = abs(d);
	vec3 c = empty_color.rgb;
	vec3 up = vec3(0.0, 1.0, 0.0);
	vec3 add = tint.rgb - 0.5;
	if (a.z >= a.x && a.z >= a.y) {
		if (d.z > 0.0) { if ((face_mask & 1) != 0) c = texture(face_front, face_uv(d, vec3(0.0, 0.0, 1.0), up)).rgb + add; }
		else if ((face_mask & 2) != 0) c = texture(face_back, face_uv(d, vec3(0.0, 0.0, -1.0), up)).rgb + add;
	} else if (a.x >= a.y) {
		if (d.x > 0.0) { if ((face_mask & 4) != 0) c = texture(face_left, face_uv(d, vec3(1.0, 0.0, 0.0), up)).rgb + add; }
		else if ((face_mask & 8) != 0) c = texture(face_right, face_uv(d, vec3(-1.0, 0.0, 0.0), up)).rgb + add;
	} else if (d.y > 0.0) {
		if ((face_mask & 16) != 0) c = texture(face_up, face_uv(d, up, vec3(0.0, 0.0, -1.0))).rgb + add;
	} else if ((face_mask & 32) != 0) c = texture(face_down, face_uv(d, vec3(0.0, -1.0, 0.0), vec3(0.0, 0.0, 1.0))).rgb + add;
	COLOR = clamp(c, 0.0, 1.0); // this renderer shows sky colours as they are
}
