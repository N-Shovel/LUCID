// Drawn on top of a lens-only dream error while the Dream Lens is up:
// a shifting, heat-haze-like shimmer around its edges. `amount` fades it in.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back;

uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 color : source_color = vec4(0.6, 0.85, 1.0, 1.0);

void fragment() {
	// Brighter at the silhouette (where the surface turns away from the camera).
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	// Wavy bands drifting across the surface in screen space.
	float waves = 0.5 + 0.5 * sin(SCREEN_UV.y * 90.0 + TIME * 4.0 + sin(SCREEN_UV.x * 40.0 + TIME * 2.0) * 2.0);
	// Mostly at the edges, faint across the surface: a hint, not a spotlight.
	ALBEDO = color.rgb * (0.04 + 0.5 * rim) * (0.5 + 0.5 * waves) * amount;
}
