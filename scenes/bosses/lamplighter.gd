extends Node3D
## The Lamplighter: a lanky old man with a lantern for a head.
## Area 1-2 uses him for the rooftop sighting; the boss fight (area 1-boss) drives
## him through scenes/bosses/lamplighter_fight.gd. This script only knows how to
## MOVE and LOOK (glide, reach, swing, pant, kneel...). The fight decides when.
##
## Being hit: Pulse calls apply_pulse() and Bend-freeze calls freeze(); both just
## pass the news on through the `pulsed` / `frozen` signals, so the fight script
## decides whether the hit counts (shielded, out of breath...).
## The body is a rigged model (Body); his right arm bone follows the ArmRight pivot.

signal pulsed(impulse: Vector3)
signal frozen(seconds: float)

const HEAD_COLOR := Color(1, 0.6, 0.2)
const CRACKED_HEAD_COLOR := Color(1, 0.3, 0.1)
## Multiplies the body texture (white = its own colors).
const COAT_COLOR := Color.WHITE
const FROZEN_COAT_COLOR := Color(0.45, 0.65, 0.95)

## Mote's enemy warnings show a chevron while this is true (the fight sets it).
var threatening := false

@onready var head: Node3D = $Head
@onready var head_light: OmniLight3D = $Head/Light
@onready var head_glow: MeshInstance3D = $Head/Glow
@onready var head_panes: MeshInstance3D = $Head/Cage/Panes
@onready var arm: Node3D = $ArmRight
@onready var shield: MeshInstance3D = $Shield
@onready var swing_arc: MeshInstance3D = $SwingArc
@onready var freeze_bend: BendFreeze = $Freeze
@onready var skeleton: Skeleton3D = $Body.find_children("*", "Skeleton3D", true, false)[0]

var _head_material: StandardMaterial3D
var _coat_material: StandardMaterial3D
var _arc_material: StandardMaterial3D
## Head brightness set by set_head_brightness (flicker and pant wobble around it).
var _brightness := 1.0
var _flicker := false
var _panting := false
## The current glide or stagger. A new move cancels the old one, so a knockback
## can interrupt a glide cleanly.
var _move_tween: Tween
## Bone posing (the model has no animations: his limbs are turned in code).
## _pose holds each bone's extra turn as Vector2(pitch, roll) in radians:
## pitch = forward around his sideways axis (arms and thighs swing forward,
## knees and elbows bend), roll = outward around his forward axis (positive
## lifts the RIGHT arm out to the side, negative the left). A child bone's turn
## adds to its parent's (an elbow bends relative to the upper arm).
const POSED_BONES := ["Spine", "LeftUpLeg", "LeftLeg", "RightUpLeg", "RightLeg",
		"LeftArm", "LeftForeArm", "RightArm", "RightForeArm"]
var _pose := {}
var _bones := {}
var _pitch_axis := Vector3.RIGHT
var _roll_axis := Vector3.BACK
## Walking: how much of the walk cycle shows (0..1) and where in the stride he is.
var _walk_amount := 0.0
var _walk_phase := 0.0
var _walk_speed := 0.0
var _walk_tween: Tween
## How far the whole body is lowered (crouching before and after a leap), meters.
var _crouch := 0.0
## The head-lantern light follows the model's head bone (crouching, leaning).
var _head_bone := -1
## The Head node (light, glow, glass cracks) relative to the head bone: it
## follows the bone's turns too, so the cracks stay on the glass when he leans.
var _head_offset := Transform3D.IDENTITY
## How cracked the glass is: 0 = whole .. 4 = every pane cracked (see set_crack_level).
var _crack_level := 0
var _crack_panes: Array[MeshInstance3D] = []
## The lantern head is a hexagon of glass; its panes sit this far from the middle.
const GLASS_APOTHEM := 0.142
## How many panes show cracks at each level (front pane first, then around).
const PANES_PER_LEVEL := [0, 1, 3, 5, 6]


