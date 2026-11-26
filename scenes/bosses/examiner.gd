extends Node3D
## The Examiner (Chapter 2 boss): a towering figure built from stacked desks,
## chalkboards and dripping red ink, with a face that is a single giant grade
## circle (Story Bible). It stands in the middle of the lecture hall and turns
## to follow Ren; it never walks.
##
## Like the Lamplighter, this script only knows how to MOVE and LOOK (throw,
## slam, crack, heal, collapse...). scenes/bosses/examiner_fight.gd decides when.
## Being hit: Pulse calls apply_pulse() and Dawnbreak calls on_dawnbreak(); both
## pass the news on through signals so the fight decides whether it counts.
## Faces -Z. Origin at its feet.

signal pulsed(impulse: Vector3)
signal dawnbroken(full_power: bool)

const FACE_COLOR := Color(0.96, 0.94, 0.88)
const HIT_COLOR := Color(1, 1, 1)
const HEAL_COLOR := Color(1, 0.2, 0.15)

## Mote's enemy warnings show a chevron while this is true (the fight sets it).
var threatening := false
## Dawnbreak only reaches it from this close (meters from its middle, flat): Ren
## has to walk through the storm to its base.
var dawnbreak_range := 7.0

@onready var head: Node3D = $Head
@onready var face: MeshInstance3D = $Head/Face
@onready var ring: MeshInstance3D = $Head/Ring
@onready var grade: Label3D = $Head/Grade
@onready var arm_left: Node3D = $ArmLeft
@onready var arm_right: Node3D = $ArmRight
@onready var desks: Node3D = $Desks
@onready var ink: Node3D = $Ink
@onready var question: Node3D = $Question
@onready var body_shape: CollisionShape3D = $Body/CollisionShape3D
@onready var head_light: OmniLight3D = $Head/Light

var _face_material: StandardMaterial3D
var _pose_tween: Tween
## Each desk's place in the tower (so collapse can be undone by the debug starts).
var _desk_homes: Dictionary = {}


func _ready() -> void:
	add_to_group("enemy")
	add_to_group("pulse_target")
	add_to_group("dawnbreak_target")
	_face_material = face.get_active_material(0).duplicate()
	face.material_override = _face_material
	for desk in desks.get_children():
		_desk_homes[desk] = desk.transform
	set_sheet_damage(0.0)


# --- Being hit ------------------------------------------------------------------

func apply_pulse(impulse: Vector3) -> void:
	pulsed.emit(impulse)


## Pulse aims at its middle.
func get_pulse_point() -> Vector3:
	return global_position + Vector3.UP * 2.0


func is_hit_by_dawnbreak() -> bool:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return false
	var flat := Vector3(player.global_position.x - global_position.x, 0.0, player.global_position.z - global_position.z)
	return flat.length() <= dawnbreak_range * scale.x


func on_dawnbreak(full_power: bool) -> void:
	dawnbroken.emit(full_power)


func is_threatening() -> bool:
	return threatening


## Where answer sheets fly to.
func get_face_position() -> Vector3:
	return face.global_position


# --- Looks ----------------------------------------------------------------------

## Answer sheets spread cracks across the grade circle. Phase 3 finishes the split.
func set_sheet_damage(ratio: float) -> void:
	_set_fracture(ratio * 0.8)


func _set_fracture(amount: float) -> void:
	face.set_instance_shader_parameter("fracture", amount)
	ring.set_instance_shader_parameter("fracture", amount)


## Phase 3: the whole face splits. Every crack shows, the grade falls off, and the
## red light behind it glows through.
func crack_fully() -> void:
	_set_fracture(1.0)
	grade.visible = false
	head_light.light_color = Color(1, 0.15, 0.1)
	head_light.light_energy = 4.0
	head.rotation.z = deg_to_rad(4.0)


## A white flash on the face when an answer sheet hits it.
func flash_hit() -> void:
	var tween := create_tween()
	tween.tween_property(_face_material, "albedo_color", HIT_COLOR, 0.05)
	tween.tween_property(_face_material, "albedo_color", FACE_COLOR, 0.35)


## Ren answered its question (YES or NO): it glows red and grows a little bigger.
func heal(seconds: float = 0.8) -> void:
	var tween := create_tween().set_parallel()
	tween.tween_property(_face_material, "albedo_color", HEAL_COLOR, seconds * 0.3)
	tween.tween_property(self, "scale", Vector3.ONE * minf(scale.x + 0.06, 1.45), seconds)
	tween.chain().tween_property(_face_material, "albedo_color", FACE_COLOR, seconds * 0.7)


