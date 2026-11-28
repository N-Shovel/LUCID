shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, shadows_disabled;

// An underwater vortex drawn as thin glowing spiral streaks on an open tube or cone.
// Additive and mostly empty, so Ren can always see through it.
uniform vec3 tint : source_color = vec3(1.0, 0.85, 0.6);
uniform float strength = 0.5;
// Streaks around the tube, and how many times they wind along its length.
uniform float lines = 3.0;
uniform float twist = 2.0;
uniform float speed = 1.2;
// Fade in from the start (UV.y = 0) and out at the far end.
uniform float fade_in = 0.2;
uniform float fade_out = 0.1;

float streak(float a, float width) {
	float d = abs(fract(a) - 0.5);
	return 1.0 - smoothstep(width * 0.4, width, d);
}

void fragment() {
	float a = UV.x * lines + UV.y * twist - TIME * speed;
	float glow = streak(a, 0.09) + 0.45 * streak(a * 2.0 + 0.37 - TIME * 0.4, 0.06);
	float fade = smoothstep(0.0, fade_in, UV.y) * (1.0 - smoothstep(1.0 - fade_out, 1.0, UV.y));
	ALBEDO = tint;
	ALPHA = clamp(glow * fade * strength, 0.0, 1.0);
}
