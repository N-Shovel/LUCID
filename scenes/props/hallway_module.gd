@tool
extends Node3D
## One 8-meter slice of the Ch. 2 school hallway: checkered floor, ceiling with a
## humming fluorescent panel, a wall with a classroom door (or a bulletin board)
## on the west side (-X), and a bank of lockers on the east side (+X).
## Area 2-1 lines up a row of these to make the looping hallway.
##
## Local layout: centered on the origin, 8 m long along Z (z -4 to 4), 4 m wide
## (x -2 to 2), 3.2 m tall. Everything is built by code when it loads, so only
## the settings below are saved in the level file.
## @tool: the script also runs in the editor, so the hallway shows up there.
##
## DISTORTION (the Loop gets darker and stranger with each wrong turn): 0 = normal,
## 1 = as bad as it gets. Lights dim and flicker, lockers and the door lean. The
## result depends only on `look_seed`, so two modules with the same seed always
## look identical (the loop's seamless wrap-around relies on that).
## Walls, ceiling and the checkered floor are photo-real (surface.gdshader, school*.tres);
## lockers, the board and the door are still simple shapes (see assets/NEEDED.md).
## Every texture repeat must divide area_2_1.gd's LOOP_LENGTH (48 m), or the floor and walls
## would visibly jump when the loop moves Ren back (tests/surfaces_test.gd checks it).

const LOCKER_DOOR_SHADER := preload("res://scenes/props/materials/locker_door.gdshader")
const DOOR_SCENE := preload("res://scenes/props/classroom_door.tscn")
const SCHOOL := preload("res://scenes/props/materials/surfaces/school.tres")
const SCHOOL_CHECKER := preload("res://scenes/props/materials/surfaces/school_checker.tres")

enum WestFeature { WALL, DOOR, BOARD }

const LENGTH := 8.0
const HALF_WIDTH := 2.0
const HEIGHT := 3.2
const WALL_THICKNESS := 0.2
const DOOR_WIDTH := 1.2
const DOOR_HEIGHT := 2.3
const LOCKER_COUNT := 14
const LOCKER_WIDTH := 0.5
const LOCKER_DEPTH := 0.45
const LOCKER_HEIGHT := 1.9
const LIGHT_ENERGY := 1.3

const WALL_COLOR := Color(0.62, 0.66, 0.56)
const CEILING_COLOR := Color(0.78, 0.78, 0.74)
## The checkered floor's light and dark squares.
const FLOOR_LIGHT := Color(0.82, 0.8, 0.74)
const FLOOR_DARK := Color(0.16, 0.16, 0.18)
const LOCKER_COLOR := Color(0.24, 0.38, 0.46)
const PANEL_COLOR := Color(0.92, 0.96, 1.0)

@export var west_feature := WestFeature.DOOR:
	set(value):
		west_feature = value
		_rebuild()
@export var door_label := "2-B":
	set(value):
		door_label = value
		_rebuild()
## Also build a wall patch + bulletin board that can cover the door (the room
## number that only exists in one loop). See set_board_over_door().
@export var board_over_door := false:
	set(value):
		board_over_door = value
		_rebuild()
@export var lockers := true:
	set(value):
		lockers = value
		_rebuild()
## Leave this locker out (0..13, counted from -Z), so a special one fits there.
@export var skip_locker := -1:
	set(value):
		skip_locker = value
		_rebuild()
## Decides how this slice flickers and leans when distorted (copies share it).
@export var look_seed := 0
## 0..1, see the top of this file.
@export_range(0.0, 1.0) var distortion := 0.0:
	set(value):
		distortion = value
		_apply_distortion()

## The classroom door (null if west_feature isn't DOOR).
var door: Node3D
var light: OmniLight3D

var _built: Node3D
var _locker_root: Node3D
var _panel_material: StandardMaterial3D
var _board_nodes: Array[Node3D] = []
var _patch: StaticBody3D
## Seconds left of a forced flicker (flicker_now()).
var _flicker_left := 0.0


func _ready() -> void:
	_rebuild()


func _process(delta: float) -> void:
	if light == null or Engine.is_editor_hint():
		return
	var level := _light_level(Time.get_ticks_msec() / 1000.0)
	if _flicker_left > 0.0:
		_flicker_left -= delta
		# A quick stutter: off-on-off-on.
		if fmod(_flicker_left, 0.16) < 0.08:
			level *= 0.1
	light.light_energy = level * LIGHT_ENERGY
	_panel_material.emission_energy_multiplier = light.light_energy * 1.5


## The light stutters for a moment (the area does this when the loop changes).
func flicker_now(seconds: float = 0.5) -> void:
	_flicker_left = seconds


