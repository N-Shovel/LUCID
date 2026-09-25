extends Area3D
## Ember wisp: a slow homing fireball the Lamplighter throws (Phase 1 and 3).
## It drifts toward the player, turning only gently, so you can outwalk it or
## step aside. Touching it adds Drowsiness (the game's "damage").
## Pulse or Dawnbreak snuffs it out. It burns out by itself after `lifetime`.
## PLACEHOLDER look: a glowing orange ball with a light.

@export var speed := 3.2
## How fast it can turn toward the player (radians per second). Low = dodgeable.
@export var turn_rate := 1.1
@export var lifetime := 7.0
@export var drowsiness := 14.0

var _velocity := Vector3.ZERO
var _age := 0.0
var _dying := false


func _ready() -> void:
	add_to_group("pulse_target")
	add_to_group("dawnbreak_target")
	body_entered.connect(_on_body_entered)
	var player := _player()
	if player:
		_velocity = (_target_point(player) - global_position).normalized() * speed


func _physics_process(delta: float) -> void:
	if _dying:
		return
	_age += delta
	if _age > lifetime:
		burn_out()
		return
	var player := _player()
	if player and not player.is_movement_locked():
		var wanted := (_target_point(player) - global_position).normalized()
		var current := _velocity.normalized()
		# Turn toward the player, but only by turn_rate per second.
		var angle := current.angle_to(wanted)
		if angle > 0.001:
			var axis := current.cross(wanted).normalized()
			if axis.length() > 0.5:
				current = current.rotated(axis, minf(angle, turn_rate * delta))
		_velocity = current * speed
	global_position += _velocity * delta


## Aim at the player's chest.
func _target_point(player: Node3D) -> Vector3:
	return player.global_position + Vector3.UP * 1.1


func _player() -> Node3D:
	return get_tree().get_first_node_in_group("player") as Node3D


func _on_body_entered(body: Node3D) -> void:
	if _dying or not body.is_in_group("player"):
		return
	body.drowsiness.add(drowsiness)
	body.apply_knockback(_velocity.normalized() * 3.0 + Vector3.UP * 2.0)
	AudioManager.play_sound("hurt")
	burn_out()


## Called by Pulse: the wisp is blown out.
func apply_pulse(_impulse: Vector3) -> void:
	burn_out()


## Called by Dawnbreak.
func on_dawnbreak(_full_power: bool) -> void:
	burn_out()


## Fade and shrink away, then delete itself.
func burn_out() -> void:
	if _dying:
		return
	_dying = true
	set_deferred("monitoring", false)
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "scale", Vector3.ONE * 0.05, 0.25)
	tween.tween_property($Light, "light_energy", 0.0, 0.25)
	tween.chain().tween_callback(queue_free)
