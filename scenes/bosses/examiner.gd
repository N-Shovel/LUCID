extends Node3D
## The Examiner (Chapter 2 boss): a towering figure built from stacked desks,
## chalkboards and dripping red ink, with a face that is a single giant grade
## circle (Story Bible). It stands in the middle of the lecture hall and turns
## to follow Ren; it never walks.
##
## It has no rigged model (it is a pile of separate desks), so its body language
## is made of the pieces themselves: the tower sways and breathes, its desks
## rattle when it moves, it leans into every throw, stamps when it slams ink,
## rocks back when a sheet hits its face, nods each word of its question, rises
## out of a heap of desks in the intro and comes down top first in its defeat.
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
## The head's and arms' places, and the ink's (rise() puts them back).
var _part_homes: Dictionary = {}

## Body language, blended by tweens and applied in _process (radians / meters):
## _lean tips the tower forward (+) or back (-), _dip sinks it (a stamp),
## _nod pitches the head forward, _rattle shakes the desks (decays by itself).
var _lean := 0.0
var _dip := 0.0
var _nod := 0.0
var _rattle := 0.0
var _time := 0.0
## A heap of desks: no swaying (collapse/rise move the pieces themselves).
var collapsed := false
var _home_y := 0.0


func _ready() -> void:
	add_to_group("enemy")
	add_to_group("pulse_target")
	add_to_group("dawnbreak_target")
	_face_material = face.get_active_material(0).duplicate()
	face.material_override = _face_material
	for desk in desks.get_children():
		_desk_homes[desk] = desk.transform
	for part in [head, arm_left, arm_right, ink]:
		_part_homes[part] = part.transform
	_home_y = position.y
	set_sheet_damage(0.0)


func _process(delta: float) -> void:
	if collapsed:
		return
	_time += delta
	_rattle = move_toward(_rattle, 0.0, delta * 1.6)
	# The tower breathes and sways a little on its stack of desks (it faces Ren
	# with rotation.y; the sway and lean use the other two axes).
	rotation.x = sin(_time * 0.7) * 0.012 - _lean
	rotation.z = sin(_time * 0.5 + 1.0) * 0.018
	position.y = _home_y - _dip
	head.rotation.x = _part_homes[head].basis.get_euler().x + sin(_time * 1.3) * 0.04 - _nod
	head.position.y = _part_homes[head].origin.y + sin(_time * 1.4) * 0.05
	# Desks rattle in their places (a slow wobble, plus shaking after a jolt).
	var i := 0
	for desk: Node3D in desks.get_children():
		var home: Transform3D = _desk_homes[desk]
		var wobble := sin(_time * 2.1 + i * 1.7) * 0.012
		var shake := Vector3(randf_range(-1, 1), randf_range(0, 1), randf_range(-1, 1)) * 0.09 * _rattle
		desk.position = home.origin + Vector3(wobble, absf(wobble), 0.0) + shake
		i += 1


## Tween one of the body-language values (_lean, _dip, _nod) out and back.
func _jolt(property: String, amount: float, out_seconds: float, back_seconds: float) -> void:
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, property, amount, maxf(out_seconds, 0.01))
	tween.tween_property(self, property, 0.0, maxf(back_seconds, 0.01))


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


## Where its face is when it stands (even while it is still a heap).
func get_standing_face_position() -> Vector3:
	return global_transform * _part_homes[head].origin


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
	# It rocks back from the blow, head snapping up, desks rattling.
	_jolt("_lean", -0.07, 0.08, 0.7)
	_jolt("_nod", -0.3, 0.08, 0.6)
	_rattle = 1.0


## Ren answered its question (YES or NO): it glows red and grows a little bigger.
func heal(seconds: float = 0.8) -> void:
	# It swells with the answer, arms lifting in triumph.
	spread_arms(true, seconds * 0.4)
	get_tree().create_timer(seconds).timeout.connect(func(): spread_arms(false, 0.6))
	_rattle = 0.6
	var tween := create_tween().set_parallel()
	tween.tween_property(_face_material, "albedo_color", HEAL_COLOR, seconds * 0.3)
	tween.tween_property(self, "scale", Vector3.ONE * minf(scale.x + 0.06, 1.45), seconds)
	tween.chain().tween_property(_face_material, "albedo_color", FACE_COLOR, seconds * 0.7)


