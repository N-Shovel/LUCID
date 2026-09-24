class_name DreamError
extends Node
## Component: marks its parent prop as a "dream error" (something wrong with the dream).
##
## How to use: add a DreamError node as a direct child of a prop. The prop needs a
## collider (e.g. a StaticBody3D) somewhere near it so the player's aim ray can hit it.
## The aim ray checks the hit collider and up to 3 of its parents for components.
##
## Looking at it for `notice_time` seconds marks it noticed and fills Lucidity.

signal noticed

@export var lucidity_reward := 34.0
@export var notice_time := 1.0
## Must be at least this close to notice it (raise it for big, far-off errors like
## the clock tower, so casual glances across a room don't count).
@export var max_range := 20.0
## If on, Mote's hint arrow points at this until it's noticed (tutorials).
@export var show_mote_hint := false
## Optional: a conversation id that plays (without stopping the player) when noticed.
@export var mote_line := ""

var is_noticed := false


func _ready() -> void:
	add_to_group("dream_error")
	if show_mote_hint:
		add_to_group("mote_hint")


func notice() -> void:
	if is_noticed:
		return
	is_noticed = true
	remove_from_group("mote_hint")
	noticed.emit()
	if not mote_line.is_empty():
		DialogueManager.start(mote_line, false)


## Where Mote's hint arrow should point.
func get_hint_position() -> Vector3:
	return (get_parent() as Node3D).global_position
