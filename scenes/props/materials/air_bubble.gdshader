shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded, shadows_disabled;

// A soap-film air bubble: almost clear in the middle, a bright rainbow-tinted rim at the
// edges (where the film is seen side-on), a warm tint, and one glint near the top.
uniform vec3 warm : source_color = vec3(1.0, 0.72, 0.38);
uniform float wobble = 0.03;

void vertex() {
	// Bubbles never sit still: the surface wobbles a little.
	float w = sin(TIME * 3.1 + VERTEX.y * 7.0) + sin(TIME * 2.3 + VERTEX.x * 6.0);
	VERTEX += NORMAL * w * wobble * 0.5;
}

void fragment() {
	// NORMAL and VIEW are in view space here: 0 = facing the camera, 1 = side-on.
	float side = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(side, 2.2);
	vec3 film = 0.5 + 0.5 * cos(6.2831 * (side * 1.3 + TIME * 0.04 + vec3(0.0, 0.33, 0.67)));
	float glint = pow(max(dot(NORMAL, normalize(vec3(-0.35, 0.6, 0.72))), 0.0), 80.0);
	ALBEDO = mix(warm, film, 0.4) * (0.4 + rim * 1.5) + vec3(glint * 2.0);
	ALPHA = clamp(0.07 + rim * 0.8 + glint, 0.0, 1.0);
}
