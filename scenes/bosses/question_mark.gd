extends Node3D
## A QUESTION MARK the Examiner throws (Story Bible: "spinning projectiles that
## bounce off walls"). Approved adaptation for the Examiner's "bullet-hell": it
## comes from the Examiner's direction, glows, and moves SLOWLY, so you can see it
## coming and step aside. It flies flat across the hall and bounces off the
## arena wall a couple of times, then fades.
##
## Touching it adds Drowsiness. Pulse knocks it away; Dawnbreak burns it out.
## PLACEHOLDER look: two crossed red "?" signs, spinning, with a red light.

@export var speed := 4.5
@export var drowsiness := 14.0
@export var bounces := 2
@export var lifetime := 14.0
## Distance from Ren's chest that counts as a hit.
@export var hit_radius := 0.85
## The arena it bounces inside (a circle on the floor).
var arena_center := Vector3.ZERO
var arena_radius := 13.5
var velocity := Vector3.ZERO

var _age := 0.0
var _dying := false

@onready var spinner: Node3D = $Spinner


func _ready() -> void:
	add_to_group("pulse_target")
	add_to_group("dawnbreak_target")


## Send it toward a point (flat: it keeps its height).
func launch_toward(point: Vector3) -> void:
	var direction := point - global_position
	direction.y = 0.0
	velocity = direction.normalized() * speed


func _physics_process(delta: float) -> void:
	if _dying:
		return
	spinner.rotation.y += delta * 5.0
	_age += delta
	if _age > lifetime:
		burn_out()
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	# Like everything else, it holds still while a cutscene or dialogue has Ren.
	if player and player.is_movement_locked():
		return
	global_position += velocity * delta
	_bounce_off_wall()
	if player and global_position.distance_to(player.global_position + Vector3.UP * 1.0) < hit_radius:
		player.drowsiness.add(drowsiness)
		player.apply_knockback(Vector3(velocity.x, 0.0, velocity.z).normalized() * 3.0 + Vector3.UP * 2.0)
		AudioManager.play_sound("hurt")
		burn_out()


func _bounce_off_wall() -> void:
	var flat := Vector3(global_position.x - arena_center.x, 0.0, global_position.z - arena_center.z)
	if flat.length() < arena_radius:
		return
	var normal := flat.normalized()
	if velocity.dot(normal) <= 0.0:
		return
	if bounces <= 0:
		burn_out()
		return
	bounces -= 1
	velocity = velocity.bounce(normal)
	AudioManager.play_sound_at("clink", global_position, -4.0)


## Called by Pulse: knocked away in the direction of the push.
func apply_pulse(impulse: Vector3) -> void:
	var push := Vector3(impulse.x, 0.0, impulse.z)
	if push.length() > 0.01:
		velocity = push.normalized() * speed * 1.6


func on_dawnbreak(_full_power: bool) -> void:
	burn_out()


## Fade and shrink away, then delete itself.
func burn_out() -> void:
	if _dying:
		return
	_dying = true
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "scale", Vector3.ONE * 0.05, 0.3)
	tween.tween_property($Light, "light_energy", 0.0, 0.3)
	tween.chain().tween_callback(queue_free)
