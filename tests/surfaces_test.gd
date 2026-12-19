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
const TEXTURED_AREAS := ["1-1", "1-2", "1-3", "1-boss", "2-1", "2-2", "2-3", "2-boss", "3-1", "3-2", "3-3", "3-boss", "4-1", "4-2", "4-boss", "4-end"]
## The old placeholder looks that a textured area must no longer use on its level boxes.
const OLD_SHADERS := ["town_masonry.gdshader", "placeholder_grid.gdshader", "checker.gdshader"]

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
	check_round_walls(TEXTURED_AREAS)
	check_town_house()
	check_hallway_module()
	check_moving_detector()
	check_static_surfaces(TEXTURED_AREAS)
	print("surfaces_test: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


## A shader that fails to compile still loads, so check that Godot sees all 23 uniforms
## (18 for the three slots, 3 for the checker, 2 for round walls).
func check_shader_compiles() -> void:
	var shader := load(SURFACE_SHADER) as Shader
	var count := shader.get_shader_uniform_list().size() if shader else -1
	_expect(count == 23, "surface.gdshader compiles (23 uniforms, found %d)" % count)
	# The school floors draw their light/dark squares with the checker mode.
	var checker := load(SURFACES_DIR.path_join("school_checker.tres")) as ShaderMaterial
	_expect(checker != null and float(checker.get_shader_parameter("checker_size")) > 0.0,
			"school_checker.tres has the checker on")


## Every texture file is named in ASSETS.md (the credits screen is built from it).
func check_textures_credited() -> void:
	var credits := FileAccess.get_file_as_string("res://assets/ASSETS.md")
	var files := _files(TEXTURES_DIR).filter(func(p: String): return not p.ends_with(".import"))
	_expect(not files.is_empty(), "there are texture files in " + TEXTURES_DIR)
	for path: String in files:
		var folder := path.get_base_dir().get_file()
		_expect(credits.contains(path.get_file()) or credits.contains("textures/" + folder + "/"),
				"ASSETS.md credits " + path)
	# One texture set per table row: the credits screen reads ASSETS.md row by row.
	for line: String in credits.split("
"):
		var sets := line.count("| textures/")
		_expect(sets <= 1, "ASSETS.md row credits one texture set (%d in: %s)" % [sets, line.left(60)])


## Normal maps must be imported as normal maps, or the lighting on them is wrong.
func check_normal_maps() -> void:
	for path: String in _files(TEXTURES_DIR):
		if path.ends_with("_nor_gl.jpg.import"):
			_expect(FileAccess.get_file_as_string(path).contains("compress/normal_map=1"),
					path + " has compress/normal_map=1")


## Every shared surface material uses the surface shader and is complete.
func check_surface_materials() -> void:
	var materials := _files(SURFACES_DIR).filter(func(p: String): return p.ends_with(".tres"))
	_expect(materials.size() >= 18, "at least 18 surface materials (found %d)" % materials.size())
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
	# Checker squares must be whole photo tiles, or a square's edge misses the grout line.
	var checker = material.get_shader_parameter("checker_size")
	if checker != null and float(checker) > 0.0:
		_expect(material.get_shader_parameter("checker_dark") is Color, where + " has checker_dark")
		var per_repeat := float(material.get_shader_parameter("floor_size")) / float(checker)
		_expect(absf(per_repeat - roundf(per_repeat)) < 0.001,
				"%s floor_size is a whole number of checker squares (%.3f)" % [where, per_repeat])
	if material.get_shader_parameter("wall_round") == true:
		_expect(material.get_shader_parameter("round_center") is Vector2, where + " has round_center")


## No level box (CSG) in a textured area still uses an old placeholder shader.
func check_level_surfaces(areas: Array) -> void:
	var scenes := _area_scenes()
	for area: String in areas:
		_expect(scenes.has(area), "data/areas.json lists " + area)
		if not scenes.has(area):
			continue
		var level: Node = load(scenes[area]).instantiate()
		var old_boxes: Array[String] = []
		var surfaces := 0
		for box: CSGPrimitive3D in level.find_children("*", "CSGPrimitive3D", true, false):
			var material := box.material as ShaderMaterial
			surfaces += int(_is_surface(material, Color()))
			if material and material.shader and material.shader.resource_path.get_file() in OLD_SHADERS:
				old_boxes.append(str(level.get_path_to(box)))
			elif material and material.shader and material.shader.resource_path == SURFACE_SHADER:
				_check_material(material, area + " " + str(level.get_path_to(box)))
			elif box.material == null:
				# A cut-out (or any shape) without a material shows Godot's plain default grey.
				old_boxes.append(str(level.get_path_to(box)) + " (no material)")
		_expect(old_boxes.is_empty(), "%s has no untextured boxes: %s" % [area, ", ".join(old_boxes)])
		_expect(surfaces > 0, area + " uses surface materials")
		level.free()


## Round level pieces (towers, rings, tiers) use round-wall mode around their own centre: a flat
## projection smears into stripes on a cylinder. Thin ones (lamp posts) don't need it.
func check_round_walls(areas: Array) -> void:
	var scenes := _area_scenes()
	for area: String in areas:
		if not scenes.has(area):
			continue
		var level: Node = load(scenes[area]).instantiate()
		for cylinder: CSGCylinder3D in level.find_children("*", "CSGCylinder3D", true, false):
			var material := cylinder.material as ShaderMaterial
			if cylinder.radius < 1.0 or not _is_surface(material, Color()):
				continue
			# The level isn't in the tree (no global_position), so add up the transforms.
			var where := cylinder.transform
			var parent := cylinder.get_parent()
			while parent != level and parent is Node3D:
				where = parent.transform * where
				parent = parent.get_parent()
			var center = material.get_shader_parameter("round_center")
			var name := "%s %s" % [area, level.get_path_to(cylinder)]
			_expect(material.get_shader_parameter("wall_round") == true, name + " has wall_round on")
			_expect(center is Vector2 and center.distance_to(Vector2(where.origin.x, where.origin.z)) < 0.01,
					"%s round_center %s is its centre (%.2f, %.2f)" % [name, center, where.origin.x, where.origin.z])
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


## School hallway slices (2-1's loop, 4-1's Floor of Loops): photo-real walls, ceiling and
## checker floor in the slice's old colours; the light panel keeps its glowing material (the
## flicker drives it); and every texture repeat divides the loop length, or the floor and walls
## would visibly jump when the loop moves Ren back.
func check_hallway_module() -> void:
	var hall: Node3D = load("res://scenes/props/hallway_module.tscn").instantiate()
	hall.board_over_door = true
	root.add_child(hall)
	var consts: Dictionary = hall.get_script().get_script_constant_map()
	var floor_ok := false
	var ceiling_ok := false
	var walls := 0
	var plain_walls: Array[String] = []
	var panel_ok := false
	var sizes: Array[float] = []
	for mesh: MeshInstance3D in hall.find_children("*", "MeshInstance3D", true, false):
		if not mesh.mesh is BoxMesh:
			continue
		var size: Vector3 = mesh.mesh.size
		var material := mesh.material_override
		if _is_surface(material, Color()):
			for slot: String in SLOTS:
				sizes.append(float(material.get_shader_parameter(slot + "_size")))
			if _checker_size(material) > 0.0:
				sizes.append(_checker_size(material))
		if is_equal_approx(size.y, 0.3):
			floor_ok = _is_surface(material, Color()) \
					and _checker_size(material) > 0.0 \
					and _close(material.get_shader_parameter("floor_color"), Color(0.82, 0.8, 0.74), 0.001) \
					and _close(material.get_shader_parameter("checker_dark"), Color(0.16, 0.16, 0.18), 0.001)
		elif is_equal_approx(size.y, 0.2):
			ceiling_ok = _is_surface(material, Color()) \
					and _close(material.get_shader_parameter("ceil_color"), consts["CEILING_COLOR"], 0.001)
		elif is_equal_approx(size.x, consts["WALL_THICKNESS"]):
			walls += 1
			if not _is_surface(material, consts["WALL_COLOR"]):
				plain_walls.append(str(hall.get_path_to(mesh)))
		elif material is StandardMaterial3D and material.emission_enabled:
			panel_ok = true
	_expect(floor_ok, "hallway floor is a checker surface in (0.82, 0.8, 0.74) / (0.16, 0.16, 0.18)")
	_expect(ceiling_ok, "hallway ceiling is a surface in CEILING_COLOR")
	_expect(walls >= 4 and plain_walls.is_empty(),
			"hallway walls (and the board patch) are surfaces in WALL_COLOR (%d walls, plain: %s)" % [walls, plain_walls])
	_expect(panel_ok, "hallway light panel keeps its glowing StandardMaterial3D")
	var loop: float = load("res://scenes/chapters/ch2/area_2_1.gd").get_script_constant_map()["LOOP_LENGTH"]
	_expect(not sizes.is_empty(), "hallway surfaces have texture sizes")
	for size: float in sizes:
		var repeats := loop / size
		_expect(absf(repeats - roundf(repeats)) < 0.001,
				"hallway texture repeat %.3f m divides the %.0f m loop" % [size, loop])
	hall.free()


## A material's checker square size (0 when the checker is off or not set).
func _checker_size(material: Material) -> float:
	var size = material.get_shader_parameter("checker_size") if material is ShaderMaterial else null
	return float(size) if size != null else 0.0


## Nothing with a photo surface may move: the textures are laid in world space, so on a drifting
## book, a swinging door or furniture that a Bend moves, the texture would slide across it.
func check_static_surfaces(areas: Array) -> void:
	var scenes := _area_scenes()
	for area: String in areas:
		if not scenes.has(area):
			continue
		var level: Node = load(scenes[area]).instantiate()
		var moving := _moving_surfaces(level)
		_expect(moving.is_empty(), "%s has no moving surfaces: %s" % [area, ", ".join(moving)])
		level.free()


## Paths (from `level`) of the nodes that have a surface material and move: they, or a node
## above them inside `level`, run drift.gd or swing_door.gd, or have a Bendable child.
func _moving_surfaces(level: Node) -> Array[String]:
	var found: Array[String] = []
	for shape: GeometryInstance3D in level.find_children("*", "GeometryInstance3D", true, false):
		var materials: Array = [shape.material_override]
		if shape is CSGPrimitive3D:
			materials.append(shape.material)
		if shape is MeshInstance3D and shape.mesh:
			for i in shape.mesh.get_surface_count():
				materials.append(shape.mesh.surface_get_material(i))
				materials.append(shape.get_surface_override_material(i))
		if not materials.any(func(m): return _is_surface(m, Color())):
			continue
		var node: Node = shape
		while node != null and node != level:
			if _moves(node):
				found.append(str(level.get_path_to(shape)))
				break
			node = node.get_parent()
	return found


## A node that moves on its own: drifting decor, a swinging door, or a prop with a Bend.
func _moves(node: Node) -> bool:
	var script: Script = node.get_script()
	if script and (script.resource_path.ends_with("drift.gd") or script.resource_path.ends_with("swing_door.gd")):
		return true
	# A Bend component is a child whose script is bendable.gd or extends it. (Checked by file,
	# not `is Bendable`: naming the class here compiles it before the autoloads exist.)
	for child in node.get_children():
		var base: Script = child.get_script()
		while base:
			if base.resource_path.ends_with("bendable.gd"):
				return true
			base = base.get_base_script()
	return false


## The moving-object detector itself: a mesh under a drifting node is caught, a still one isn't.
func check_moving_detector() -> void:
	var level := Node3D.new()
	var drifting := Node3D.new()
	drifting.name = "Drifting"
	drifting.set_script(load("res://scenes/props/drift.gd"))
	level.add_child(drifting)
	var moving := MeshInstance3D.new()
	moving.name = "Moving"
	moving.mesh = BoxMesh.new()
	moving.material_override = load(SURFACES_DIR.path_join("school.tres"))
	drifting.add_child(moving)
	var still := MeshInstance3D.new()
	still.name = "Still"
	still.mesh = BoxMesh.new()
	still.material_override = moving.material_override
	level.add_child(still)
	var found := _moving_surfaces(level)
	_expect(found.size() == 1 and found[0] == "Drifting/Moving",
			"the moving-surface detector finds only Drifting/Moving (got %s)" % [found])
	level.free()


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
