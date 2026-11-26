shader_type spatial;
render_mode unshaded, shadows_disabled;

#include "../props/materials/fracture.gdshaderinc"

instance uniform float fracture = 0.0;

varying vec2 face_position;

void vertex() {
	// The face and red ring share the same XZ plane before their scene rotation.
	face_position = VERTEX.xz / 1.5;
}

void fragment() {
	float core = 0.0;
	float edge = 0.0;
	if (fracture > 0.0) {
		// The first strike starts a split above and to one side of the grade.
		vec2 impact = vec2(0.21, 0.01);
		vec2 upper_joint = vec2(0.32, 0.31);
		float split = split_segment(face_position, impact, upper_joint, 0.85);
		split = min(split, split_segment(face_position, upper_joint, vec2(0.21, 0.65), 0.65));
		split = min(split, split_segment(face_position, vec2(0.21, 0.65), vec2(0.43, 0.94), 0.55));
		split = min(split, split_segment(face_position, upper_joint, vec2(0.56, 0.46), 0.28));

		if (fracture >= 0.4) {
			vec2 lower_joint = vec2(0.03, -0.30);
			split = min(split, split_segment(face_position, impact, lower_joint, 0.85));
			split = min(split, split_segment(face_position, lower_joint, vec2(0.17, -0.49), 0.72));
			split = min(split, split_segment(face_position, vec2(0.17, -0.49), vec2(-0.04, -1.03), 0.65));
			split = min(split, split_segment(face_position, lower_joint, vec2(-0.29, -0.52), 0.42));
			split = min(split, split_segment(face_position, vec2(-0.29, -0.52), vec2(-0.53, -0.79), 0.25));
		}
		if (fracture >= 0.6) {
			vec2 left_joint = vec2(-0.31, 0.15);
			split = min(split, split_segment(face_position, impact, vec2(-0.08, 0.09), 0.85));
			split = min(split, split_segment(face_position, vec2(-0.08, 0.09), left_joint, 0.78));
			split = min(split, split_segment(face_position, left_joint, vec2(-0.57, -0.03), 0.66));
			split = min(split, split_segment(face_position, vec2(-0.57, -0.03), vec2(-1.05, 0.14), 0.54));
			split = min(split, split_segment(face_position, left_joint, vec2(-0.45, 0.51), 0.30));
		}
		if (fracture >= 0.8) {
			vec2 right_joint = vec2(0.55, -0.13);
			split = min(split, split_segment(face_position, impact, right_joint, 0.88));
			split = min(split, split_segment(face_position, right_joint, vec2(0.76, 0.02), 0.69));
			split = min(split, split_segment(face_position, vec2(0.76, 0.02), vec2(1.02, -0.06), 0.53));
			split = min(split, split_segment(face_position, right_joint, vec2(0.71, -0.46), 0.25));
		}
		if (fracture >= 1.0) {
			// The final split links earlier branches across the remaining porcelain.
			split = min(split, split_segment(face_position, vec2(0.21, 0.65), vec2(-0.02, 0.48), 0.88));
			split = min(split, split_segment(face_position, vec2(-0.02, 0.48), vec2(-0.45, 0.51), 0.74));
			split = min(split, split_segment(face_position, vec2(-0.45, 0.51), vec2(-0.68, 0.75), 0.44));
			split = min(split, split_segment(face_position, vec2(0.71, -0.46), vec2(0.48, -0.54), 0.84));
			split = min(split, split_segment(face_position, vec2(0.48, -0.54), vec2(0.17, -0.49), 0.68));
		}

		float width = mix(0.017, 0.034, fracture);
		core = fracture_line(split, width);
		edge = fracture_line(split, width * 1.65);
	}
	vec3 bevel = mix(vec3(0.31, 0.13, 0.12), vec3(0.86, 0.23, 0.09), fracture);
	ALBEDO = mix(bevel, vec3(0.03, 0.005, 0.012), core);
	ALPHA = max(edge * 0.50, core * 0.98);
}
