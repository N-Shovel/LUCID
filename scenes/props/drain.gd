class_name Drain
extends StaticBody3D
## One of the house's four DRAINS in the Tide Keeper fight (Ch. 3): the bathtub,
## the kitchen sink, the basement grate and the rain gutter. HOLD E to Bend it
## open: the plug lifts, the water swirls down and `opened` fires (the fight
## lowers the water). `reseal()` closes it again (a memory illusion caught Ren).
##
## `real = false` makes it one of the Keeper's ILLUSION copies (phase 2): it
## looks the same, but Bending it only makes it pop like a bubble, and an Echo
## Call that reaches it shows it up (it shimmers away). PLACEHOLDER look: one
## CSG model per kind (see assets/NEEDED.md).

signal opened(drain: Drain)
## An illusion copy burst (`revealed` = Echo Call showed it up, else it was Bent).
signal popped(drain: Drain, revealed: bool)

enum Kind { BATHTUB, SINK, GRATE, GUTTER }

@export var kind := Kind.BATHTUB
@export var real := true
## The prompt and the debug label.
@export var display_name := "Bathtub drain"

## How high the plug and the swirl sit for each kind (meters).
const PLUG_HEIGHT := [0.22, 0.86, 0.04, 0.3]

var is_open := false
var _plug_y := 0.0

@onready var bend_node: Bendable = $Bend
@onready var plug: Node3D = $Plug
@onready var swirl: Node3D = $Swirl
@onready var label: Label3D = $Label3D


func _ready() -> void:
	for i in Kind.size():
		var model := get_node_or_null("Models/" + Kind.keys()[i].capitalize())
		if model:
			model.visible = i == kind
		var shape := get_node_or_null("Shape" + Kind.keys()[i].capitalize()) as CollisionShape3D
		if shape:
			shape.disabled = i != kind
	_plug_y = PLUG_HEIGHT[kind]
	plug.position.y = _plug_y
	swirl.position.y = _plug_y - 0.02
	label.text = display_name + ("" if real else " (illusion)")
	bend_node.prompt = "Open the drain"
	swirl.visible = false
	add_to_group("echo_call_target")


## Shown and usable (the grate and gutter are hidden until phase 2).
func set_available(on: bool) -> void:
	visible = on
	collision_layer = 1 if on else 0
	bend_node.enabled = on and not is_open


func open_drain() -> void:
	if not real:
		pop(false)
		return
	is_open = true
	bend_node.enabled = false
	AudioManager.play_sound_at("drain", global_position, 4.0)
	var tween := create_tween()
	tween.tween_property(plug, "position:y", _plug_y + 0.6, 0.6)
	swirl.visible = true
	opened.emit(self)


## Closed again: the plug drops back and it can be Bent open once more.
func reseal() -> void:
	if not real or not is_open:
		return
	is_open = false
	swirl.visible = false
	var tween := create_tween()
	tween.tween_property(plug, "position:y", _plug_y, 0.4)
	bend_node.used = false
	bend_node.enabled = visible


## An illusion bursts: it shrinks away with a ripple and is gone for good.
func pop(revealed: bool) -> void:
	if real or not visible:
		return
	bend_node.enabled = false
	collision_layer = 0
	EchoCall.spawn_ring(get_tree().current_scene, global_position + Vector3.UP * 0.2, 1.8, 0.7, Color(1.0, 0.8, 0.5))
	AudioManager.play_sound_at("bubble", global_position, 2.0)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3.ONE * 0.01, 0.5)
	tween.tween_callback(hide)
	popped.emit(self, revealed)


func _process(delta: float) -> void:
	if swirl.visible:
		swirl.rotate_y(delta * 4.0)


# --- Echo Call: illusions can't echo back ----------------------------------------

func is_hit_by_echo_call(origin: Vector3) -> bool:
	return visible and global_position.distance_to(origin) <= 30.0


func on_echo_call(_origin: Vector3) -> void:
	if real:
		# A real drain answers with a small ripple of its own.
		EchoCall.spawn_ring(get_tree().current_scene, global_position + Vector3.UP * 0.2, 1.2, 0.6)
	else:
		pop(true)