## Show the bulletin board over the door (true) or the door itself (false).
func set_board_over_door(shown: bool) -> void:
	for node in _board_nodes:
		node.visible = shown
	if _patch:
		_patch.collision_layer = 1 if shown else 0
	if door:
		door.set_shown(not shown)


# --- Building -----------------------------------------------------------------

func _rebuild() -> void:
	if not is_node_ready():
		return
	if _built:
		_built.free()
	door = null
	_patch = null
	_board_nodes.clear()
	_built = Node3D.new()
	_built.name = "Built"
	add_child(_built)

	var wall := _surface(SCHOOL, WALL_COLOR)
	var floor_material := _surface(SCHOOL_CHECKER, FLOOR_LIGHT)
	floor_material.set_shader_parameter("checker_dark", FLOOR_DARK)
	_add_box(Vector3(0, -0.15, 0), Vector3(HALF_WIDTH * 2 + WALL_THICKNESS * 2, 0.3, LENGTH), floor_material, true)
	_add_box(Vector3(0, HEIGHT + 0.1, 0), Vector3(HALF_WIDTH * 2 + WALL_THICKNESS * 2, 0.2, LENGTH), _surface(SCHOOL, CEILING_COLOR), true)
	# East wall (lockers stand against it).
	_add_box(Vector3(HALF_WIDTH + WALL_THICKNESS / 2, HEIGHT / 2, 0), Vector3(WALL_THICKNESS, HEIGHT, LENGTH), wall, true)
	_build_west_wall(wall)
	if lockers:
		_build_lockers()
	_build_light()
	_apply_distortion()


func _build_west_wall(wall: Material) -> void:
	var x := -HALF_WIDTH - WALL_THICKNESS / 2
	if west_feature != WestFeature.DOOR:
		_add_box(Vector3(x, HEIGHT / 2, 0), Vector3(WALL_THICKNESS, HEIGHT, LENGTH), wall, true)
		if west_feature == WestFeature.BOARD:
			_build_board()
		return
	# A wall with a door-sized opening in the middle.
	var side_length := (LENGTH - DOOR_WIDTH) / 2
	for sign in [-1.0, 1.0]:
		_add_box(Vector3(x, HEIGHT / 2, sign * (DOOR_WIDTH / 2 + side_length / 2)), Vector3(WALL_THICKNESS, HEIGHT, side_length), wall, true)
	_add_box(Vector3(x, (DOOR_HEIGHT + HEIGHT) / 2, 0), Vector3(WALL_THICKNESS, HEIGHT - DOOR_HEIGHT, DOOR_WIDTH), wall, true)
	door = DOOR_SCENE.instantiate()
	door.label = door_label
	door.position = Vector3(-HALF_WIDTH, 0, 0)
	# The door's hallway side (+Z) faces into the hallway (+X).
	door.rotation.y = PI / 2
	_built.add_child(door)
	if board_over_door:
		_patch = _add_box(Vector3(x + 0.01, DOOR_HEIGHT / 2, 0), Vector3(WALL_THICKNESS, DOOR_HEIGHT, DOOR_WIDTH), wall, true) as StaticBody3D
		_board_nodes.append(_patch)
		_build_board()
		# Starts with the board up (the door isn't there yet).
		if not Engine.is_editor_hint():
			set_board_over_door(true)


## A cork bulletin board with a few papers pinned to it.
func _build_board() -> void:
	var board := _add_box(Vector3(-HALF_WIDTH + 0.03, 1.55, 0), Vector3(0.05, 1.1, 2.2), _material(Color(0.62, 0.45, 0.3), 1.0), false)
	_board_nodes.append(board)
	var papers := [[Vector3(0, 0.25, -0.55), "SCHOOL NEWS"], [Vector3(0, -0.2, 0.5), "EXAM WEEK!"], [Vector3(0, -0.25, -0.5), "STUDY HARD"]]
	for paper in papers:
		var sheet := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.01, 0.34, 0.8)
		sheet.mesh = mesh
		sheet.material_override = _material(Color(0.95, 0.94, 0.88), 1.0)
		sheet.position = paper[0] + Vector3(0.03, 0, 0)
		board.add_child(sheet)
		var text := Label3D.new()
		text.text = paper[1]
		text.font_size = 40
		text.pixel_size = 0.0022
		text.outline_size = 0
		text.modulate = Color(0.12, 0.1, 0.15)
		text.position.x = 0.009
		text.rotation.y = PI / 2
		sheet.add_child(text)


