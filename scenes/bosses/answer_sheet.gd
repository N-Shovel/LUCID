extends Node3D
## An ANSWER SHEET orbiting the Examiner: its weak point (Story Bible: "Ren must
## Pulse them into the Examiner's face. Each hit cracks its grade-circle face").
## Approved adaptation: any sheet caught in the Pulse cone flies at the Examiner's
## face AUTOMATICALLY (no aiming needed). After a hit, a new sheet folds back into
## the orbit a few seconds later.
##
## The fight places the sheets (`orbit_center`, `start_angle`) and switches them
## on and off (`set_enabled`). It listens to `hit_face`.
## PLACEHOLDER look: a big white sheet of paper with ruled lines and "ANSWERS".

signal hit_face

@export var orbit_radius := 5.0
@export var orbit_height := 1.5
## Radians per second around the Examiner.
@export var orbit_speed := 0.35
@export var respawn_seconds := 4.0
@export var flight_seconds := 0.7

## The point the sheets circle around (the Examiner's feet).
var orbit_center := Vector3.ZERO
## Where a pulsed sheet flies to (the Examiner's face). Set by the fight.
var face_target := Vector3(0, 6, 0)
var angle := 0.0

enum State { OFF, ORBIT, FLYING, GONE }
var state := State.OFF


func _ready() -> void:
	add_to_group("pulse_target")
	visible = false


## Switch it on (it joins the orbit) or off (hidden, can't be hit).
func set_enabled(on: bool) -> void:
	if on:
		if state == State.OFF:
			_return_to_orbit(0.4)
	else:
		state = State.OFF
		visible = false


func is_orbiting() -> bool:
	return state == State.ORBIT


func _physics_process(delta: float) -> void:
	if state != State.ORBIT:
		return
	angle = wrapf(angle + orbit_speed * delta, 0.0, TAU)
	global_position = _orbit_point()
	# Flutter: tip back and forth, and always face outward.
	var t := Time.get_ticks_msec() / 1000.0
	rotation = Vector3(sin(t * 2.3 + angle) * 0.25, angle, sin(t * 1.7 + angle) * 0.15)


func _orbit_point() -> Vector3:
	return orbit_center + Vector3(sin(angle) * orbit_radius, orbit_height + sin(angle * 3.0) * 0.25, cos(angle) * orbit_radius)


## Pulse aims at its middle.
func get_pulse_point() -> Vector3:
	return global_position


## Called by Pulse: off it goes, straight into the Examiner's face.
func apply_pulse(_impulse: Vector3) -> void:
	if state != State.ORBIT:
		return
	state = State.FLYING
	AudioManager.play_sound_at("paper", global_position, 2.0)
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "global_position", face_target, flight_seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "rotation", Vector3(TAU * 2.0, rotation.y, 0.0), flight_seconds)
	tween.chain().tween_callback(_arrive)


func _arrive() -> void:
	if state != State.FLYING:
		return
	state = State.GONE
	visible = false
	hit_face.emit()
	await get_tree().create_timer(respawn_seconds).timeout
	if state == State.GONE:
		_return_to_orbit(0.6)


## Fold back into the orbit (grows from nothing).
func _return_to_orbit(seconds: float) -> void:
	state = State.ORBIT
	global_position = _orbit_point()
	visible = true
	scale = Vector3.ONE * 0.05
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3.ONE, seconds)
