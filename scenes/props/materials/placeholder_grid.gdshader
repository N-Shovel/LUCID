// Placeholder surface: a flat color with 1-meter grid lines in world space.
// The grid makes distances and movement easy to judge in first person, which
// matters for platforming before real textures exist.
shader_type spatial;

uniform vec4 base_color : source_color = vec4(0.32, 0.28, 0.4, 1.0);
uniform vec4 line_color : source_color = vec4(0.46, 0.41, 0.56, 1.0);
uniform float cell_size = 1.0;
uniform float line_width = 0.03;

varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// Use the two world axes that lie along the surface (floor: x/z, walls: x/y or z/y).
	vec3 n = abs(world_normal);
	vec2 uv = n.y > 0.5 ? world_position.xz : (n.x > 0.5 ? world_position.zy : world_position.xy);
	// Distance to the nearest grid line, in meters.
	vec2 to_line = abs(fract(uv / cell_size - 0.5) - 0.5) * cell_size;
	float on_line = 1.0 - step(line_width, min(to_line.x, to_line.y));
	ALBEDO = mix(base_color.rgb, line_color.rgb, on_line);
	ROUGHNESS = 0.9;
}