func _ready() -> void:
	add_to_group("enemy")
	add_to_group("pulse_target")
	_head_material = head_glow.get_active_material(0).duplicate()
	head_glow.material_override = _head_material
	# His own copy of the body material, tinted for Freeze and flashed by hits.
	for piece: MeshInstance3D in $Body.find_children("*", "MeshInstance3D", true, false):
		_coat_material = piece.get_active_material(0).duplicate()
		_coat_material.albedo_color = COAT_COLOR
		piece.material_override = _coat_material
	for bone_name in POSED_BONES:
		var index := skeleton.find_bone("mixamorig_" + bone_name)
		if index >= 0:
			_bones[bone_name] = index
	# His sideways (X) and forward (Z) axes, seen from the skeleton.
	var to_skeleton := (skeleton.global_transform.affine_inverse() * global_transform).basis.orthonormalized()
	_pitch_axis = (to_skeleton * Vector3.RIGHT).normalized()
	_roll_axis = (to_skeleton * Vector3.BACK).normalized()
	_head_bone = skeleton.find_bone("mixamorig_Head")
	if _head_bone >= 0:
		_head_offset = _head_bone_transform().affine_inverse() * head.transform
	_build_crack_panes()
	_arc_material = swing_arc.get_active_material(0).duplicate()
	swing_arc.material_override = _arc_material
	shield.visible = false
	swing_arc.visible = false


func _process(delta: float) -> void:
	_apply_pose(delta)
	# Flickering (head-lantern failing) and panting (out of breath) both wobble
	# the head light around its set brightness.
	var t := Time.get_ticks_msec() / 1000.0
	var amount := _brightness
	if _flicker:
		amount *= 0.55 + 0.45 * absf(sin(t * 23.0) * sin(t * 7.0))
	if _panting:
		amount *= 0.45 + 0.25 * sin(t * 6.0)
	head_light.light_energy = 3.0 * amount
	_head_material.emission_energy_multiplier = 3.0 * amount


## Turn every posed bone: its gesture pose (_pose), plus the walk cycle, plus
## ArmRight's raise (rotation.x, which reach/raise_arm/kneel animate).
func _apply_pose(delta: float) -> void:
	var walk := {}
	if _walk_amount > 0.0:
		_walk_phase += delta * _walk_speed
		var swing := sin(_walk_phase)
		# Thighs swing opposite each other; a knee bends while its leg swings
		# forward (lifting the foot); arms swing opposite the legs.
		walk["LeftUpLeg"] = Vector2(deg_to_rad(28.0) * swing, 0.0)
		walk["RightUpLeg"] = Vector2(deg_to_rad(-28.0) * swing, 0.0)
		walk["LeftLeg"] = Vector2(deg_to_rad(-40.0) * maxf(cos(_walk_phase), 0.0), 0.0)
		walk["RightLeg"] = Vector2(deg_to_rad(-40.0) * maxf(-cos(_walk_phase), 0.0), 0.0)
		walk["LeftArm"] = Vector2(deg_to_rad(-18.0) * swing, 0.0)
		walk["RightArm"] = Vector2(deg_to_rad(18.0) * swing, 0.0)
		walk["Spine"] = Vector2(deg_to_rad(6.0), 0.0)
	for bone_name in _bones:
		var turn: Vector2 = _pose.get(bone_name, Vector2.ZERO) + walk.get(bone_name, Vector2.ZERO) * _walk_amount
		if bone_name == "RightArm":
			turn.x += arm.rotation.x
		elif bone_name == "Spine":
			# The spine points UP, so turning it the same way as a hanging limb
			# would lean him back: flip it, so a positive pitch leans him forward.
			turn.x = -turn.x
		_turn_bone(_bones[bone_name], turn)
	# A small bob with each step, and the crouch; the head light follows the head.
	var bob := absf(sin(_walk_phase)) * 0.08 * _walk_amount
	$Body.position.y = -_crouch - bob
	if _head_bone >= 0:
		head.transform = _head_bone_transform() * _head_offset


