@tool
extends StaticBody3D
## PLACEHOLDER town building: a box with a pointed (or flat) roof, a door and
## glowing windows. Set its size, colors and shop sign in the Inspector; it
## rebuilds itself, in the editor too (@tool).
## The origin is the center of the building's FOOTPRINT on the ground. The door
## is on the +Z side. A flat roof can be walked on.

@export var size := Vector3(6, 4.5, 6):
	set(value):
		size = value
		_rebuild()
@export var flat_roof := false:
	set(value):
		flat_roof = value
		_rebuild()
@export var wall_color := Color(0.55, 0.45, 0.5):
	set(value):
		wall_color = value
		_rebuild()
@export var roof_color := Color(0.35, 0.2, 0.3):
	set(value):
		roof_color = value
		_rebuild()
## Text over the door, e.g. "BAKERY". Empty = no sign.
@export var sign_text := "":
	set(value):
		sign_text = value
		_rebuild()
## Warm light in the windows. The Lamplighter can turn these off.
@export var windows_lit := true:
	set(value):
		windows_lit = value
		_update_windows()

const WINDOW_LIT := Color(1.0, 0.72, 0.38)
const WINDOW_DARK := Color(0.08, 0.07, 0.12)

var _window_material := StandardMaterial3D.new()
var _generated: Node3D
var _collision: CollisionShape3D


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _generated:
		_generated.free()
		_collision.free()
	# Everything built here has no owner, so it's never saved into the .tscn.
	# The visuals go under one node that's thrown away on rebuild. The collision
	# shape can't: it only works as a DIRECT child of the StaticBody3D.
	_generated = Node3D.new()
	add_child(_generated)

	_collision = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	_collision.shape = box
	_collision.position.y = size.y / 2.0
	add_child(_collision)

	var walls := BoxMesh.new()
	walls.size = size
	_add_mesh(walls, _material(wall_color), Vector3(0, size.y / 2.0, 0))

	if flat_roof:
		var rim := BoxMesh.new()
		rim.size = Vector3(size.x + 0.3, 0.25, size.z + 0.3)
		_add_mesh(rim, _material(roof_color), Vector3(0, size.y + 0.125, 0))
	else:
		# PrismMesh is a triangular prism: a simple pointed roof.
		var roof := PrismMesh.new()
		roof.size = Vector3(size.x + 0.6, size.x * 0.45, size.z + 0.6)
		_add_mesh(roof, _material(roof_color), Vector3(0, size.y + roof.size.y / 2.0, 0))

	var door := BoxMesh.new()
	door.size = Vector3(1.2, 2.2, 0.1)
	_add_mesh(door, _material(Color(0.25, 0.15, 0.12)), Vector3(0, 1.1, size.z / 2.0 + 0.05))

	# Two windows per floor on the front, one per floor on each side.
	_window_material.emission = WINDOW_LIT
	var window := BoxMesh.new()
	window.size = Vector3(0.9, 1.0, 0.1)
	var floors := maxi(1, int(size.y / 2.5))
	for f in floors:
		var y := 1.6 + f * 2.5
		if f > 0 or size.x >= 5.0:
			for x in [-size.x * 0.3, size.x * 0.3]:
				_add_mesh(window, _window_material, Vector3(x, y if f > 0 else y + 0.2, size.z / 2.0 + 0.05))
		var side := MeshInstance3D.new()
		side.mesh = window
		side.material_override = _window_material
		side.position = Vector3(size.x / 2.0 + 0.05, y, 0)
		side.rotation.y = PI / 2.0
		_generated.add_child(side)
		var other := side.duplicate()
		other.position.x = -side.position.x
		_generated.add_child(other)
	_update_windows()

	if not sign_text.is_empty():
		var label := Label3D.new()
		label.text = sign_text
		label.font_size = 96
		label.outline_size = 12
		label.modulate = Color(0.98, 0.9, 0.7)
		label.position = Vector3(0, 2.75, size.z / 2.0 + 0.12)
		_generated.add_child(label)


func _update_windows() -> void:
	_window_material.albedo_color = WINDOW_LIT if windows_lit else WINDOW_DARK
	_window_material.emission_enabled = windows_lit
	_window_material.emission_energy_multiplier = 1.2


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	return material


func _add_mesh(mesh: Mesh, material: Material, at: Vector3) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	_generated.add_child(instance)