func _build_lockers() -> void:
	_locker_root = Node3D.new()
	_locker_root.name = "Lockers"
	_built.add_child(_locker_root)
	var body := BoxMesh.new()
	body.size = Vector3(LOCKER_DEPTH, LOCKER_HEIGHT, LOCKER_WIDTH - 0.03)
	body.material = _material(LOCKER_COLOR, 0.5, 0.4)
	var door_face := QuadMesh.new()
	door_face.size = Vector2(LOCKER_WIDTH - 0.04, LOCKER_HEIGHT - 0.04)
	var enamel := ShaderMaterial.new()
	enamel.shader = LOCKER_DOOR_SHADER
	door_face.material = enamel
	var x := HALF_WIDTH - LOCKER_DEPTH / 2
	var first_z := -LOCKER_COUNT * LOCKER_WIDTH / 2 + LOCKER_WIDTH / 2
	# Solid collision per run of lockers (split where a locker is left out).
	var run_start := -1
	for i in LOCKER_COUNT + 1:
		var present := i < LOCKER_COUNT and i != skip_locker
		if present and run_start < 0:
			run_start = i
		elif not present and run_start >= 0:
			var z0 := first_z + run_start * LOCKER_WIDTH - LOCKER_WIDTH / 2
			var z1 := first_z + (i - 1) * LOCKER_WIDTH + LOCKER_WIDTH / 2
			_add_collision(Vector3(x, LOCKER_HEIGHT / 2, (z0 + z1) / 2), Vector3(LOCKER_DEPTH, LOCKER_HEIGHT, z1 - z0))
			run_start = -1
		if not present:
			continue
		var z := first_z + i * LOCKER_WIDTH
		var locker := MeshInstance3D.new()
		locker.mesh = body
		locker.position = Vector3(x, LOCKER_HEIGHT / 2, z)
		_locker_root.add_child(locker)
		var face := MeshInstance3D.new()
		face.mesh = door_face
		face.rotation.y = -PI / 2.0
		face.position.x = -LOCKER_DEPTH / 2 - 0.003
		locker.add_child(face)


func _build_light() -> void:
	_panel_material = _material(PANEL_COLOR, 0.3)
	_panel_material.emission_enabled = true
	_panel_material.emission = PANEL_COLOR
	_panel_material.emission_energy_multiplier = 2.0
	var panel := _add_box(Vector3(0, HEIGHT - 0.03, 0), Vector3(0.7, 0.06, 2.6), _panel_material, false)
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light = OmniLight3D.new()
	light.position = Vector3(0, HEIGHT - 0.35, 0)
	light.light_color = Color(0.9, 0.96, 1.0)
	light.light_energy = LIGHT_ENERGY
	light.omni_range = 8.5
	light.omni_attenuation = 1.2
	_built.add_child(light)


# --- Distortion ---------------------------------------------------------------

func _apply_distortion() -> void:
	if not is_node_ready() or _built == null:
		return
	var lean := (_random(1) - 0.5) * 2.0
	if _locker_root:
		_locker_root.rotation_degrees = Vector3(0, 0, lean * 5.0 * distortion)
		_locker_root.position.y = -0.1 * distortion * _random(2)
	if door:
		door.rotation_degrees.z = (_random(3) - 0.5) * 8.0 * distortion
	if light:
		light.light_energy = _light_level(0.0) * LIGHT_ENERGY


## How bright the light is at time `t` (0..1). Dimmer with distortion, and some
## slices flicker (always the same ones for the same seed).
func _light_level(t: float) -> float:
	var level := 1.0 - 0.5 * distortion
	# Some slices go dark as it gets worse.
	if _random(4) < distortion * 0.35:
		return 0.08
	var flicker_chance := _random(5)
	if flicker_chance < 0.15 + distortion * 0.5:
		# A buzzing flicker: mostly on, dropping out in short bursts.
		var phase := t * (7.0 + _random(6) * 5.0) + look_seed * 1.7
		if sin(phase) + sin(phase * 2.3) > 1.4 - distortion * 0.8:
			level *= 0.2
	return level


## A number 0..1 that depends only on look_seed and `salt`.
func _random(salt: int) -> float:
	var h := hash(look_seed * 7919 + salt * 104729)
	return float(absi(h) % 10000) / 10000.0


# --- Helpers ------------------------------------------------------------------

func _material(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


## A copy of a shared surface material whose floor, wall and ceiling slots all average to
## `color` (the photo adds detail; the hallway keeps its colours and brightness).
func _surface(base: ShaderMaterial, color: Color) -> ShaderMaterial:
	var material := base.duplicate() as ShaderMaterial
	for slot: String in ["floor", "wall", "ceil"]:
		material.set_shader_parameter(slot + "_color", color)
	return material


## A visible box, optionally solid (world layer). Returns the MeshInstance3D, or
## the StaticBody3D when solid.
func _add_box(center: Vector3, size: Vector3, material: Material, solid: bool) -> Node3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = material
	if not solid:
		mesh.position = center
		_built.add_child(mesh)
		return mesh
	var body := _add_collision(center, size)
	body.add_child(mesh)
	return body


func _add_collision(center: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = center
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	_built.add_child(body)
	return body