## Set one bone to its rest pose turned by `turn` (pitch, roll).
func _turn_bone(bone: int, turn: Vector2) -> void:
	var parent := skeleton.get_bone_parent(bone)
	var parent_rest := skeleton.get_bone_global_rest(parent).basis if parent >= 0 else Basis()
	var turned := Basis(_roll_axis, turn.y) * Basis(_pitch_axis, turn.x) * skeleton.get_bone_global_rest(bone).basis
	skeleton.set_bone_pose_rotation(bone, (parent_rest.inverse() * turned).get_rotation_quaternion())


## The model's head bone right now, in his own space.
func _head_bone_transform() -> Transform3D:
	return global_transform.affine_inverse() * skeleton.global_transform * skeleton.get_bone_global_pose(_head_bone)


## One crack picture on each of the six glass panes, just outside the glass,
## facing out. Front pane first (he faces -Z), then alternating around to the back.
func _build_crack_panes() -> void:
	var crack_mesh: Mesh = $Head/Cracks/Front.mesh
	for old in $Head/Cracks.get_children():
		old.queue_free()
	for angle_degrees in [0.0, 60.0, -60.0, 120.0, -120.0, 180.0]:
		var a := deg_to_rad(angle_degrees)
		var pane := MeshInstance3D.new()
		pane.mesh = crack_mesh
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pane.position = Vector3(sin(a), 0.0, -cos(a)) * (GLASS_APOTHEM + 0.004)
		pane.rotation.y = PI - a
		pane.scale = Vector3(0.62, 0.92, 1.0)
		pane.visible = false
		$Head/Cracks.add_child(pane)
		_crack_panes.append(pane)


## Blend into a gesture pose over `seconds`: {"LeftArm": Vector2(pitch, roll), ...}
## in DEGREES. Bones not named keep their current pose. Awaitable.
func pose_to(target: Dictionary, seconds: float) -> void:
	var start := {}
	var goal := {}
	for bone_name in target:
		start[bone_name] = _pose.get(bone_name, Vector2.ZERO)
		var degrees: Vector2 = target[bone_name]
		goal[bone_name] = Vector2(deg_to_rad(degrees.x), deg_to_rad(degrees.y))
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(func(t: float):
		for bone_name in goal:
			_pose[bone_name] = start[bone_name].lerp(goal[bone_name], t), 0.0, 1.0, maxf(seconds, 0.01))
	await tween.finished


## Back to standing still, arms down (gesture pose cleared).
func rest_pose(seconds: float = 0.5) -> void:
	var target := {}
	for bone_name in POSED_BONES:
		target[bone_name] = Vector2.ZERO
	await pose_to(target, seconds)


# --- Being hit ------------------------------------------------------------------

## Called by Pulse.
func apply_pulse(impulse: Vector3) -> void:
	pulsed.emit(impulse)


## Aim Pulse at his chest.
func get_pulse_point() -> Vector3:
	return global_position + Vector3.UP * 1.8


## Called by his BendFreeze child (only enabled in the fight's last phase).
func freeze(seconds: float) -> void:
	frozen.emit(seconds)


func is_threatening() -> bool:
	return threatening


# --- Moving ---------------------------------------------------------------------

## Walk to a spot (legs striding), facing where he's going
## (unless `turn` is off: the fight keeps him facing the player instead).
## Returns true if he got there, false if another move interrupted him.
func glide_to(target: Vector3, seconds: float, turn: bool = true) -> bool:
	var flat := Vector3(target.x, global_position.y, target.z)
	if turn and flat.distance_to(global_position) > 0.01:
		look_at(flat, Vector3.UP)
	stop_moving()
	# He walks it: about one 1.8 m stride per half leg-cycle.
	var steps := maxf(global_position.distance_to(target) / 1.8, 1.0)
	_walk_speed = steps * PI / maxf(seconds, 0.01)
	set_walking(true)
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_move_tween = tween
	tween.tween_property(self, "global_position", target, seconds)
	await tween.finished
	if _move_tween != tween:
		return false
	set_walking(false)
	return true


