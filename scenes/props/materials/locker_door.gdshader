shader_type spatial;

// Panel coordinates are in metres so the small stamped louvres stay proportional.
uniform float humming : hint_range(0.0, 1.0) = 0.0;
uniform vec4 paint : source_color = vec4(0.28, 0.40, 0.46, 1.0);
uniform vec4 steel : source_color = vec4(0.60, 0.64, 0.63, 1.0);
uniform vec4 interior : source_color = vec4(0.07, 0.12, 0.16, 1.0);
uniform vec4 pass_light : source_color = vec4(0.60, 0.91, 1.0, 1.0);

float panel(vec2 p, vec2 half_size, float radius) {
	vec2 d = abs(p) - half_size + radius;
	float distance_to_edge = length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0) - radius;
	float aa = max(fwidth(distance_to_edge), 0.0007);
	return 1.0 - smoothstep(-aa, aa, distance_to_edge);
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(0.46, 1.86);
	vec3 color = paint.rgb * mix(0.83, 1.12, 1.0 - UV.y);
	float border = panel(p, vec2(0.219, 0.911), 0.012) - panel(p, vec2(0.215, 0.907), 0.012);
	color = mix(color, interior.rgb, border * 0.67);

	// Two banks of punched vents. Only the active locker's openings breathe light.
	vec2 vent = vec2(p.x, abs(p.y) - 0.655);
	float bank = step(abs(vent.y), 0.099);
	vent.y = mod(vent.y + 0.02, 0.04) - 0.02;
	float slit = panel(vent, vec2(0.147, 0.008), 0.006) * bank;
	float lip = panel(vent - vec2(0.0, -0.009), vec2(0.15, 0.005), 0.004) * bank;
	color = mix(color, paint.rgb * 1.7, lip);
	color = mix(color, interior.rgb, slit);
	vec2 latch = p - vec2(0.135, -0.04);
	color = mix(color, interior.rgb, panel(latch, vec2(0.031, 0.102), 0.013));
	color = mix(color, steel.rgb, panel(latch + vec2(0.003, 0.008), vec2(0.012, 0.066), 0.009));
	color = mix(color, interior.rgb, panel(latch - vec2(0.0, 0.077), vec2(0.005, 0.01), 0.003));
	float label = panel(p - vec2(0.0, -0.797), vec2(0.062, 0.022), 0.002);
	color = mix(color, steel.rgb * 0.8, label);
	float beat = 0.36 + 0.64 * pow(0.5 + 0.5 * sin(TIME * 4.49), 2.0);
	ALBEDO = color;
	METALLIC = 0.20 + label * 0.2;
	ROUGHNESS = 0.57;
	EMISSION = pass_light.rgb * humming * slit * beat * 1.9;
}
