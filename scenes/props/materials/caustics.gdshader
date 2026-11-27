shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

// Soft moving caustic light (the bright net of lines sunlight makes through water),
// from the edges of slowly drifting Voronoi cells. Fades out toward the quad's rim.
uniform vec3 tint : source_color = vec3(0.6, 0.85, 1.0);
uniform float strength = 0.0;
uniform float cells = 6.0;

vec2 hash2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

// Distance from p to the nearest cell edge (0 on an edge).
float edge(vec2 p) {
	vec2 g = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 h = 0.5 + 0.4 * sin(TIME * 0.7 + 6.2831 * hash2(g + o));
			float d = length(o + h - f);
			if (d < d1) {
				d2 = d1;
				d1 = d;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return d2 - d1;
}

void fragment() {
	vec2 p = UV * cells;
	float lines = 1.0 - smoothstep(0.0, 0.14, edge(p));
	lines += 0.5 * (1.0 - smoothstep(0.0, 0.1, edge(p * 1.7 + vec2(3.1, 1.7))));
	float rim = 1.0 - smoothstep(0.3, 0.5, length(UV - 0.5));
	ALBEDO = tint;
	ALPHA = clamp(lines * rim * strength, 0.0, 1.0);
}
