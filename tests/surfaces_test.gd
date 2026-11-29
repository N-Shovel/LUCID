extends SceneTree
## Headless checks for the photo-real surfaces (docs/superpowers/specs/2026-11-29-photoreal-surfaces-design.md):
## textures are credited and imported right, the shared surface materials are complete,
## and the levels and town houses use them.
## Run from the project folder:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/surfaces_test.gd

const SURFACE_SHADER := "res://scenes/props/materials/surface.gdshader"
const SURFACES_DIR := "res://scenes/props/materials/surfaces"
const TEXTURES_DIR := "res://assets/textures"
const SLOTS := ["floor", "wall", "ceil"]
## Areas whose walls, floors and ground are photo-real already (grows chapter by chapter).
const TEXTURED_AREAS := ["1-1", "1-2", "1-3", "1-boss"]
## The old placeholder looks that a textured area must no longer use on its level boxes.
const OLD_SHADERS := ["town_masonry.gdshader", "placeholder_grid.gdshader"]

var _checks := 0
var _failures := 0


func _init() -> void:
	# Autoloads and class_name scripts are ready once the tree runs. Wait one frame.
	process_frame.connect(_run, CONNECT_ONE_SHOT)


func _run() -> void:
	check_shader_compiles()
	check_textures_credited()
	check_normal_maps()
	check_surface_materials()
	check_level_surfaces(TEXTURED_AREAS)
	check_town_house()
	print("surfaces_test: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


## A shader that fails to compile still loads, so check that Godot sees all 18 uniforms.
func check_shader_compiles() -> void:
	var shader := load(SURFACE_SHADER) as Shader
	_expect(shader != null and shader.get_shader_uniform_list().size() == 18,
			"surface.gdshader compiles (18 uniforms)")


## Every texture file is named in ASSETS.md (the credits screen is built from it).
func check_textures_credited() -> void:
	var credits := FileAccess.get_file_as_string("res://assets/ASSETS.md")
	var files := _files(TEXTURES_DIR).filter(func(p: String): return not p.ends_with(".import"))
	_expect(not files.is_empty(), "there are texture files in " + TEXTURES_DIR)
	for path: String in files:
		var folder := path.get_base_dir().get_file()
		_expect(credits.contains(path.get_file()) or credits.contains("textures/" + folder + "/"),
				"ASSETS.md credits " + path)


## Normal maps must be imported as normal maps, or the lighting on them is wrong.
func check_normal_maps() -> void:
	for path: String in _files(TEXTURES_DIR):
		if path.ends_with("_nor_gl.jpg.import"):
			_expect(FileAccess.get_file_as_string(path).contains("compress/normal_map=1"),
					path + " has compress/normal_map=1")


## Every shared surface material uses the surface shader and is complete.
func check_surface_materials() -> void:
	var materials := _files(SURFACES_DIR).filter(func(p: String): return p.ends_with(".tres"))
	_expect(materials.size() >= 8, "at least 8 surface materials (found %d)" % materials.size())
	for path: String in materials:
		var material := load(path) as ShaderMaterial
		_expect(material != null, path + " is a ShaderMaterial")
		if material != null:
			_check_material(material, path)


## A surface material has its shader, all nine textures, sizes and colours, and each slot's
## `_mean` really is the average colour of its albedo texture (the shader divides by it to
## give the surface exactly its `_color` on average, so a wrong mean = a wrong brightness).
func _check_material(material: ShaderMaterial, where: String) -> void:
	_expect(material.shader != null and material.shader.resource_path == SURFACE_SHADER,
			where + " uses surface.gdshader")
	for slot: String in SLOTS:
		for map: String in ["albedo", "normal", "rough"]:
			_expect(material.get_shader_parameter(slot + "_" + map) is Texture2D,
					"%s has %s_%s" % [where, slot, map])
		var size = material.get_shader_parameter(slot + "_size")
		_expect(size != null and float(size) > 0.0, "%s has %s_size > 0" % [where, slot])
		_expect(material.get_shader_parameter(slot + "_color") is Color, "%s has %s_color" % [where, slot])
		var albedo = material.get_shader_parameter(slot + "_albedo")
		var mean = material.get_shader_parameter(slot + "_mean")
		if albedo is Texture2D:
			var real := _texture_mean(albedo)
			_expect(mean is Color and _close(mean, real, 0.03),
					"%s %s_mean is %s (stored %s)" % [where, slot, real, mean])


## No level box (CSG) in a textured area still uses an old placeholder shader.
func check_level_surfaces(areas: Array) -> void:
	var scenes := _area_scenes()
	for area: String in areas:
		_expect(scenes.has(area), "data/areas.json lists " + area)
		if not scenes.has(area):
			continue
		var level: Node = load(scenes[area]).instantiate()
		var old_boxes: Array[String] = []
		for box: CSGPrimitive3D in level.find_children("*", "CSGPrimitive3D", true, false):
			var material := box.material as ShaderMaterial
			if material and material.shader and material.shader.resource_path.get_file() in OLD_SHADERS:
				old_boxes.append(str(level.get_path_to(box)))
			elif material and material.shader and material.shader.resource_path == SURFACE_SHADER:
				_check_material(material, area + " " + str(level.get_path_to(box)))
			elif box.material == null:
				# A cut-out (or any shape) without a material shows Godot's plain default grey.
				old_boxes.append(str(level.get_path_to(box)) + " (no material)")
		_expect(old_boxes.is_empty(), "%s has no untextured boxes: %s" % [area, ", ".join(old_boxes)])
		level.free()


## Town houses: plaster walls and tiled roofs in the house's own colours, textured timber and
## stone trim; the window glass keeps its own material (the Lamplighter switches it off).
func check_town_house() -> void:
	var house: Node3D = load("res://scenes/props/town_house.tscn").instantiate()
	house.wall_color = Color(0.55, 0.45, 0.5)
	house.roof_color = Color(0.35, 0.2, 0.3)
	root.add_child(house)
	var walls: MeshInstance3D = null
	var roof: MeshInstance3D = null
	var glass_ok := false
	for mesh: MeshInstance3D in house.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh is BoxMesh and mesh.mesh.size.is_equal_approx(house.size):
			walls = mesh
		elif mesh.mesh is PrismMesh:
			roof = mesh
		elif mesh.material_override is StandardMaterial3D and mesh.material_override.emission_enabled:
			glass_ok = true
	_expect(walls != null and _is_surface(walls.material_override, Color(0.55, 0.45, 0.5)),
			"town house walls are surface material in wall_color")
	_expect(roof != null and _is_surface(roof.material_override, Color(0.35, 0.2, 0.3)),
			"town house roof is surface material in roof_color")
	_expect(glass_ok, "town house windows keep their glowing glass material")
	var textured_trim := 0
	for trim: MultiMeshInstance3D in house.find_children("*", "MultiMeshInstance3D", true, false):
		if _is_surface(trim.material_override, Color()):
			textured_trim += 1
			_check_material(trim.material_override, "town house trim")
	_expect(textured_trim >= 3, "town house timber, wood and stone trim are textured (found %d)" % textured_trim)
	house.free()


## A surface material; when `color` isn't black, all three slots have that colour.
func _is_surface(material: Material, color: Color) -> bool:
	if not (material is ShaderMaterial and material.shader and material.shader.resource_path == SURFACE_SHADER):
		return false
	if color == Color():
		return true
	for slot: String in SLOTS:
		var got = material.get_shader_parameter(slot + "_color")
		if not (got is Color and _close(got, color, 0.001)):
			return false
	return true


## Area id -> scene path, from data/areas.json.
func _area_scenes() -> Dictionary:
	var found := {}
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://data/areas.json"))
	var stack: Array = [data]
	while not stack.is_empty():
		var item = stack.pop_back()
		if item is Dictionary:
			if item.has("id") and item.has("scene"):
				found[item["id"]] = item["scene"]
			stack.append_array(item.values())
		elif item is Array:
			stack.append_array(item)
	return found


func _expect(condition: bool, what: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("FAILED: ", what)


func _close(a: Color, b: Color, tolerance: float) -> bool:
	return absf(a.r - b.r) < tolerance and absf(a.g - b.g) < tolerance and absf(a.b - b.b) < tolerance


var _means := {}


## Average colour of a texture's source image (see tools/texture_means.gd). Cached per file.
func _texture_mean(texture: Texture2D) -> Color:
	var path := texture.resource_path
	if not _means.has(path):
		_means[path] = load("res://tools/texture_means.gd").mean_of(path)
	return _means[path]


func _files(folder: String) -> Array[String]:
	var found: Array[String] = []
	var dir := DirAccess.open(folder)
	if dir == null:
		return found
	for file in dir.get_files():
		found.append(folder.path_join(file))
	for sub in dir.get_directories():
		found.append_array(_files(folder.path_join(sub)))
	return found
