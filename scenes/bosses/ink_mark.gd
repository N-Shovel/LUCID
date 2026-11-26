extends Node3D
## A red-ink X the Examiner slams onto the floor (Story Bible: "temporary damage
## zones shaped like big red Xs").
##
## 1. WARNING (`warn_seconds`): a faint red X shows where it will land.
## 2. INK (`ink_seconds`): the X is wet, bright red. Standing on either bar of the
##    X fills Drowsiness.
## 3. It dries up and disappears.
## PLACEHOLDER look: two crossed flat red bars.

@export var warn_seconds := 1.2
@export var ink_seconds := 4.5
## Drowsiness per second while standing in the wet ink.
@export var drowsiness_per_second := 14.0
## Each bar of the X (length x width), in meters.
@export var bar_length := 5.0
@export var bar_width := 0.9

var is_wet := false

var _material := StandardMaterial3D.new()


func _ready() -> void:
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.albedo_color = Color(0.9, 0.05, 0.08, 0.0)
	for bar in [$BarA, $BarB]:
		var box := BoxMesh.new()
		box.size = Vector3(bar_width, 0.03, bar_length)
		bar.mesh = box
		bar.material_override = _material
	_run()


func _run() -> void:
	# The warning: fades up to a faint X.
	var warn := create_tween()
	warn.tween_property(_material, "albedo_color:a", 0.3, warn_seconds * 0.6)
	await get_tree().create_timer(warn_seconds).timeout
	if not is_inside_tree():
		return
	# SLAM: wet ink.
	is_wet = true
	_material.albedo_color = Color(1.0, 0.08, 0.1, 0.9)
	AudioManager.play_sound_at("splat", global_position, 2.0)
	await get_tree().create_timer(ink_seconds).timeout
	if not is_inside_tree():
		return
	is_wet = false
	burn_out()


func _physics_process(delta: float) -> void:
	if not is_wet:
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player and contains(player.global_position):
		player.drowsiness.add(drowsiness_per_second * delta)


## Is this world point on either bar of the X (ignoring height, up to 1 m above)?
func contains(point: Vector3) -> bool:
	if point.y - global_position.y > 1.0:
		return false
	for bar in [$BarA, $BarB]:
		var local: Vector3 = (bar as Node3D).global_transform.affine_inverse() * point
		if absf(local.x) <= bar_width / 2.0 and absf(local.z) <= bar_length / 2.0:
			return true
	return false


## Dry up and disappear (the fight also calls this to clear the arena).
func burn_out() -> void:
	is_wet = false
	set_physics_process(false)
	var tween := create_tween()
	tween.tween_property(_material, "albedo_color:a", 0.0, 0.6)
	tween.tween_callback(queue_free)
