extends Node3D
## The Lamplighter: a lanky old man with a lantern for a head.
## Phase 2a only uses him in the Lantern Streets sighting (he lights lanterns on
## a rooftop, then blows them out). The boss fight (Phase 2b) builds on this scene.
## PLACEHOLDER look: tall dark coat, thin limbs, glowing lantern head.

@onready var head_light: OmniLight3D = $Head/Light
@onready var head_glow: MeshInstance3D = $Head/Glass
@onready var arm: Node3D = $ArmRight

var _head_material: StandardMaterial3D


func _ready() -> void:
	_head_material = head_glow.get_active_material(0).duplicate()
	head_glow.material_override = _head_material


## Glide to a spot (he doesn't walk so much as drift), facing where he's going.
func glide_to(target: Vector3, seconds: float) -> void:
	var flat := Vector3(target.x, global_position.y, target.z)
	if flat.distance_to(global_position) > 0.01:
		look_at(flat, Vector3.UP)
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "global_position", target, seconds)
	await tween.finished


## Turn to face a point (e.g. the player) over `seconds`.
func face(point: Vector3, seconds: float) -> void:
	var to_point := point - global_position
	var yaw := atan2(-to_point.x, -to_point.z)
	yaw = rotation.y + wrapf(yaw - rotation.y, -PI, PI)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "rotation:y", yaw, seconds)
	await tween.finished


## Raise the long arm toward a lantern (lighting it or snuffing it), then lower it.
func reach(seconds: float = 0.8) -> void:
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(arm, "rotation:x", deg_to_rad(120.0), seconds * 0.5)
	tween.tween_property(arm, "rotation:x", 0.0, seconds * 0.5)
	await tween.finished


## Brighten or dim his head-lantern (it flickers in the boss fight).
func set_head_brightness(amount: float, seconds: float = 0.3) -> void:
	var tween := create_tween().set_parallel()
	tween.tween_property(head_light, "light_energy", 3.0 * amount, seconds)
	tween.tween_property(_head_material, "emission_energy_multiplier", 3.0 * amount, seconds)


## Fade away (he vanishes after blowing out the streets).
func vanish(seconds: float = 0.8) -> void:
	set_head_brightness(0.0, seconds)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3(0.05, 1.3, 0.05), seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	await tween.finished
	visible = false
