extends Node3D
## A desk the Examiner hurls at Ren in Phase 3 (Story Bible: "falling desks").
## Approved adaptation: every projectile comes from the Examiner's direction, so
## the desk is THROWN from the top of the Examiner in a high, slow arc, and a red
## ring on the floor shows where it will land the whole time it's in the air.
## Landing on Ren adds Drowsiness and knocks them back. Then it fades away.
## PLACEHOLDER look: a school desk (box top + legs), spinning as it flies.

@export var flight_seconds := 1.6
@export var arc_height := 6.0
@export var hit_radius := 1.6
@export var drowsiness := 20.0

var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _ring_material := StandardMaterial3D.new()

@onready var desk: Node3D = $Desk
@onready var ring: MeshInstance3D = $Ring


func _ready() -> void:
	_ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_material.albedo_color = Color(1, 0.1, 0.1, 0.35)
	_ring_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring.material_override = _ring_material


## Throw from `from` (top of the Examiner) to the floor point `to`.
func throw(from: Vector3, to: Vector3) -> void:
	_from = from
	_to = to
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
