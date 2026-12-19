shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// Offset door-shaped contours recede into the aperture. Surface UVs keep the
// effect attached to the arch when Ren walks around to the other side.
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float depth = max(abs(p.x), abs(p.y));
	float angle = atan(p.y, p.x + 0.00001);
	float ripple = 0.021 * depth * sin(8.0 * angle - TIME * 1.4);
	float phase = fract(3.6 * log(0.21 + depth) - TIME * 0.34 + ripple);
	float line = smoothstep(0.69, 0.91, phase) * (1.0 - smoothstep(0.91, 1.0, phase));
	float veil = 0.5 + 0.5 * sin(4.0 * angle + depth * 13.0 - TIME * 0.8);
	vec3 ink = mix(vec3(0.028, 0.023, 0.095), vec3(0.21, 0.11, 0.29), veil);
	vec3 rim = mix(vec3(0.19, 0.63, 0.65), vec3(1.0, 0.59, 0.23), depth * depth);
	float edge = smoothstep(0.93, 1.0, depth);
	ALBEDO = ink + rim * (line * (0.13 + 0.48 * depth) + edge * 1.35);
	ALPHA = 0.90 + 0.10 * edge;
}