## Cancel the current glide or stagger (he stops where he is).
func stop_moving() -> void:
	if _move_tween and _move_tween.is_valid():
		_move_tween.kill()
	_move_tween = null
	set_walking(false)


## Leap across a gap (the street between rooftops): crouch, spring up in an arc
## with knees tucked and arms flung up, land in a crouch and stand.
## Returns true if he got there, false if another move interrupted him.
func leap_to(target: Vector3, seconds: float) -> bool:
	var flat := Vector3(target.x, global_position.y, target.z)
	if flat.distance_to(global_position) > 0.01:
		look_at(flat, Vector3.UP)
	stop_moving()
	var crouch := {"LeftUpLeg": Vector2(45, 0), "RightUpLeg": Vector2(45, 0),
			"LeftLeg": Vector2(-80, 0), "RightLeg": Vector2(-80, 0), "Spine": Vector2(20, 0),
			"LeftArm": Vector2(-35, 0), "RightArm": Vector2(-35, 0)}
	pose_to(crouch, 0.3)
	await create_tween().tween_property(self, "_crouch", 0.5, 0.3).finished
	# In the air: knees tucked, arms up and out like a coat flapping.
	pose_to({"LeftUpLeg": Vector2(60, 0), "RightUpLeg": Vector2(30, 0),
			"LeftLeg": Vector2(-95, 0), "RightLeg": Vector2(-60, 0), "Spine": Vector2(5, 0),
			"LeftArm": Vector2(70, -40), "RightArm": Vector2(70, 40)}, 0.3)
	var start := global_position
	var height := 2.0 + start.distance_to(target) * 0.12
	var tween := create_tween()
	_move_tween = tween
	tween.tween_property(self, "_crouch", 0.0, 0.2)
	tween.parallel().tween_method(func(t: float):
		global_position = start.lerp(target, t) + Vector3.UP * height * 4.0 * t * (1.0 - t),
		0.0, 1.0, seconds)
	await tween.finished
	if _move_tween != tween:
		return false
	# Land: absorb it in a crouch, then straighten up.
	pose_to(crouch, 0.15)
	await create_tween().tween_property(self, "_crouch", 0.45, 0.15).finished
	pose_to({"LeftUpLeg": Vector2.ZERO, "RightUpLeg": Vector2.ZERO, "LeftLeg": Vector2.ZERO,
			"RightLeg": Vector2.ZERO, "Spine": Vector2.ZERO, "LeftArm": Vector2.ZERO,
			"RightArm": Vector2.ZERO}, 0.4)
	await create_tween().tween_property(self, "_crouch", 0.0, 0.4).finished
	return true


## Fade the walk cycle in or out (the boss fight walks him while he glides).
func set_walking(on: bool, steps_per_second: float = 1.6) -> void:
	if on and _walk_amount <= 0.0:
		_walk_phase = 0.0
	if on:
		_walk_speed = maxf(_walk_speed, steps_per_second * PI)
	if _walk_tween:
		_walk_tween.kill()
	_walk_tween = create_tween()
	_walk_tween.tween_property(self, "_walk_amount", 1.0 if on else 0.0, 0.25)


# --- Gestures (the 1-2 sighting, when he turns to Ren) --------------------------

## Point his long left arm straight at Ren and wag the forearm: "You."
func point_at_player() -> void:
	await pose_to({"LeftArm": Vector2(85, -10), "LeftForeArm": Vector2(5, 0), "Spine": Vector2(8, 0)}, 0.5)
	for i in 2:
		await pose_to({"LeftForeArm": Vector2(30, 0)}, 0.18)
		await pose_to({"LeftForeArm": Vector2(0, 0)}, 0.18)
	await get_tree().create_timer(0.3).timeout


