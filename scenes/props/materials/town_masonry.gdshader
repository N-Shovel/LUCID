shader_type spatial;

uniform vec4 stone : source_color = vec4(0.55, 0.49, 0.48, 1.0);
uniform vec4 mortar : source_color = vec4(0.32, 0.29, 0.31, 1.0);
uniform vec2 block_size = vec2(0.76, 0.41);
uniform bool fountain_inlay = false;
varying vec3 world_pos;
varying vec3 face_normal;

float hash(vec2 cell) {
	vec3 p = fract(vec3(cell.xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face_normal = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec3 n = abs(face_normal);
	vec2 surface = n.y > 0.5 ? world_pos.xz : (n.x > 0.5 ? world_pos.zy : world_pos.xy);
	vec2 uv = surface / block_size;
	uv.x += 0.5 * mod(floor(uv.y), 2.0);
	vec2 cell = floor(uv);
	float tone = hash(cell);
	vec2 local = (fract(uv) - 0.5) * block_size;
	// Signed distance to a rounded block, with a softened edge at viewing distance.
	vec2 corner = abs(local) - block_size * 0.5 + vec2(0.05);
	float edge = 0.037 - (length(max(corner, 0.0)) + min(max(corner.x, corner.y), 0.0));
	vec2 footprint = fwidth(surface);
	float aa = max(0.003, max(footprint.x, footprint.y) * 0.55);
	float cap = smoothstep(-aa, aa, edge);
	float lip = (1.0 - smoothstep(0.0, 0.032 + aa, edge)) * cap;
	vec3 color = mix(mortar.rgb, stone.rgb * (0.86 + 0.27 * tone), cap);
	color += stone.rgb * lip * (local.y > 0.0 ? 0.17 : -0.10);
	if (fountain_inlay && n.y > 0.5) {
		// Concentric brass bands let the fountain read from the opening bench.
		float radius = length(surface - vec2(0.0, 2.0));
		float bands = min(abs(radius - 2.64), abs(radius - 3.15));
		float brass = 1.0 - smoothstep(0.022, 0.033 + aa, bands);
		float paving = smoothstep(2.64, 2.68, radius) * (1.0 - smoothstep(3.10, 3.15, radius));
		color *= 1.0 - 0.32 * paving;
		color = mix(color, vec3(0.56, 0.32, 0.12), brass);
	}
	ALBEDO = color;
	ROUGHNESS = mix(0.94, 0.74, cap);
}