## Phase 3: it TOWERS over Ren.
func tower(seconds: float) -> void:
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "scale", Vector3.ONE * 1.25, maxf(seconds, 0.001))
	await tween.finished


## Turn to face a point (smoothly).
func face_toward(point: Vector3, delta: float) -> void:
	var to_point := point - global_position
	var yaw := atan2(-to_point.x, -to_point.z)
	rotation.y = lerp_angle(rotation.y, yaw, 1.0 - exp(-3.0 * delta))


## Raise the right chalkboard arm (wind-up for a throw), then fling it forward.
func throw_pose(seconds: float) -> void:
	_pose(arm_right, -150.0, seconds * 0.6)
	await get_tree().create_timer(seconds * 0.6).timeout
	_pose(arm_right, -60.0, seconds * 0.15)
	await get_tree().create_timer(seconds * 0.4).timeout
	_pose(arm_right, 0.0, 0.4)


## Lift the left chalkboard arm high, then slam it down (red ink).
func slam_pose(seconds: float) -> void:
	_pose(arm_left, -170.0, seconds * 0.7)
	await get_tree().create_timer(seconds * 0.7).timeout
	_pose(arm_left, -20.0, seconds * 0.12)
	await get_tree().create_timer(seconds * 0.5).timeout
	_pose(arm_left, 0.0, 0.5)


## Both arms out wide (summoning the Mara-Echo; asking its question).
func spread_arms(on: bool, seconds: float = 0.6) -> void:
	_pose(arm_left, -100.0 if on else 0.0, seconds, 30.0 if on else 0.0)
	_pose(arm_right, -100.0 if on else 0.0, seconds, -30.0 if on else 0.0)


func reset_pose() -> void:
	_pose(arm_left, 0.0, 0.3)
	_pose(arm_right, 0.0, 0.3)


func _pose(arm: Node3D, pitch_degrees: float, seconds: float, roll_degrees: float = 0.0) -> void:
	var tween := arm.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(arm, "rotation_degrees:x", pitch_degrees, maxf(seconds, 0.001))
	tween.tween_property(arm, "rotation_degrees:z", roll_degrees, maxf(seconds, 0.001))


# --- Defeat -----------------------------------------------------------------------

## It collapses into a heap of desks and blank paper, and the red ink drains away.
## (Its collider switches off so Ren can walk into the heap.)
func collapse(seconds: float) -> void:
	threatening = false
	body_shape.set_deferred("disabled", true)
	question.visible = false
	var duration := maxf(seconds, 0.001)
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var i := 0
	for desk: Node3D in desks.get_children():
		# Each desk tumbles down to a spot on the floor around the base.
		var angle := i * 2.4
		var radius := 0.6 + fmod(i * 0.37, 1.6)
		var height := 0.4 + (i % 3) * 0.35
		var landing := Vector3(sin(angle) * radius, height, cos(angle) * radius)
		tween.tween_property(desk, "position", landing, duration * randf_range(0.6, 1.0))
		tween.tween_property(desk, "rotation", Vector3(randf_range(-1.2, 1.2), randf() * TAU, randf_range(-1.2, 1.2)), duration)
		i += 1
	tween.tween_property(head, "position", Vector3(1.2, 0.5, 0.4), duration)
	tween.tween_property(head, "rotation", Vector3(-PI / 2.0, 0.3, 0.0), duration)
	tween.tween_property(arm_left, "position", Vector3(-2.0, 0.2, 0.5), duration)
	tween.tween_property(arm_left, "rotation", Vector3(PI / 2.0, 0.0, 0.4), duration)
	tween.tween_property(arm_right, "position", Vector3(2.0, 0.2, -0.6), duration)
	tween.tween_property(arm_right, "rotation", Vector3(PI / 2.0, 0.6, -0.3), duration)
	tween.tween_property(head_light, "light_energy", 0.0, duration)
	# The red ink drains away (a little after the collapse).
	tween.tween_property(ink, "scale", Vector3(1.0, 0.01, 1.0), duration * 1.5).set_delay(duration * 0.5)
	tween.chain().tween_callback(func(): ink.visible = false)
	$BlankPaper.visible = true
	$BlankPaper.scale = Vector3.ONE * 0.01
	tween.tween_property($BlankPaper, "scale", Vector3.ONE, duration).set_delay(duration * 0.4)
	await tween.finished


## The debug menu's "Defeated" start: already a heap.
func set_collapsed() -> void:
	await collapse(0.0)