## Spread both arms wide, as if showing off the whole lit town.
func spread_arms() -> void:
	await pose_to({"LeftArm": Vector2(25, -75), "RightArm": Vector2(25, 75),
			"LeftForeArm": Vector2(15, 0), "RightForeArm": Vector2(15, 0), "Spine": Vector2(-8, 0)}, 0.6)
	await get_tree().create_timer(0.4).timeout


## Cup the left hand beside his lantern head, ready to blow (the right arm is
## raised by reach() at the same time).
func cup_to_head() -> void:
	await pose_to({"LeftArm": Vector2(140, -25), "LeftForeArm": Vector2(80, 0), "Spine": Vector2(5, 0),
			"RightArm": Vector2.ZERO, "RightForeArm": Vector2.ZERO}, 0.5)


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


## Hold the arm up (tending the Dusk Lantern) or put it down.
func raise_arm(up: bool, seconds: float = 0.4) -> void:
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(arm, "rotation:x", deg_to_rad(150.0) if up else 0.0, seconds)
	await tween.finished


## Knocked back: slide `offset` meters over `seconds`, easing out.
func stagger(offset: Vector3, seconds: float = 0.6) -> void:
	stop_moving()
	var tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_move_tween = tween
	tween.tween_property(self, "global_position", global_position + offset, seconds)
	await tween.finished


# --- Looks ----------------------------------------------------------------------

## Brighten or dim his head-lantern (1 = normal, 0 = out).
func set_head_brightness(amount: float, seconds: float = 0.3) -> void:
	var tween := create_tween()
	tween.tween_property(self, "_brightness", amount, maxf(seconds, 0.001))


## The failing head-lantern flickers (vulnerable in phase 1, cracked in phase 3).
func set_flicker(on: bool) -> void:
	_flicker = on


## Out of breath after a swing (phase 2): the head dims and pulses slowly.
func set_panting(on: bool) -> void:
	_panting = on


## Phase 1: a glowing bubble around him while his four lanterns burn.
func set_shielded(on: bool) -> void:
	shield.visible = on


## Cracks spread over his lantern glass as he loses health: one level per 25%
## lost (level 1 = the front pane, 4 = every pane). Never un-cracks except at 0.
func set_crack_level(level: int) -> void:
	_crack_level = clampi(level, 0, 4)
	$Head/Cracks.visible = _crack_level > 0
	for i in _crack_panes.size():
		_crack_panes[i].visible = i < PANES_PER_LEVEL[_crack_level]


## Cracked glass on (at least level 1) or off.
func set_glass_cracked(on: bool) -> void:
	set_crack_level(maxi(_crack_level, 1) if on else 0)


## Phase 3: the head-lantern cracks further. Redder, dimmer glass that flickers.
func set_cracked(on: bool) -> void:
	if on:
		set_crack_level(4)
	_head_material.albedo_color = CRACKED_HEAD_COLOR if on else HEAD_COLOR
	_head_material.emission = CRACKED_HEAD_COLOR if on else HEAD_COLOR
	head_panes.set_instance_shader_parameter("fracture", 1.0 if on else 0.0)
	set_flicker(on)


func set_lens_raised(raised: bool) -> void:
	head_panes.set_instance_shader_parameter("lens_raised", raised)


## Frozen by a Bend: pale blue, and the arm stops where it is.
func set_frozen_look(on: bool) -> void:
	_coat_material.albedo_color = FROZEN_COAT_COLOR if on else COAT_COLOR


## A short bright flash when a hit lands.
func flash_hit() -> void:
	_coat_material.emission_enabled = true
	_coat_material.emission = Color(1, 0.8, 0.5)
	var tween := create_tween()
	tween.tween_property(_coat_material, "emission_energy_multiplier", 2.0, 0.05).from(0.0)
	tween.tween_property(_coat_material, "emission_energy_multiplier", 0.0, 0.3)


