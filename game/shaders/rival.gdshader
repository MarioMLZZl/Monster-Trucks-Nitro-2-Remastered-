shader_type spatial;
// The rival is a see-through silhouette, so it never hides the player's truck.
render_mode unshaded, blend_mix, depth_draw_opaque, cull_back, ambient_light_disabled;

uniform float presence = 1.0; // fades out next to the player's truck
uniform vec4 color : source_color = vec4(0.25, 0.75, 1.0, 1.0);

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5);
	ALBEDO = color.rgb * (0.55 + rim);
	ALPHA = (0.28 + 0.45 * rim) * presence;
}
