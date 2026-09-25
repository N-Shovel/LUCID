extends CharacterBody3D
## TEST ENEMY for the Phase 1 test room: a slow Drowser stand-in.
## - Drifts toward the player when they come near its home spot.
## - Yawns when close, filling Drowsiness.
## - Pulse knocks it back; Bend (its BendFreeze child) freezes it; Dawnbreak stuns it.
## The real Drowser (Phase 2) will use NavigationAgent3D instead of walking straight.

@export var move_speed := 1.4
## Only chases while the player is within this distance of its home spot.
@export var leash_range := 11.0
@export var yawn_range := 2.6
@export var drowsiness_per_second := 14.0

var _home: Vector3
var _knockback := Vector3.ZERO
var _frozen_left := 0.0
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _material := StandardMaterial3D.new()

@onready var body_mesh: MeshInstance3D = $Body

const NORMAL_COLOR := Color(0.45, 0.3, 0.6)
const FROZEN_COLOR := Color(0.55, 0.8, 1.0)


func _ready() -> void:
	add_to_group("enemy")
	add_to_group("pulse_target")
	add_to_group("dawnbreak_target")
	_home = global_position
	body_mesh.material_override = _material
	_material.albedo_color = NORMAL_COLOR


## Called by Pulse.
func apply_pulse(impulse: Vector3) -> void:
	_knockback = Vector3(impulse.x, 0.0, impulse.z)


## Aim Pulse at the middle of the body, not the feet.
func get_pulse_point() -> Vector3:
	return global_position + Vector3.UP * 0.9


## Called by BendFreeze.
func freeze(seconds: float) -> void:
	_frozen_left = seconds


## Called by Dawnbreak (same as a freeze, for the test room).
func on_dawnbreak(full_power: bool) -> void:
	_frozen_left = 7.0 if full_power else 4.0


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta

	var player := get_tree().get_first_node_in_group("player") as Node3D

	if _frozen_left > 0.0:
		_frozen_left -= delta
		velocity.x = 0.0
		velocity.z = 0.0
	elif _knockback.length() > 0.2:
		velocity.x = _knockback.x
		velocity.z = _knockback.z
		_knockback = _knockback.move_toward(Vector3.ZERO, 25.0 * delta)
	else:
		var goal := _home
		if player and player.global_position.distance_to(_home) < leash_range:
			goal = player.global_position
		var to_goal := goal - global_position
		to_goal.y = 0.0
		var stop_distance := yawn_range * 0.6 if goal != _home else 0.3
		var direction := to_goal.normalized() if to_goal.length() > stop_distance else Vector3.ZERO
		velocity.x = direction.x * move_speed
		velocity.z = direction.z * move_speed
		if direction != Vector3.ZERO:
			look_at(global_position + direction, Vector3.UP)
	move_and_slide()

	_material.albedo_color = FROZEN_COLOR if _frozen_left > 0.0 else NORMAL_COLOR
	_update_yawn(player, delta)


func _update_yawn(player: Node3D, delta: float) -> void:
	var yawning := _frozen_left <= 0.0 and player != null \
		and global_position.distance_to(player.global_position) < yawn_range
	if yawning:
		player.drowsiness.add(drowsiness_per_second * delta)
		# Placeholder "yawn": the body slowly stretches up and down.
		body_mesh.scale.y = 1.0 + 0.15 * sin(Time.get_ticks_msec() / 180.0)
	else:
		body_mesh.scale.y = 1.0
