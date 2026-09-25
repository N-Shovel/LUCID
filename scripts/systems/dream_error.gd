class_name DreamError
extends Node
## Component: marks its parent prop as a "dream error" (something wrong with the dream).
##
## How to use: add a DreamError node as a direct child of a prop. The prop needs a
## collider (e.g. a StaticBody3D) somewhere near it so the player's aim ray can hit it.
## The aim ray checks the hit collider and up to 3 of its parents for components.
##
## Looking at it THROUGH THE DREAM LENS for `notice_time` seconds marks it noticed
## and fills Lucidity. Without the lens it can't be noticed at all.
##
## LENS-ONLY errors (lens_only = true) look normal to the naked eye. While the lens
## is up they shimmer, and `lens_amount_changed` tells the prop how far the lens is
## raised so it can show what's wrong (wrong_shadow.gd crossfades its shadow).
## Once noticed, the prop stays in its "wrong" look.

signal noticed
## 0..1: how far the Dream Lens is raised (lens-only errors only). Stays at 1
## after the error has been noticed.
signal lens_amount_changed(amount: float)

const SHIMMER_SHADER := preload("res://scripts/systems/lens_shimmer.gdshader")

@export var lucidity_reward := 34.0
@export var notice_time := 0.6
## Only visible through the Dream Lens (see the top of this file).
@export var lens_only := false
## Must be at least this close to notice it (raise it for big, far-off errors like
## the clock tower, so casual glances across a room don't count).
@export var max_range := 20.0
## If on, Mote's hint arrow points at this until it's noticed (tutorials).
@export var show_mote_hint := false
## Optional: a conversation id that plays (without stopping the player) when noticed.
@export var mote_line := ""

var is_noticed := false


var _shimmer: ShaderMaterial


func _ready() -> void:
	add_to_group("dream_error")
	if show_mote_hint:
		add_to_group("mote_hint")
	if lens_only:
		add_to_group("lens_reveal")
		_shimmer = ShaderMaterial.new()
		_shimmer.shader = SHIMMER_SHADER
		# Start in the normal-looking state (after the prop has set itself up).
		lens_amount_changed.emit.call_deferred(0.0)


## Called by the Dream Lens (group "lens_reveal") while it rises or lowers.
func set_lens_amount(amount: float) -> void:
	if is_noticed:
		return
	_shimmer.set_shader_parameter("amount", amount)
	for geometry in _geometry(get_parent()):
		# Don't replace another overlay (e.g. a Bend glow) with the shimmer.
		if geometry.material_overlay == null or geometry.material_overlay == _shimmer:
			geometry.material_overlay = _shimmer if amount > 0.0 else null
	lens_amount_changed.emit(amount)


func _geometry(node: Node) -> Array[GeometryInstance3D]:
	var found: Array[GeometryInstance3D] = []
	for child in node.get_children():
		if child is GeometryInstance3D and not child is Label3D:
			found.append(child)
		found.append_array(_geometry(child))
	return found


func notice() -> void:
	if is_noticed:
		return
	if lens_only:
		# Seen for what it is: stop shimmering, but keep the "wrong" look.
		set_lens_amount(0.0)
		remove_from_group("lens_reveal")
		lens_amount_changed.emit(1.0)
	is_noticed = true
	remove_from_group("mote_hint")
	noticed.emit()
	if not mote_line.is_empty():
		DialogueManager.start(mote_line, false)


## Where Mote's hint arrow should point.
func get_hint_position() -> Vector3:
	return (get_parent() as Node3D).global_position