## Phase 3: it TOWERS over Ren.
func tower(seconds: float) -> void:
	_rattle = 1.0
	if seconds > 0.0:
		_jolt("_lean", 0.08, seconds * 0.6, seconds * 0.6)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "scale", Vector3.ONE * 1.25, maxf(seconds, 0.001))
	await tween.finished


## Turn to face a point (smoothly).
func face_toward(point: Vector3, delta: float) -> void:
	var to_point := point - global_position
	var yaw := atan2(-to_point.x, -to_point.z)
	rotation.y = lerp_angle(rotation.y, yaw, 1.0 - exp(-3.0 * delta))


## Raise the right chalkboard arm (wind-up for a throw), then fling it forward,
## the whole tower leaning back for the wind-up and into the throw.
func throw_pose(seconds: float) -> void:
	_pose(arm_right, -150.0, seconds * 0.6)
	_jolt("_lean", -0.04, seconds * 0.6, 0.01)
	await get_tree().create_timer(seconds * 0.6).timeout
	_pose(arm_right, -60.0, seconds * 0.15)
	_jolt("_lean", 0.06, seconds * 0.15, 0.6)
	_rattle = 0.5
	await get_tree().create_timer(seconds * 0.4).timeout
	_pose(arm_right, 0.0, 0.4)


## Lift the left chalkboard arm high, then slam it down (red ink).
func slam_pose(seconds: float) -> void:
	_pose(arm_left, -170.0, seconds * 0.7)
	_jolt("_lean", -0.05, seconds * 0.7, 0.01)
	await get_tree().create_timer(seconds * 0.7).timeout
	_pose(arm_left, -20.0, seconds * 0.12)
	_jolt("_lean", 0.07, seconds * 0.12, 0.8)
	await get_tree().create_timer(seconds * 0.12).timeout
	# The stamp: the whole pile sinks and every desk jumps.
	_jolt("_dip", 0.25, 0.06, 0.5)
	_rattle = 1.0
	AudioManager.play_sound_at("thud", global_position + Vector3.UP, 4.0)
	await get_tree().create_timer(seconds * 0.38).timeout
	_pose(arm_left, 0.0, 0.5)


## Both arms out wide (summoning the Mara-Echo; asking its question).
func spread_arms(on: bool, seconds: float = 0.6) -> void:
	_pose(arm_left, -100.0 if on else 0.0, seconds, 30.0 if on else 0.0)
	_pose(arm_right, -100.0 if on else 0.0, seconds, -30.0 if on else 0.0)


func reset_pose() -> void:
	_pose(arm_left, 0.0, 0.3)
	_pose(arm_right, 0.0, 0.3)


## Phase 3: each repeat of ARE. YOU. GOOD. ENOUGH? is four heavy nods of its
## face, one per word, louder each time.
func boom() -> void:
	for word in 4:
		_jolt("_nod", 0.22, 0.07, 0.18)
		_rattle = 0.5
		await get_tree().create_timer(0.3).timeout


func _pose(arm: Node3D, pitch_degrees: float, seconds: float, roll_degrees: float = 0.0) -> void:
	var tween := arm.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(arm, "rotation_degrees:x", pitch_degrees, maxf(seconds, 0.001))
	tween.tween_property(arm, "rotation_degrees:z", roll_degrees, maxf(seconds, 0.001))


# --- Defeat -----------------------------------------------------------------------

