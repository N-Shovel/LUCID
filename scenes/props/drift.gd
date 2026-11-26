extends Node3D
## Makes something look like it's floating in water: a slow bob and sway.
## Put it on the VISIBLE part (a mesh or a group of meshes), not on a body that
## other code moves, because it sets its own position and rotation every frame
## (around where it started).

@export var bob_height := 0.08
@export var sway_degrees := 4.0
## Seconds for one full bob.
@export var period := 5.0

@onready var _base_position := position
@onready var _base_rotation := rotation
## A different start for each piece, so they don't move in step.
@onready var _offset := fmod(absf(global_position.x * 1.7 + global_position.z * 0.9), TAU)


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0 * TAU / period + _offset
	position = _base_position + Vector3.UP * sin(t) * bob_height
	rotation = _base_rotation + Vector3(sin(t * 0.7), 0.0, cos(t * 0.9)) * deg_to_rad(sway_degrees)
