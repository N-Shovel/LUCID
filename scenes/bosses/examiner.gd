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
## Each chalkboard arm ends in an elbow, a wooden-ruler forearm and a big chalk
## hand (built in code, _build_arm) whose fingers curl: it grabs desks and chairs
## off the floor, winds up and throws them from its hand (throw_object).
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

## Per arm: its elbow pivot, its wrist (where held things sit) and its fingers.
var _elbows := {}
var _wrists := {}
var _fingers := {}
## How closed each hand is (0 open .. 1 fist), tweened; _process curls the fingers.
var _grips := {}
## The right hand is holding a desk or chair (throw_object).
var _carrying := false
## The floating question's place: it stays steady while the tower sways, so
## noticing it through the lens isn't a moving target.
var _question_home := Transform3D.IDENTITY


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
	_question_home = question.transform
	_build_arm(arm_left, -1.0)
	_build_arm(arm_right, 1.0)
	set_sheet_damage(0.0)


## The forearm and hand under a chalkboard arm. `side` = -1 left, +1 right.
## Elbow rotation.x: negative bends the forearm forward (like the shoulder).
func _build_arm(arm: Node3D, side: float) -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.62, 0.45, 0.25)
	var chalk := StandardMaterial3D.new()
	chalk.albedo_color = Color(0.93, 0.92, 0.86)
	chalk.roughness = 1.0
	var elbow := Node3D.new()
	elbow.name = "Elbow"
	elbow.position = Vector3(0.15 * side, -3.25, 0.0)
	arm.add_child(elbow)
	# The forearm: a giant wooden ruler with inch marks in red ink.
	elbow.add_child(_box(Vector3(0.22, 1.5, 0.34), Vector3(0, -0.75, 0), wood))
	for i in 5:
		elbow.add_child(_box(Vector3(0.24, 0.03, 0.12), Vector3(0, -0.2 - i * 0.28, -0.11), _red()))
	var wrist := Node3D.new()
	wrist.name = "Wrist"
	wrist.position = Vector3(0, -1.5, 0)
	elbow.add_child(wrist)
	# The hand: a chalk-white palm (its flat face turned in, toward the body),
	# four fingers and a thumb on hinges at the palm's edge.
	wrist.add_child(_box(Vector3(0.22, 0.5, 0.62), Vector3(0, -0.25, 0), chalk))
	var fingers: Array[Node3D] = []
	for i in 4:
		var hinge := Node3D.new()
		hinge.position = Vector3(0, -0.5, -0.24 + i * 0.16)
		hinge.add_child(_box(Vector3(0.13, 0.42, 0.12), Vector3(0, -0.21, 0), chalk))
		wrist.add_child(hinge)
		fingers.append(hinge)
	var thumb := Node3D.new()
	thumb.position = Vector3(0, -0.15, -0.31)
	thumb.rotation_degrees.x = 50.0
	thumb.add_child(_box(Vector3(0.13, 0.36, 0.13), Vector3(0, -0.18, 0), chalk))
	wrist.add_child(thumb)
	fingers.append(thumb)
	_elbows[arm] = elbow
	_wrists[arm] = wrist
	_fingers[arm] = fingers
	_grips[arm] = 0.0
	arm.set_meta("side", side)


