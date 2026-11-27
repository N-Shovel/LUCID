extends Node3D
## The starry void of Chapter 4: thousands of tiny stars on a huge sphere around
## the level, plus pieces of every dream layer drifting slowly through space
## (pillows, clocks, lanterns, desks, door frames). Everything is built in code
## when the area loads, so the level file only stores the settings below.
## Stars are unshaded, so they shine even in a pitch-black environment.
## The debris is decoration only (no collision).
## PLACEHOLDER look: primitive meshes (see assets/NEEDED.md).

@export var star_count := 1400
## Stars sit on a sphere this big around the node.
@export var star_radius := 320.0
@export var debris_count := 36
## Debris floats between these distances from the node (meters).
@export var debris_min_distance := 30.0
@export var debris_max_distance := 110.0
## Keeps the void looking the same every time.
@export var random_seed := 4

var _debris: Array[Node3D] = []
var _spin: Array[Vector3] = []


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = random_seed
	_build_stars(rng)
	_build_debris(rng)


func _process(delta: float) -> void:
	for i in _debris.size():
		_debris[i].rotation += _spin[i] * delta


func _build_stars(rng: RandomNumberGenerator) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.9, 0.9)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.vertex_color_use_as_albedo = true
	material.disable_fog = true
	quad.material = material
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = quad
	multimesh.instance_count = star_count
	for i in star_count:
		# An even spread over the sphere.
		var direction := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))
		if direction.length() < 0.01:
			direction = Vector3.UP
		var size := rng.randf_range(0.4, 1.6)
		var where := direction.normalized() * star_radius
		multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * size), where))
		var warm := rng.randf()
		multimesh.set_instance_color(i, Color(0.8 + 0.2 * warm, 0.82 + 0.1 * warm, 1.0 - 0.25 * warm))
	var stars := MultiMeshInstance3D.new()
	stars.name = "Stars"
	stars.multimesh = multimesh
	stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stars)


## Bits of earlier layers: pillows (Ch. 4), clocks and lanterns (Ch. 1),
## desks (Ch. 2), door frames (Ch. 3).
func _build_debris(rng: RandomNumberGenerator) -> void:
	var kinds := ["pillow", "clock", "lantern", "desk", "door"]
	for i in debris_count:
		var kind: String = kinds[i % kinds.size()]
		var piece := _make_piece(kind)
		var direction := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.8, 0.6), rng.randf_range(-1, 1)).normalized()
		piece.position = direction * rng.randf_range(debris_min_distance, debris_max_distance)
		piece.rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)
		piece.scale = Vector3.ONE * rng.randf_range(1.0, 2.6)
		add_child(piece)
		_debris.append(piece)
		_spin.append(Vector3(rng.randf_range(-0.15, 0.15), rng.randf_range(-0.2, 0.2), rng.randf_range(-0.1, 0.1)))


func _make_piece(kind: String) -> Node3D:
	var root := Node3D.new()
	root.name = kind.capitalize()
	match kind:
		"pillow":
			_add_mesh(root, _box(Vector3(1.4, 0.35, 0.9)), Color(0.82, 0.8, 0.92), Vector3.ZERO, false)
		"clock":
			var face := CylinderMesh.new()
			face.top_radius = 0.7
			face.bottom_radius = 0.7
			face.height = 0.12
			_add_mesh(root, face, Color(0.9, 0.85, 0.7), Vector3.ZERO, false)
			_add_mesh(root, _box(Vector3(0.06, 0.14, 0.5)), Color(0.1, 0.1, 0.12), Vector3(0, 0.07, -0.2), false)
		"lantern":
			var glass := SphereMesh.new()
			glass.radius = 0.35
			glass.height = 0.8
			_add_mesh(root, glass, Color(1, 0.75, 0.4), Vector3.ZERO, true)
		"desk":
			_add_mesh(root, _box(Vector3(1.2, 0.08, 0.7)), Color(0.55, 0.4, 0.26), Vector3(0, 0.75, 0), false)
			for x in [-0.5, 0.5]:
				for z in [-0.28, 0.28]:
					_add_mesh(root, _box(Vector3(0.06, 0.75, 0.06)), Color(0.3, 0.3, 0.32), Vector3(x, 0.37, z), false)
		"door":
			_add_mesh(root, _box(Vector3(1.4, 2.6, 0.15)), Color(0.35, 0.5, 0.75), Vector3.ZERO, false)
			_add_mesh(root, _box(Vector3(1.0, 2.2, 0.17)), Color(0.05, 0.05, 0.1), Vector3.ZERO, false)
	return root


func _box(size: Vector3) -> BoxMesh:
	var box := BoxMesh.new()
	box.size = size
	return box


func _add_mesh(parent: Node3D, mesh: Mesh, color: Color, offset: Vector3, glow: bool) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = offset
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	# Faintly self-lit, so the debris reads against black space.
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 1.6 if glow else 0.12
	instance.material_override = material
	parent.add_child(instance)
