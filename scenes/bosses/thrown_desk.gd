extends Node3D
## A desk the Examiner hurls at Ren in Phase 3 (Story Bible: "falling desks").
## Approved adaptation: every projectile comes from the Examiner's direction, so
## the desk is THROWN from the top of the Examiner in a high, slow arc, and a red
## ring on the floor shows where it will land the whole time it's in the air.
## Landing on Ren adds Drowsiness and knocks them back. Then it fades away.
## PLACEHOLDER look: a school desk (box top + legs), spinning as it flies, or a
## school chair built from boxes (`chair`; see assets/NEEDED.md).
## Before it flies, the Examiner holds it in its hand (hold()).

## A chair instead of a desk.
@export var chair := false

@export var flight_seconds := 1.6
@export var arc_height := 6.0
@export var hit_radius := 1.6
@export var drowsiness := 20.0

var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _ring_material := StandardMaterial3D.new()
## While held: the hand it follows (cleared by throw()).
var _held_by: Node3D

@onready var desk: Node3D = $Desk
@onready var ring: MeshInstance3D = $Ring


func _ready() -> void:
	_ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_material.albedo_color = Color(1, 0.1, 0.1, 0.35)
	_ring_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring.material_override = _ring_material
	ring.visible = false
	if chair:
		$Desk/Model.hide()
		_build_chair()


func _process(_delta: float) -> void:
	if _held_by and is_instance_valid(_held_by):
		desk.global_position = _held_by.global_position + Vector3.DOWN * 0.4
		desk.global_rotation = _held_by.global_rotation


## Follow a hand until thrown (the ring stays hidden: the landing spot isn't known yet).
func hold(hand: Node3D) -> void:
	_held_by = hand


func _build_chair() -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.55, 0.36, 0.2)
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.25, 0.27, 0.3)
	metal.metallic = 0.6
	var parts := [[Vector3(0.75, 0.08, 0.7), Vector3(0, 0.7, 0), wood],
			[Vector3(0.75, 0.5, 0.06), Vector3(0, 1.1, 0.33), wood]]
	for x in [-0.32, 0.32]:
		for z in [-0.3, 0.3]:
			parts.append([Vector3(0.06, 0.7, 0.06), Vector3(x, 0.35, z), metal])
	for part in parts:
		var mesh := BoxMesh.new()
		mesh.size = part[0]
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.position = part[1] * 1.3
		node.scale = Vector3.ONE * 1.3
		node.material_override = part[2]
		desk.add_child(node)


## Throw from `from` (top of the Examiner) to the floor point `to`.
func throw(from: Vector3, to: Vector3) -> void:
	_from = from
	_to = to
	_held_by = null
	ring.visible = true
	# The ring stays on the landing spot while the desk flies (this node sits there).
	global_position = to
	desk.global_position = from
	var tween := create_tween()
	tween.tween_method(_fly, 0.0, 1.0, flight_seconds)
	tween.tween_callback(_land)


func _fly(t: float) -> void:
	# A straight line from the hand to the landing spot, lifted by a parabola.
	var point := _from.lerp(_to, t) + Vector3.UP * arc_height * 4.0 * t * (1.0 - t)
	desk.global_position = point
	desk.rotation = Vector3(t * 5.0, t * 3.0, 0.0)
	_ring_material.albedo_color.a = 0.25 + 0.5 * t


func _land() -> void:
	desk.global_position = _to
	desk.rotation = Vector3(0, randf() * TAU, 0)
	AudioManager.play_sound_at("thud", _to + Vector3.UP, 4.0)
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player and not player.is_movement_locked():
		var flat := Vector3(player.global_position.x - _to.x, 0.0, player.global_position.z - _to.z)
		if flat.length() < hit_radius and player.global_position.y - _to.y < 2.0:
			player.drowsiness.add(drowsiness)
			player.apply_knockback(flat.normalized() * 5.0 + Vector3.UP * 3.0)
			AudioManager.play_sound("hurt")
	ring.visible = false
	var tween := create_tween()
	tween.tween_interval(1.0)
	tween.tween_property(desk, "scale", Vector3.ONE * 0.05, 0.5)
	tween.tween_callback(queue_free)


## The fight clears the arena with this.
func burn_out() -> void:
	queue_free()
