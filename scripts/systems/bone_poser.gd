class_name BonePoser
extends Node
## Turns a rigged model's bones in code. The Tripo models have no animation
## clips, so the bosses build their poses and cycles out of bone turns instead
## (the Lamplighter does the same thing inline in lamplighter.gd).
##
## Every turn is measured in the FRAME node's own axes (usually the boss root,
## which faces -Z), so poses read the same however the model was imported:
##   x = pitch, around the frame's sideways axis (+ swings a hanging arm or leg
##       forward; a bone that points UP, like the spine or head, leans BACK),
##   y = roll, around the frame's forward axis (+ lifts the RIGHT arm out to the
##       side, - the left),
##   z = yaw, around the frame's up axis (+ turns toward the frame's left).
## A child bone's turn adds to its parent's (an elbow bends relative to the arm).
##
## Two layers are added together every frame:
##   pose   the held pose, blended with pose_to() (awaitable), in DEGREES,
##   cycle  set by the owner each frame for repeating motion (breathing, walking,
##          swimming), in RADIANS. Cleared after it is applied.
## The poser runs its _process after its parent's, so the owner can fill `cycle`
## in its own _process.

var skeleton: Skeleton3D
## Short name -> bone index (only the bones this poser moves).
var bones := {}
## Short name -> Vector3 (pitch, roll, yaw) in radians: the held pose.
var pose := {}
## Short name -> Vector3 in radians, added on top of `pose` for this frame only.
var cycle := {}

var _pitch_axis := Vector3.RIGHT
var _roll_axis := Vector3.BACK
var _yaw_axis := Vector3.UP
var _generation := 0
## Short name -> the generation of the blend allowed to write it.
var _owner := {}


## `names` maps the short names used in poses to the skeleton's bone names,
## e.g. {"LeftArm": "mixamorig_LeftArm"}. Bones the skeleton lacks are skipped.
func setup(skeleton_node: Skeleton3D, frame: Node3D, names: Dictionary) -> void:
	skeleton = skeleton_node
	for short_name in names:
		var index := skeleton.find_bone(names[short_name])
		if index >= 0:
			bones[short_name] = index
	# The frame's axes, seen from the skeleton.
	var to_skeleton := (skeleton.global_transform.affine_inverse() * frame.global_transform).basis.orthonormalized()
	_pitch_axis = (to_skeleton * Vector3.RIGHT).normalized()
	_roll_axis = (to_skeleton * Vector3.BACK).normalized()
	_yaw_axis = (to_skeleton * Vector3.UP).normalized()


## The usual Mixamo bones (Ren, Mara, the robot).
static func mixamo_names(short_names: Array) -> Dictionary:
	var names := {}
	for short_name in short_names:
		names[short_name] = "mixamorig_" + short_name
	return names


func _process(_delta: float) -> void:
	if skeleton == null:
		return
	for short_name in bones:
		var turn: Vector3 = pose.get(short_name, Vector3.ZERO) + cycle.get(short_name, Vector3.ZERO)
		_turn_bone(bones[short_name], turn)
	cycle.clear()


## Set one bone to its rest pose turned by `turn` (pitch, roll, yaw).
func _turn_bone(bone: int, turn: Vector3) -> void:
	var parent := skeleton.get_bone_parent(bone)
	var parent_rest := skeleton.get_bone_global_rest(parent).basis if parent >= 0 else Basis()
	var turned := Basis(_yaw_axis, turn.z) * Basis(_roll_axis, turn.y) * Basis(_pitch_axis, turn.x) \
			* skeleton.get_bone_global_rest(bone).basis
	skeleton.set_bone_pose_rotation(bone, (parent_rest.inverse() * turned).get_rotation_quaternion())


## Blend into a pose over `seconds`: {"LeftArm": Vector3(pitch, roll, yaw), ...}
## in DEGREES (a Vector2 is pitch and roll). Bones not named keep their pose.
## A new pose_to cancels one still blending. Awaitable.
func pose_to(target: Dictionary, seconds: float) -> void:
	var start := {}
	var goal := {}
	for short_name in target:
		start[short_name] = pose.get(short_name, Vector3.ZERO)
		var degrees: Vector3 = _as_vector3(target[short_name])
		goal[short_name] = Vector3(deg_to_rad(degrees.x), deg_to_rad(degrees.y), deg_to_rad(degrees.z))
	# A newer pose takes over the bones it names: an older blend keeps running
	# (so whoever awaits it still wakes up) but stops writing those bones. Never
	# kill it: a killed tween never emits `finished`.
	_generation += 1
	var generation := _generation
	for short_name in goal:
		_owner[short_name] = generation
	if seconds <= 0.0:
		for short_name in goal:
			pose[short_name] = goal[short_name]
		return
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(func(t: float):
		for short_name in goal:
			if _owner[short_name] == generation:
				pose[short_name] = start[short_name].lerp(goal[short_name], t), 0.0, 1.0, seconds)
	await tween.finished


## Every posed bone back to its rest pose.
func rest(seconds: float = 0.5) -> void:
	var target := {}
	for short_name in bones:
		target[short_name] = Vector3.ZERO
	await pose_to(target, seconds)


func _as_vector3(value) -> Vector3:
	if value is Vector2:
		return Vector3(value.x, value.y, 0.0)
	return value
