class_name EchoMemory
extends Marker3D
## The part of a memory Ren never heard (Ch. 3, the Hallway of Doors). While
## `listening` is on, an Echo Call that reaches this spot brings it back: the
## dream answers with an echo from here (3D sound and a ripple) and `heard`
## fires. The area script then plays what was said after Ren left.

signal heard

## Off until the memory has played and Mote asks Ren to listen.
@export var listening := false
## How close Ren must be when calling out (meters).
@export var hear_range := 14.0

var was_heard := false


func _ready() -> void:
	add_to_group("echo_call_target")


func is_hit_by_echo_call(origin: Vector3) -> bool:
	return listening and not was_heard and global_position.distance_to(origin) <= hear_range


func on_echo_call(_origin: Vector3) -> void:
	if not listening or was_heard:
		return
	was_heard = true
	listening = false
	AudioManager.play_sound_at("echo_return", global_position, 4.0)
	EchoCall.spawn_ring(get_tree().current_scene, global_position, 2.5, 0.9)
	heard.emit()


## Where Mote's hint arrow points while it's waiting to be heard.
func get_hint_position() -> Vector3:
	return global_position
