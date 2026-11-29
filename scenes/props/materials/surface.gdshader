shader_type spatial;
// Photo-real surfaces for walls, floors, ceilings, buildings and ground.
// The textures are projected in WORLD space, so level boxes (CSG) need no UVs and a
// texture keeps the same real-world size on every box.
// Each face picks one of three texture sets by the way it faces:
//   floor: faces pointing up (more than about 45 degrees), ceil: pointing down, wall: the rest.
// A face uses ONE projection (no blending), laid along the face: wall textures stay
// upright, and on a sloped roof the texture runs up the slope.
// Per slot: albedo/normal/roughness textures, size (metres per repeat), color and mean.
//   color = the colour this surface should have ON AVERAGE (levels keep their own colours
//           and brightness with it; set it to the same value as mean for the photo's own look).
//   mean  = the albedo texture's real average colour (measure it with tools/texture_means.gd).
// The shader scales the photo by color / mean, so the texture only adds detail and the
// surface is never darker or lighter than the colour the level asked for.

uniform sampler2D floor_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D floor_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D floor_rough : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float floor_size = 2.0;
uniform vec4 floor_color : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform vec4 floor_mean : source_color = vec4(0.5, 0.5, 0.5, 1.0);

uniform sampler2D wall_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall_rough : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float wall_size = 2.0;
uniform vec4 wall_color : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform vec4 wall_mean : source_color = vec4(0.5, 0.5, 0.5, 1.0);

uniform sampler2D ceil_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ceil_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ceil_rough : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float ceil_size = 2.0;
uniform vec4 ceil_color : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform vec4 ceil_mean : source_color = vec4(0.5, 0.5, 0.5, 1.0);

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

// How much to scale the photo so its average becomes `target`. Both colours arrive in linear
// light (source_color), so this is a true brightness ratio. Capped so a nearly black
// texture channel can't blow up.
vec3 shift(vec4 target, vec4 mean) {
	return clamp(target.rgb / max(mean.rgb, vec3(0.001)), vec3(0.0), vec3(4.0));
}

void fragment() {
	vec3 n = normalize(world_normal);
	// The face's own axes: t runs sideways (level), b runs "up" along the face.
	// Flat floors and ceilings have no "up", so they use world X and -Z instead.
	bool level_face = abs(n.y) > 0.99;
	vec3 t = level_face ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), n));
	vec3 b = level_face ? vec3(0.0, 0.0, -1.0) : cross(n, t);
	// Image rows go down, so "up" along the face is minus v.
	vec2 uv = vec2(dot(world_pos, t), -dot(world_pos, b));
	vec3 albedo;
	vec3 normal_map;
	float roughness;
	if (n.y > 0.7) {
		uv /= floor_size;
		albedo = texture(floor_albedo, uv).rgb * shift(floor_color, floor_mean);
		normal_map = texture(floor_normal, uv).rgb;
		roughness = texture(floor_rough, uv).r;
	} else if (n.y < -0.7) {
		uv /= ceil_size;
		albedo = texture(ceil_albedo, uv).rgb * shift(ceil_color, ceil_mean);
		normal_map = texture(ceil_normal, uv).rgb;
		roughness = texture(ceil_rough, uv).r;
	} else {
		uv /= wall_size;
		albedo = texture(wall_albedo, uv).rgb * shift(wall_color, wall_mean);
		normal_map = texture(wall_normal, uv).rgb;
		roughness = texture(wall_rough, uv).r;
	}
	ALBEDO = albedo;
	ROUGHNESS = roughness;
	NORMAL_MAP = normal_map;
	// The normal map is laid out along t and b, so tell Godot those are its axes.
	TANGENT = (VIEW_MATRIX * vec4(t, 0.0)).xyz;
	BINORMAL = (VIEW_MATRIX * vec4(b, 0.0)).xyz;
}