## Phase 2 swing warning: a glowing arc on the floor in front of him, `radius`
## meters long and `half_angle` degrees to either side. Shown for `seconds`,
## pulsing brighter, then hidden. Awaitable.
func show_swing_arc(radius: float, half_angle: float, seconds: float) -> void:
	swing_arc.mesh = _make_arc_mesh(radius, deg_to_rad(half_angle))
	swing_arc.visible = true
	var tween := create_tween()
	tween.tween_method(func(a: float): _arc_material.albedo_color.a = a, 0.15, 0.7, seconds)
	await tween.finished
	swing_arc.visible = false


## The swing itself: his whole body whips around through the arc.
func swing(half_angle: float, seconds: float) -> void:
	var start := rotation.y
	# Both arms fling out wide, so the swing reads as a sweep of his long arms.
	pose_to({"LeftArm": Vector2(20, -80), "RightArm": Vector2(20, 80), "Spine": Vector2(10, 0)}, seconds * 0.2)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "rotation:y", start + deg_to_rad(half_angle), seconds * 0.2)
	tween.tween_property(self, "rotation:y", start - deg_to_rad(half_angle), seconds * 0.6)
	tween.tween_property(self, "rotation:y", start, seconds * 0.2)
	await tween.finished
	pose_to({"LeftArm": Vector2.ZERO, "RightArm": Vector2.ZERO, "Spine": Vector2.ZERO}, 0.3)


## Fade away (squashes into a thin line and disappears).
func vanish(seconds: float = 0.8) -> void:
	set_head_brightness(0.0, seconds)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3(0.05, 1.3, 0.05), seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	await tween.finished
	visible = false


## The reverse of vanish (phase 2 teleports).
func appear(seconds: float = 0.4) -> void:
	visible = true
	scale = Vector3(0.05, 1.3, 0.05)
	set_head_brightness(1.0, seconds)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3.ONE, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tween.finished


## Defeat: the head-lantern bursts into sparks and goes dark.
func shatter_head() -> void:
	var sparks := CPUParticles3D.new()
	sparks.one_shot = true
	sparks.amount = 60
	sparks.lifetime = 1.2
	sparks.explosiveness = 1.0
	sparks.direction = Vector3.UP
	sparks.spread = 180.0
	sparks.initial_velocity_min = 2.0
	sparks.initial_velocity_max = 6.0
	var spark_mesh := SphereMesh.new()
	spark_mesh.radius = 0.04
	spark_mesh.height = 0.08
	var spark_material := StandardMaterial3D.new()
	spark_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_material.albedo_color = Color(1, 0.7, 0.3)
	spark_mesh.material = spark_material
	sparks.mesh = spark_mesh
	head.add_child(sparks)
	sparks.emitting = true
	head_glow.visible = false
	head_panes.hide()
	set_glass_cracked(false)
	set_flicker(false)
	_brightness = 0.0


## Defeat, the final blow: he reels back, both hands flying up to clutch his
## lantern head (the fight shatters it right after).
func reel_back(seconds: float = 0.8) -> void:
	stop_moving()
	var back := -global_transform.basis.z * -1.2
	stagger(Vector3(back.x, 0.0, back.z), seconds)
	pose_to({"Spine": Vector2(-20, 0), "LeftArm": Vector2(125, -25), "RightArm": Vector2(125, 25),
			"LeftForeArm": Vector2(70, 0), "RightForeArm": Vector2(70, 0),
			"LeftUpLeg": Vector2(-10, 0), "RightUpLeg": Vector2(20, 0), "RightLeg": Vector2(-25, 0)}, seconds * 0.5)
	await get_tree().create_timer(seconds).timeout