## It collapses into a heap of desks and blank paper, and the red ink drains away.
## (Its collider switches off so Ren can walk into the heap.)
## First it shudders, its cracked face sagging; then it comes down from the top:
## the head drops, the upper desks topple first and the rest cave in after them,
## the chalkboard arms crash down and a burst of blank paper flies out.
## `with_paper` = false leaves out the paper (the heap the intro rises from).
func collapse(seconds: float, with_paper: bool = true) -> void:
	threatening = false
	body_shape.set_deferred("disabled", true)
	question.visible = false
	# No more swaying: from here on the collapse moves the pieces itself.
	collapsed = true
	if seconds > 0.0:
		var head_x: float = _part_homes[head].basis.get_euler().x
		var shudder := create_tween()
		shudder.tween_method(func(t: float):
			rotation.x = sin(t * 60.0) * 0.02 * (1.0 - t * 0.5)
			rotation.z = sin(t * 47.0) * 0.025
			head.rotation.x = head_x - 0.35 * t
			for desk: Node3D in desks.get_children():
				desk.position = _desk_homes[desk].origin + Vector3(randf_range(-1, 1), randf(), randf_range(-1, 1)) * 0.08,
			0.0, 1.0, seconds * 0.25)
		await shudder.finished
		seconds *= 0.75
	_lean = 0.0
	_dip = 0.0
	_nod = 0.0
	rotation.x = 0.0
	rotation.z = 0.0
	position.y = _home_y
	var duration := maxf(seconds, 0.001)
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var top := 0.1
	for desk: Node3D in desks.get_children():
		top = maxf(top, _desk_homes[desk].origin.y)
	var i := 0
	for desk: Node3D in desks.get_children():
		# Each desk tumbles down to a spot on the floor around the base, the
		# highest ones first.
		var angle := i * 2.4
		var radius := 0.6 + fmod(i * 0.37, 1.6)
		var height := 0.4 + (i % 3) * 0.35
		var landing := Vector3(sin(angle) * radius, height, cos(angle) * radius)
		var delay: float = (1.0 - _desk_homes[desk].origin.y / top) * duration * 0.35
		var fall := duration * randf_range(0.45, 0.65)
		tween.tween_property(desk, "position", landing, fall).set_delay(delay)
		tween.tween_property(desk, "rotation", Vector3(randf_range(-1.2, 1.2), randf() * TAU, randf_range(-1.2, 1.2)), fall).set_delay(delay)
		i += 1
	if seconds > 0.0 and with_paper:
		get_tree().create_timer(duration * 0.4).timeout.connect(func():
			CollapseDebris.burst(get_parent(), global_position + Vector3.UP * 3.0, 18, 3.0, Color(0.95, 0.95, 0.92), 12.0))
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
	$BlankPaper.visible = with_paper
	$BlankPaper.scale = Vector3.ONE * 0.01
	tween.tween_property($BlankPaper, "scale", Vector3.ONE, duration).set_delay(duration * 0.4)
	await tween.finished


## The debug menu's "Defeated" start: already a heap. (The intro starts from a
## heap without the paper and rises out of it.)
func set_collapsed(with_paper: bool = true) -> void:
	await collapse(0.0, with_paper)


## The intro: "In the center, the Examiner rises." The heap pulls itself
## together from the bottom up: desks fly back into the tower, the arms swing up
## into place, the ink spreads back and the face lights up last.
func rise(seconds: float) -> void:
	var duration := maxf(seconds, 0.001)
	$BlankPaper.visible = false
	ink.visible = true
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var top := 0.1
	for desk: Node3D in desks.get_children():
		top = maxf(top, _desk_homes[desk].origin.y)
	for desk: Node3D in desks.get_children():
		var home: Transform3D = _desk_homes[desk]
		var delay: float = home.origin.y / top * duration * 0.5
		tween.tween_property(desk, "position", home.origin, duration * 0.45).set_delay(delay)
		tween.tween_property(desk, "rotation", home.basis.get_euler(), duration * 0.45).set_delay(delay)
	for part: Node3D in [arm_left, arm_right, head]:
		var home: Transform3D = _part_homes[part]
		var delay := duration * (0.8 if part == head else 0.6)
		tween.tween_property(part, "position", home.origin, duration * 0.3).set_delay(delay * 0.85)
		tween.tween_property(part, "rotation", home.basis.get_euler(), duration * 0.3).set_delay(delay * 0.85)
	tween.tween_property(ink, "scale", _part_homes[ink].basis.get_scale(), duration * 0.5).set_delay(duration * 0.4)
	tween.tween_property(head_light, "light_energy", 1.5, duration * 0.2).set_delay(duration * 0.8)
	await tween.finished
	body_shape.set_deferred("disabled", false)
	collapsed = false
	_rattle = 1.0
