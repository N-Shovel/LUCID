// The Dream Lens frame: a 12-sided paper rim around a clear center, with the
// edges of the screen darkened outside it. `amount` fades it in (0 = lens down).
shader_type canvas_item;

uniform float amount : hint_range(0.0, 1.0) = 0.0;
// Radius of the clear area, as a fraction of the screen height.
uniform float radius = 0.44;
uniform float rim_width = 0.018;
uniform vec4 paper_color : source_color = vec4(0.95, 0.93, 0.86, 1.0);
uniform vec4 shade_color : source_color = vec4(0.05, 0.03, 0.08, 1.0);

void fragment() {
	// Center the coordinates and correct for the screen's width/height ratio.
	vec2 size = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 p = (UV - 0.5) * vec2(size.x / size.y, 1.0);
	// Distance to a 12-sided polygon instead of a circle: folded paper edges.
	float sides = 12.0;
	float slice = TAU / sides;
	float angle = atan(p.y, p.x) + TIME * 0.05;
	float polygon = length(p) * cos(mod(angle, slice) - slice * 0.5);
	float grown = radius * (1.0 + (1.0 - amount) * 0.35);  // the frame closes in as it rises
	float outside = smoothstep(grown, grown + 0.004, polygon);
	float rim = smoothstep(grown - rim_width, grown - rim_width + 0.003, polygon) * (1.0 - outside);
	// A soft darkening just inside the rim, so the center feels like looking through glass.
	float inner = smoothstep(grown - 0.12, grown, polygon) * 0.25;
	vec4 color = mix(vec4(shade_color.rgb, inner), vec4(shade_color.rgb, 0.88), outside);
	color = mix(color, paper_color, rim);
	COLOR = vec4(color.rgb, color.a * amount);
}