## Defeat: he sways, then sinks to his knees, shoulders slumped and hands
## hanging (Story Bible: "He kneels."). seconds = 0 puts him there at once.
func kneel(seconds: float = 1.2) -> void:
	stop_moving()
	var kneeling := {"LeftUpLeg": Vector2(10, 0), "RightUpLeg": Vector2(10, 0),
			"LeftLeg": Vector2(-105, 0), "RightLeg": Vector2(-105, 0), "Spine": Vector2(28, 0),
			"LeftArm": Vector2(20, -8), "RightArm": Vector2(20, 8),
			"LeftForeArm": Vector2(25, 0), "RightForeArm": Vector2(25, 0)}
	if seconds <= 0.0:
		pose_to(kneeling, 0.0)
		_crouch = 0.95
		return
	# A wobble on his feet first, arms dropping from his broken head.
	await pose_to({"Spine": Vector2(12, 0), "LeftArm": Vector2(35, -15), "RightArm": Vector2(35, 15),
			"LeftForeArm": Vector2(30, 0), "RightForeArm": Vector2(30, 0), "LeftUpLeg": Vector2.ZERO,
			"RightUpLeg": Vector2.ZERO, "RightLeg": Vector2.ZERO}, seconds * 0.3)
	# Then down onto both knees.
	pose_to(kneeling, seconds * 0.7)
	await create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN) 			.tween_property(self, "_crouch", 0.95, seconds * 0.7).finished
	AudioManager.play_sound_at("thud", global_position, 6.0)


## After his last words: he slumps forward onto his hands, and his body burns
## away into drifting embers (the night he kept is over). Hidden afterwards.
func die(seconds: float = 3.0) -> void:
	$Hitbox/CollisionShape3D.set_deferred("disabled", true)
	threatening = false
	pose_to({"Spine": Vector2(50, 0), "LeftArm": Vector2(10, -5), "RightArm": Vector2(10, 5),
			"LeftForeArm": Vector2(10, 0), "RightForeArm": Vector2(10, 0)}, seconds * 0.3)
	await create_tween().tween_property(self, "_crouch", 1.05, seconds * 0.3).finished
	var embers := CPUParticles3D.new()
	embers.amount = 90
	embers.lifetime = 2.0
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	embers.emission_box_extents = Vector3(0.5, 1.0, 0.5)
	embers.position = Vector3(0, 1.0, 0)
	embers.direction = Vector3.UP
	embers.spread = 25.0
	embers.gravity = Vector3(0, 0.6, 0)
	embers.initial_velocity_min = 0.3
	embers.initial_velocity_max = 1.2
	var ember_mesh := SphereMesh.new()
	ember_mesh.radius = 0.03
	ember_mesh.height = 0.06
	var ember_material := StandardMaterial3D.new()
	ember_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ember_material.albedo_color = Color(1, 0.55, 0.2)
	ember_mesh.material = ember_material
	embers.mesh = ember_mesh
	add_child(embers)
	embers.emitting = true
	AudioManager.play_sound_at("snuff", global_position + Vector3.UP, 6.0)
	# The coat darkens like burnt paper and fades out.
	_coat_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var tween := create_tween().set_parallel()
	tween.tween_property(_coat_material, "albedo_color", Color(0.15, 0.08, 0.05, 0.0), seconds * 0.7)
	tween.tween_property(head_light, "light_energy", 0.0, seconds * 0.3)
	await tween.finished
	$Body.hide()
	head.hide()
	embers.emitting = false
	await get_tree().create_timer(2.0).timeout
	visible = false


## A flat pie-slice mesh lying on the floor, pointing along -Z (his front).
func _make_arc_mesh(radius: float, half_angle: float) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var steps := 16
	for i in steps:
		var a0 := -half_angle + 2.0 * half_angle * i / steps
		var a1 := -half_angle + 2.0 * half_angle * (i + 1) / steps
		vertices.append(Vector3(0, 0.05, 0))
		vertices.append(Vector3(sin(a1), 0, -cos(a1)) * radius + Vector3(0, 0.05, 0))
		vertices.append(Vector3(sin(a0), 0, -cos(a0)) * radius + Vector3(0, 0.05, 0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