func _box(size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	return node


func _red() -> Material:
	return $ArmLeft/Drip.get_active_material(0)


## Bend an arm's elbow (degrees; negative = forearm forward).
func _bend(arm: Node3D, degrees: float, seconds: float) -> void:
	arm.create_tween().set_trans(Tween.TRANS_SINE).tween_property(
			_elbows[arm], "rotation_degrees:x", degrees, maxf(seconds, 0.001))


## Close (1) or open (0) a hand.
func _grip(arm: Node3D, amount: float, seconds: float) -> void:
	create_tween().set_trans(Tween.TRANS_SINE).tween_method(
			func(v: float): _grips[arm] = v, _grips[arm], amount, maxf(seconds, 0.001))


## The fingers curl inward (toward the body) by the hand's grip, with a slow,
## restless flexing on top, like fingers drumming.
func _curl_fingers() -> void:
	for arm in _fingers:
		var side: float = arm.get_meta("side")
		var i := 0
		for finger: Node3D in _fingers[arm]:
			var twitch := sin(_time * 2.3 + i * 0.9) * 0.08
			finger.rotation.z = -side * (_grips[arm] * 1.5 + 0.15 + twitch)
			i += 1


## Where a held thing sits (the inside of the palm).
func hand_position(arm: Node3D) -> Vector3:
	return _wrists[arm].global_position


func _process(delta: float) -> void:
	_curl_fingers()
	if collapsed:
		return
	_time += delta
	_rattle = move_toward(_rattle, 0.0, delta * 1.6)
	# The tower breathes and sways a little on its stack of desks (it faces Ren
	# with rotation.y; the sway and lean use the other two axes).
	rotation.x = sin(_time * 0.7) * 0.012 - _lean
	rotation.z = sin(_time * 0.5 + 1.0) * 0.018
	position.y = _home_y - _dip
	var steady := Transform3D(Basis(Vector3.UP, rotation.y).scaled(scale), Vector3(position.x, _home_y, position.z))
	question.transform = transform.affine_inverse() * steady * _question_home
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
## the whole tower leaning back for the wind-up and into the throw. The elbow
## cocks back with a loose fist and snaps straight as the hand flicks open.
func throw_pose(seconds: float) -> void:
	if _carrying:
		return  # the right hand is busy with a desk; the question marks still fly
	_pose(arm_right, -150.0, seconds * 0.6)
	_bend(arm_right, -100.0, seconds * 0.6)
	_grip(arm_right, 0.6, seconds * 0.4)
	_jolt("_lean", -0.04, seconds * 0.6, 0.01)
	await get_tree().create_timer(seconds * 0.6).timeout
	_pose(arm_right, -60.0, seconds * 0.15)
	_bend(arm_right, -5.0, seconds * 0.15)
	_grip(arm_right, 0.0, seconds * 0.1)
	_jolt("_lean", 0.06, seconds * 0.15, 0.6)
	_rattle = 0.5
	await get_tree().create_timer(seconds * 0.4).timeout
	_pose(arm_right, 0.0, 0.4)
	_bend(arm_right, 0.0, 0.4)


## Phase 3: it reaches down, grabs a desk or chair off the floor, swings it back
## over its shoulder and hurls it. `prop` has hold(node) (it follows the hand
## until thrown). Returns where the hand is when it lets go (the fight throws
## the prop from there). The tower leans with every step of it.
func throw_object(prop: Node3D) -> Vector3:
	var arm := arm_right
	_carrying = true
	# Reach: the shoulder swings down and out, elbow bent, hand open, leaning in.
	_pose(arm, -35.0, 0.45, 25.0)
	_bend(arm, -55.0, 0.45)
	_grip(arm, 0.0, 0.2)
	_jolt("_lean", 0.06, 0.45, 0.01)
	await get_tree().create_timer(0.45).timeout
	# Grab.
	if is_instance_valid(prop):
		prop.hold(_wrists[arm])
	_grip(arm, 1.0, 0.15)
	_rattle = 0.6
	AudioManager.play_sound_at("clink", hand_position(arm), 0.0)
	await get_tree().create_timer(0.15).timeout
	# Wind up: over the shoulder, elbow folded, leaning far back.
	_pose(arm, -175.0, 0.55, 5.0)
	_bend(arm, -115.0, 0.55)
	_jolt("_lean", -0.07, 0.55, 0.01)
	await get_tree().create_timer(0.55).timeout
	# Fling: the arm whips forward and straightens; the hand opens at the end.
	_pose(arm, -70.0, 0.16)
	_bend(arm, -10.0, 0.16)
	_jolt("_lean", 0.08, 0.16, 0.7)
	_rattle = 1.0
	await get_tree().create_timer(0.16).timeout
	var release := hand_position(arm)
	_carrying = false
	_grip(arm, 0.0, 0.1)
	_pose(arm, 0.0, 0.6)
	_bend(arm, 0.0, 0.6)
	return release


## Lift the left chalkboard arm high, then slam it down (red ink).
func slam_pose(seconds: float) -> void:
	# A fist, raised high with the elbow cocked, then driven straight down.
	_pose(arm_left, -170.0, seconds * 0.7)
	_bend(arm_left, -80.0, seconds * 0.7)
	_grip(arm_left, 1.0, seconds * 0.3)
	_jolt("_lean", -0.05, seconds * 0.7, 0.01)
	await get_tree().create_timer(seconds * 0.7).timeout
	_pose(arm_left, -20.0, seconds * 0.12)
	_bend(arm_left, 0.0, seconds * 0.12)
	_jolt("_lean", 0.07, seconds * 0.12, 0.8)
	await get_tree().create_timer(seconds * 0.12).timeout
	# The stamp: the whole pile sinks and every desk jumps.
	_jolt("_dip", 0.25, 0.06, 0.5)
	_rattle = 1.0
	AudioManager.play_sound_at("thud", global_position + Vector3.UP, 4.0)
	await get_tree().create_timer(seconds * 0.38).timeout
	_pose(arm_left, 0.0, 0.5)
	_grip(arm_left, 0.0, 0.5)


## Both arms out wide (summoning the Mara-Echo; asking its question).
func spread_arms(on: bool, seconds: float = 0.6) -> void:
	_pose(arm_left, -100.0 if on else 0.0, seconds, 30.0 if on else 0.0)
	_pose(arm_right, -100.0 if on else 0.0, seconds, -30.0 if on else 0.0)
	# Palms open wide, elbows a little bent, like presenting the question.
	for arm in [arm_left, arm_right]:
		_bend(arm, -25.0 if on else 0.0, seconds)
		_grip(arm, 0.0, seconds)


func reset_pose() -> void:
	_pose(arm_left, 0.0, 0.3)
	_pose(arm_right, 0.0, 0.3)
	for arm in [arm_left, arm_right]:
		_bend(arm, 0.0, 0.3)
		_grip(arm, 0.0, 0.3)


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
