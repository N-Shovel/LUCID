// Checkered floor tiles in world space (the Ch. 2 school floors). Because it
// uses world positions, tiles line up across separate floor pieces, which keeps
// the looping hallway seamless.
shader_type spatial;

uniform vec4 color_a : source_color = vec4(0.82, 0.8, 0.74, 1.0);
uniform vec4 color_b : source_color = vec4(0.16, 0.16, 0.18, 1.0);
uniform float tile_size = 0.5;
uniform float roughness_value = 0.35;

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 cell = floor(world_position.xz / tile_size);
	float checker = mod(cell.x + cell.y, 2.0);
	ALBEDO = mix(color_a.rgb, color_b.rgb, checker);
	ROUGHNESS = roughness_value;
}
