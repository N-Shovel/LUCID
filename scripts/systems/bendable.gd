class_name Bendable
extends Node
## Component: lets the player HOLD E on its parent prop to Bend it, spending Lucidity.
##
## This base class handles the glow, cost and "used up" state. Each kind of Bend is
## a script that extends this one and overrides _do_bend() (see bend_rearrange.gd,
## bend_move.gd, bend_freeze.gd). Place it as a direct child of the prop.

signal bent

@export var lucidity_cost := 25.0
## Seconds E has to be held.
@export var bend_time := 0.8
@export var max_range := 12.0
## One-shot bends (crates -> stairs) can only happen once.
@export var one_shot := true
## Shown on screen as "[Hold E] <prompt>".
@export var prompt := "Bend"

var used := false

## One shared glow material (rim light that pulses; see bend_glow.gdshader).
const GLOW_MATERIAL := preload("res://scripts/systems/bend_glow_material.tres")


func _ready() -> void:
	add_to_group("bendable")


func can_bend() -> bool:
	return not (one_shot and used)


func bend() -> void:
	used = true
	set_highlighted(false)
	AudioManager.play_sound("bend")
	_do_bend()
	bent.emit()


## Override this in a subclass: what actually happens when the Bend completes.
func _do_bend() -> void:
	pass


## The aim ray calls this when the player starts/stops aiming at the prop.
func set_highlighted(on: bool) -> void:
	var glowing := on and can_bend()
	for geometry in _geometry(get_parent()):
		geometry.material_overlay = GLOW_MATERIAL if glowing else null


## Every visible mesh/CSG shape under `node`.
func _geometry(node: Node) -> Array[GeometryInstance3D]:
	var found: Array[GeometryInstance3D] = []
	for child in node.get_children():
		if child is GeometryInstance3D and not child is Label3D:
			found.append(child)
		found.append_array(_geometry(child))
	return found
