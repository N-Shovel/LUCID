class_name Somnarch
extends Node3D
## The Somnarch (Ch. 4 final boss): a tall figure robed in blankets, wearing a
## smooth white porcelain mask. Under the mask is Ren's own face, exhausted.
## This node is only the LOOK and the hit-reactions; somnarch_fight.gd decides
## what a hit means (same split as the other bosses).
##
## The same scene is used for the three copies of Phase 2 (`is_copy`): only one
## is `is_real`, and only Echo Call can tell (its voice echoes back, with a gold
## ripple; a fake answers flat and grey). The Dream Lens can't tell them apart.
##
## PLACEHOLDER look: the cloaked figure model with a porcelain mask (masked), or
## the Ren model scaled up inside a blanket robe (unmasked). See assets/NEEDED.md.
## Faces -Z. 2.4 m tall.
##
## Body language (masked in Phase 1, unmasked from Phase 2 on): the Ren model's bones are
## posed in code by a BonePoser. It stands slumped and breathing, walks after Ren
## in the dark, winds up and throws its dusk orbs, flinches from dawn light,
## holds the dark up while the moon lanterns burn, reaches out when it asks or
## pleads, floats curled up in the flood and hides its face when it cries.
## Every gesture returns to the current resting pose (`_base`).

## Pulse hit it (the fight decides if that counts: only while stunned, or the real copy).
signal pulsed(impulse: Vector3)
## A Dawnbreak reached it.
signal dawnbroken(full_power: bool)
## An Echo Call ring reached it.
signal echo_called

## A Phase 2 copy (the real one or a fake).
@export var is_copy := false
@export var is_real := true

const EYE_HEIGHT := 2.18
const STUN_COLOR := Color(1.0, 0.85, 0.5)
const EYE_COLOR := Color(0.75, 0.8, 1.0)

var stunned := false
var masked := true
## Phase 1: the arena is dark and only its eyes glow (its body shows while stunned).
var dark := false

var _stun_left := 0.0

## Resting poses (degrees; see BonePoser: + pitch swings a limb forward and
## leans the spine/neck/head BACK, + roll lifts the right arm out; for an arm
## already raised forward, yaw swings it across the body: - for the left arm).
const SLUMP := {"Spine": Vector2(-14, 0), "Neck": Vector2(-8, 0), "Head": Vector2(-16, 0),
		"LeftArm": Vector2(12, -4), "RightArm": Vector2(12, 4),
		"LeftForeArm": Vector2(15, 0), "RightForeArm": Vector2(15, 0),
		"LeftUpLeg": Vector2.ZERO, "RightUpLeg": Vector2.ZERO, "LeftLeg": Vector2.ZERO, "RightLeg": Vector2.ZERO}
## Standing tall ("standing slowly, voice cracking").
const UPRIGHT := {"Spine": Vector2(2, 0), "Neck": Vector2.ZERO, "Head": Vector2(-4, 0),
		"LeftArm": Vector2(6, -6), "RightArm": Vector2(6, 6),
		"LeftForeArm": Vector2(10, 0), "RightForeArm": Vector2(10, 0),
		"LeftUpLeg": Vector2.ZERO, "RightUpLeg": Vector2.ZERO, "LeftLeg": Vector2.ZERO, "RightLeg": Vector2.ZERO}
## Phase 3: curled up in the water, knees drawn in, arms around them.
const CURLED := {"Spine": Vector2(-28, 0), "Neck": Vector2(-10, 0), "Head": Vector2(-22, 0),
		"LeftArm": Vector3(62, 0, -22), "RightArm": Vector3(62, 0, 22),
		"LeftForeArm": Vector2(75, 0), "RightForeArm": Vector2(75, 0),
		"LeftUpLeg": Vector2(75, -4), "RightUpLeg": Vector2(70, 4), "LeftLeg": Vector2(-105, 0), "RightLeg": Vector2(-100, 0)}
## The final choice: crying, hands over its face.
const CRYING := {"Spine": Vector2(-18, 0), "Neck": Vector2(-10, 0), "Head": Vector2(-24, 0),
		"LeftArm": Vector3(62, 0, -34), "RightArm": Vector3(62, 0, 34),
		"LeftForeArm": Vector2(125, 0), "RightForeArm": Vector2(125, 0),
		"LeftUpLeg": Vector2(30, 0), "RightUpLeg": Vector2(25, 0), "LeftLeg": Vector2(-45, 0), "RightLeg": Vector2(-40, 0)}
## Phase 1 mid-phase: both arms up, holding the dark over the arena.
const HOLDING_DARK := {"Spine": Vector2(10, 0), "Neck": Vector2(6, 0), "Head": Vector2(18, 0),
		"LeftArm": Vector2(165, -18), "RightArm": Vector2(165, 18),
		"LeftForeArm": Vector2(15, 0), "RightForeArm": Vector2(15, 0),
		"LeftUpLeg": Vector2.ZERO, "RightUpLeg": Vector2.ZERO, "LeftLeg": Vector2.ZERO, "RightLeg": Vector2.ZERO}
## Pinned by dawn light: arms up across its face, turning away, knees giving.
const FLINCH := {"Spine": Vector2(12, 0), "Neck": Vector2(4, 0), "Head": Vector3(-10, 0, 25),
		"LeftArm": Vector3(108, 0, -38), "RightArm": Vector3(108, 0, 38),
		"LeftForeArm": Vector2(95, 0), "RightForeArm": Vector2(95, 0),
		"LeftUpLeg": Vector2(18, 0), "RightUpLeg": Vector2(14, 0), "LeftLeg": Vector2(-30, 0), "RightLeg": Vector2(-26, 0)}
## The orb leaves its hand this long after throw_gesture() starts.
const WIND_UP := 0.35

var poser := BonePoser.new()
## The pose gestures come back to.
var _base: Dictionary = SLUMP
var floating := false
var crying := false
var _walk_amount := 0.0
var _walk_phase := 0.0
var _walk_tween: Tween
var _walking := false
var _skeleton: Skeleton3D
var _head_bone := -1
## The glowing eyes relative to the head bone (they follow its turns).
var _eye_offset := Transform3D.IDENTITY
## Counts gestures, so an old gesture doesn't return to rest over a newer one.
var _gesture_id := 0
## The masked look (the rigged cloak) mirrors the same poses with its own poser;
## its head carries the porcelain mask and the eyes until the mask comes off.
var _masked_poser := BonePoser.new()
var _masked_skeleton: Skeleton3D
var _masked_head := -1
var _masked_eye_offset := Transform3D.IDENTITY
var _mask_offset := Transform3D.IDENTITY
## The mask is in Ren's hand (unmask): it stops following the head.
var _unmasking := false
## The blankets over its shoulders, and where they sit relative to the upper spine.
var _cape: Node3D
var _spine_bone := -1
var _cape_offset := Transform3D.IDENTITY
var _eye_material := StandardMaterial3D.new()
var _mask_material := StandardMaterial3D.new()
var _robe_material := StandardMaterial3D.new()

@onready var masked_model: Node3D = $Masked
@onready var unmasked_model: Node3D = $Unmasked
@onready var mask: MeshInstance3D = $Mask
@onready var eyes: Node3D = $Eyes
@onready var eye_light: OmniLight3D = $Eyes/Light
@onready var glow: OmniLight3D = $Glow


func _ready() -> void:
	add_to_group("pulse_target")
	add_to_group("dawnbreak_target")
	if is_copy:
		add_to_group("echo_call_target")
	_build()
	_skeleton = unmasked_model.find_children("*", "Skeleton3D", true, false)[0]
	poser.name = "Poser"
	add_child(poser)
	poser.setup(_skeleton, self, BonePoser.mixamo_names(["Spine", "Neck", "Head",
			"LeftArm", "LeftForeArm", "RightArm", "RightForeArm",
			"LeftUpLeg", "LeftLeg", "RightUpLeg", "RightLeg"]))
	poser.pose_to(SLUMP, 0.0)
	_head_bone = _skeleton.find_bone("mixamorig_Head")
	_eye_offset = _head_transform().affine_inverse() * eyes.transform
	_spine_bone = _skeleton.find_bone("mixamorig_Spine2")
	_cape_offset = _bone_transform(_skeleton, _spine_bone).affine_inverse() * _cape.transform
	# The cloak shares the pose dictionary, so every pose_to moves both looks.
	_masked_skeleton = masked_model.find_children("*", "Skeleton3D", true, false)[0]
	_masked_poser.name = "MaskedPoser"
	add_child(_masked_poser)
	_masked_poser.setup(_masked_skeleton, self, BonePoser.mixamo_names(poser.bones.keys()))
	_masked_poser.pose = poser.pose
	_masked_head = _masked_skeleton.find_bone("mixamorig_Head")
	var masked_head := _bone_transform(_masked_skeleton, _masked_head)
	_masked_eye_offset = masked_head.affine_inverse() * eyes.transform
	_mask_offset = masked_head.affine_inverse() * mask.transform
	set_unmasked(false)


func _process(delta: float) -> void:
	if stunned:
		_stun_left -= delta
		if _stun_left <= 0.0:
			end_stun()
	var t := Time.get_ticks_msec() / 1000.0 + position.x
	# A slow breathing bob, like something half asleep (a slower roll while floating).
	var bob := sin(t * 1.1) * (0.12 if floating else 0.04)
	masked_model.position.y = bob
	unmasked_model.position.y = bob
	# Breathing: the chest rises and falls. Crying: the shoulders shake in sobs.
	var chest := deg_to_rad(2.5) * sin(t * 1.4)
	if crying:
		chest += deg_to_rad(4.0) * maxf(sin(t * 9.0), 0.0) * absf(sin(t * 1.3))
	poser.cycle["Spine"] = Vector3(chest, 0.0, 0.0)
	if floating:
		# Turning slowly in the current.
		unmasked_model.rotation = Vector3(0.0, sin(t * 0.35) * 0.35, sin(t * 0.5) * 0.08)
	if _walk_amount > 0.0:
		# The legs stride and the arms swing against them (degrees, scaled in).
		_walk_phase += delta * 1.8 * PI
		var swing := sin(_walk_phase)
		var stride := {"LeftUpLeg": 24.0 * swing, "RightUpLeg": -24.0 * swing,
				"LeftLeg": -35.0 * maxf(cos(_walk_phase), 0.0), "RightLeg": -35.0 * maxf(-cos(_walk_phase), 0.0),
				"LeftArm": -12.0 * swing, "RightArm": 12.0 * swing}
		for bone_name in stride:
			poser.cycle[bone_name] = Vector3(deg_to_rad(stride[bone_name]) * _walk_amount, 0.0, 0.0)
		unmasked_model.position.y -= absf(swing) * 0.06 * _walk_amount
		masked_model.position.y -= absf(swing) * 0.06 * _walk_amount
	_masked_poser.cycle = poser.cycle.duplicate()
	if _spine_bone >= 0:
		# _cape sits under unmasked_model, which bobs and turns: undo that.
		_cape.transform = unmasked_model.transform.affine_inverse() * _bone_transform(_skeleton, _spine_bone) * _cape_offset
	# The glowing eyes (and the mask, while it's on) stay on the face as the head turns.
	if not masked and _head_bone >= 0:
		eyes.transform = _head_transform() * _eye_offset
	elif masked and _masked_head >= 0 and not _unmasking:
		var head := _bone_transform(_masked_skeleton, _masked_head)
		eyes.transform = head * _masked_eye_offset
		mask.transform = head * _mask_offset


## The head bone, in the Somnarch's own space.
func _head_transform() -> Transform3D:
	return _bone_transform(_skeleton, _head_bone)


## A bone of either look, in the Somnarch's own space.
func _bone_transform(skeleton: Skeleton3D, bone: int) -> Transform3D:
	return global_transform.affine_inverse() * skeleton.global_transform * skeleton.get_bone_global_pose(bone)


# --- Look ---------------------------------------------------------------------

## The mask, the glowing eyes and the blanket robe (built here so the scene stays small).
func _build() -> void:
	_mask_material.albedo_color = Color(0.95, 0.94, 0.92)
	_mask_material.roughness = 0.15
	_mask_material.metallic_specular = 0.8
	_mask_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mask_mesh := SphereMesh.new()
	mask_mesh.radius = 0.16
	mask_mesh.height = 0.36
	mask_mesh.is_hemisphere = false
	mask.mesh = mask_mesh
	mask.material_override = _mask_material
	_eye_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_eye_material.albedo_color = EYE_COLOR
	for x in [-0.055, 0.055]:
		var eye := MeshInstance3D.new()
		var eye_mesh := SphereMesh.new()
		eye_mesh.radius = 0.025
		eye_mesh.height = 0.05
		eye.mesh = eye_mesh
		eye.material_override = _eye_material
		eye.position = Vector3(x, 0.0, 0.0)
		eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		eyes.add_child(eye)
	# Blankets around the unmasked Ren model: two quilts over the shoulders,
	# hanging down the back like a cape (not a robe: Ren's own legs show). They
	# follow the upper spine (see _process), so they lean and curl with the body.
	_robe_material.albedo_color = Color(0.32, 0.3, 0.46)
	_robe_material.roughness = 0.9
	_cape = Node3D.new()
	_cape.name = "Blankets"
	unmasked_model.add_child(_cape)
	var lighter := _robe_material.duplicate()
	lighter.albedo_color = Color(0.45, 0.4, 0.58)
	for piece in [[Vector3(0.6, 1.15, 0.06), Vector3(0, 1.4, 0.2), _robe_material],
			[Vector3(0.5, 0.85, 0.05), Vector3(0, 1.55, 0.25), lighter],
			[Vector3(0.62, 0.09, 0.4), Vector3(0, 1.98, 0.03), _robe_material]]:
		var quilt := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = piece[0]
		quilt.mesh = box
		quilt.position = piece[1]
		quilt.material_override = piece[2]
		_cape.add_child(quilt)


## Masked (the porcelain face) or unmasked (Ren's own tired face), instantly.
func set_unmasked(on: bool) -> void:
	masked = not on
	masked_model.visible = not on and _body_shown()
	unmasked_model.visible = on and _body_shown()
	mask.visible = not on and _body_shown()
	_mask_material.albedo_color.a = 1.0
	_unmasking = false
	mask.position = Vector3(0.0, EYE_HEIGHT, -0.2)


## The start of Phase 2: it lifts the mask away. Ren sees their own face.
func unmask(seconds: float = 2.0) -> void:
	AudioManager.play_sound_at("clink", global_position + Vector3.UP * EYE_HEIGHT, 0.0)
	# Its right hand comes up to the mask and draws it away and down.
	_unmasking = true
	_gesture_id += 1
	poser.pose_to({"RightArm": Vector3(120, 0, 30), "RightForeArm": Vector2(110, 0), "Head": Vector2(-6, 0)}, seconds * 0.3)
	get_tree().create_timer(seconds * 0.3).timeout.connect(func():
		poser.pose_to({"RightArm": Vector3(40, 30, 0), "RightForeArm": Vector2(30, 0)}, seconds * 0.5))
	get_tree().create_timer(seconds).timeout.connect(func(): poser.pose_to(_base, 0.6))
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_interval(seconds * 0.3)
	tween.tween_property(mask, "position", Vector3(0.45, EYE_HEIGHT - 0.4, -0.35), seconds * 0.2)
	tween.tween_callback(func():
		masked_model.visible = false
		unmasked_model.visible = _body_shown()
		masked = false)
	tween.tween_property(mask, "position", Vector3(0.55, 0.15, -0.3), seconds * 0.5).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(_mask_material, "albedo_color:a", 0.0, seconds * 0.5)
	await tween.finished
	mask.visible = false


## Phase 1: only its eyes glow in the dark (the body shows again while stunned).
func set_dark(on: bool) -> void:
	dark = on
	_refresh_body()
	eye_light.light_energy = 1.4 if on else 0.4


func _body_shown() -> bool:
	return not dark or stunned


func _refresh_body() -> void:
	masked_model.visible = masked and _body_shown()
	mask.visible = masked and _body_shown() and _mask_material.albedo_color.a > 0.0
	unmasked_model.visible = not masked and _body_shown()


func get_face_position() -> Vector3:
	return eyes.global_position


func face_toward(point: Vector3, delta: float) -> void:
	var to_point := point - global_position
	to_point.y = 0.0
	if to_point.length() < 0.1:
		return
	var target_yaw := atan2(-to_point.x, -to_point.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, clampf(delta * 3.0, 0.0, 1.0))


# --- Hit reactions ------------------------------------------------------------

## Pinned by dawn light: its body shows, gold, for `seconds`.
func stun(seconds: float) -> void:
	stunned = true
	_stun_left = seconds
	_refresh_body()
	glow.light_color = STUN_COLOR
	glow.light_energy = 3.0
	_eye_material.albedo_color = STUN_COLOR
	set_walking(false)
	_gesture_id += 1
	poser.pose_to(FLINCH, 0.25)


func end_stun() -> void:
	var was_stunned := stunned
	stunned = false
	_stun_left = 0.0
	_refresh_body()
	glow.light_energy = 0.0
	_eye_material.albedo_color = EYE_COLOR
	if was_stunned:
		poser.pose_to(_base, 0.5)


## A white flash and a stagger.
func flash_hit() -> void:
	var tween := create_tween()
	glow.light_color = Color(1, 1, 1)
	tween.tween_property(glow, "light_energy", 6.0, 0.05)
	tween.tween_property(glow, "light_energy", 3.0 if stunned else 0.0, 0.4)
	var lean := create_tween()
	lean.tween_property(self, "rotation:x", -0.2, 0.1)
	lean.tween_property(self, "rotation:x", 0.0, 0.5)
	# Thrown back by the blow: chest up, arms flung back, then it gathers itself.
	_gesture(0.5, {"Spine": Vector2(22, 0), "Head": Vector2(20, 0), "Neck": Vector2(8, 0),
			"LeftArm": Vector2(-25, -35), "RightArm": Vector2(-25, 35),
			"LeftForeArm": Vector2(10, 0), "RightForeArm": Vector2(10, 0)}, 0.08)


## Shrink away to nothing (between hits, or a fake copy shattering).
func vanish(seconds: float = 0.5) -> void:
	set_walking(false)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3.ONE * 0.02, maxf(seconds, 0.01))
	await tween.finished
	visible = false


## Appear somewhere new (grows in).
func appear_at(point: Vector3, seconds: float = 0.6) -> void:
	global_position = point
	visible = true
	scale = Vector3.ONE * 0.02
	var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector3.ONE, maxf(seconds, 0.01))
	await tween.finished


## A fake copy breaks apart like porcelain (and so does the Somnarch itself in
## the Normal Ending: it arches back, arms flung wide, and bursts).
func shatter(color: Color = Color(0.9, 0.9, 0.95)) -> void:
	set_walking(false)
	_gesture_id += 1
	crying = false
	await poser.pose_to({"Spine": Vector2(25, 0), "Head": Vector2(30, 0), "Neck": Vector2(10, 0),
			"LeftArm": Vector2(30, -70), "RightArm": Vector2(30, 70),
			"LeftForeArm": Vector2.ZERO, "RightForeArm": Vector2.ZERO}, 0.15)
	glow.light_color = Color(1, 1, 1)
	glow.light_energy = 6.0
	AudioManager.play_sound_at("shatter", global_position + Vector3.UP * 1.5, 4.0)
	CollapseDebris.burst(get_parent(), global_position + Vector3.UP * 1.2, 14, 1.0, color, 25.0)
	await vanish(0.15)


## The True Ending: it lets Ren hold it (its arms open, then fold around Ren),
## and its body softens into light that drifts into Ren's chest.
func soften_into_light(target: Vector3, seconds: float = 3.0) -> void:
	crying = false
	_gesture_id += 1
	open_arms(seconds * 0.4)
	glow.light_color = Color(1.0, 0.9, 0.7)
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(glow, "light_energy", 8.0, seconds * 0.4)
	tween.tween_property(self, "global_position", target, seconds).set_delay(seconds * 0.3)
	tween.tween_property(self, "scale", Vector3.ONE * 0.02, seconds).set_delay(seconds * 0.3)
	await tween.finished
	visible = false


# --- Body language ------------------------------------------------------------

## Blend into `pose` over `in_seconds`, hold it for `hold` seconds, then go back
## to the resting pose (unless a newer gesture started meanwhile).
func _gesture(hold: float, pose: Dictionary, in_seconds: float = 0.3) -> void:
	_gesture_id += 1
	var id := _gesture_id
	await poser.pose_to(pose, in_seconds)
	await get_tree().create_timer(hold).timeout
	if id == _gesture_id and not stunned:
		poser.pose_to(_base, 0.5)


func _set_base(pose: Dictionary, seconds: float) -> void:
	_base = pose
	_gesture_id += 1
	if not stunned:
		poser.pose_to(pose, seconds)


## Hunched and tired (its normal stance).
func slump(seconds: float = 0.6) -> void:
	floating = false
	crying = false
	unmasked_model.rotation = Vector3.ZERO
	_set_base(SLUMP, seconds)


## The intro: "standing slowly, voice cracking". It straightens up to full height.
func straighten(seconds: float = 1.6) -> void:
	_set_base(UPRIGHT, seconds)
	await get_tree().create_timer(maxf(seconds, 0.01)).timeout


## Phase 1: winds its right arm back over its shoulder and hurls a dusk orb.
## The orb should leave its hand WIND_UP seconds after this starts.
func throw_gesture() -> void:
	_gesture_id += 1
	var id := _gesture_id
	await poser.pose_to({"RightArm": Vector3(155, 25, 0), "RightForeArm": Vector2(70, 0),
			"Spine": Vector3(6, 0, -18), "LeftArm": Vector2(35, -20)}, WIND_UP)
	if id != _gesture_id:
		return
	await poser.pose_to({"RightArm": Vector3(75, 8, 0), "RightForeArm": Vector2(5, 0),
			"Spine": Vector3(-18, 0, 12), "LeftArm": Vector2(-15, -15)}, 0.12)
	if id != _gesture_id:
		return
	await get_tree().create_timer(0.25).timeout
	if id == _gesture_id and not stunned:
		poser.pose_to(_base, 0.5)


## Phase 1: a Drowser is called up: one hand raised, palm up.
func summon_gesture() -> void:
	_gesture(0.6, {"RightArm": Vector2(100, 30), "RightForeArm": Vector2(35, 0), "Head": Vector2(6, 0)}, 0.35)


## Phase 1 mid-phase: holding the dark up while the moon lanterns burn.
func hold_up_the_dark(on: bool, seconds: float = 0.8) -> void:
	_set_base(HOLDING_DARK if on else SLUMP, seconds)


## Phase 2: a copy asks its question, one hand held out, head tilted.
func ask_gesture() -> void:
	_gesture(1.2, {"LeftArm": Vector2(58, -14), "LeftForeArm": Vector2(35, 0),
			"Head": Vector3(-4, 14, 0), "Spine": Vector2(-6, 0)}, 0.4)


## Phase 3 (and the final choice): curled up, floating in the flood.
func set_floating(on: bool, seconds: float = 1.2) -> void:
	floating = on
	crying = false
	if not on:
		unmasked_model.rotation = Vector3.ZERO
	_set_base(CURLED if on else SLUMP, seconds)


## Phase 3: "Please. I'm so tired." Both arms reach toward Ren, then fold back.
func plead_gesture() -> void:
	_gesture(1.6, {"LeftArm": Vector2(80, -10), "RightArm": Vector2(80, 10),
			"LeftForeArm": Vector2(12, 0), "RightForeArm": Vector2(12, 0),
			"Spine": Vector2(-4, 0), "Head": Vector2(4, 0)}, 0.7)


## The final choice: the water freezes and it cries into its hands.
func cry(seconds: float = 1.0) -> void:
	# The water froze: it stops turning in the current.
	floating = false
	create_tween().tween_property(unmasked_model, "rotation", Vector3.ZERO, maxf(seconds, 0.01))
	_set_base(CRYING, seconds)
	crying = true


## The hug: arms open wide, then fold in around Ren.
func open_arms(seconds: float = 1.2) -> void:
	await poser.pose_to({"LeftArm": Vector2(70, -60), "RightArm": Vector2(70, 60),
			"LeftForeArm": Vector2(20, 0), "RightForeArm": Vector2(20, 0),
			"Spine": Vector2.ZERO, "Head": Vector2.ZERO}, seconds * 0.5)
	await poser.pose_to({"LeftArm": Vector3(85, 0, -38), "RightArm": Vector3(85, 0, 38),
			"LeftForeArm": Vector2(70, 0), "RightForeArm": Vector2(70, 0)}, seconds * 0.5)


## Fade the walking legs in or out.
func set_walking(on: bool) -> void:
	if on == _walking:
		return
	_walking = on
	if _walk_tween:
		_walk_tween.kill()
	_walk_tween = create_tween()
	_walk_tween.tween_property(self, "_walk_amount", 1.0 if on else 0.0, 0.25)


## Phase 1: stalk toward `point` (flat) at `speed` m/s, for this frame.
func step_toward(point: Vector3, speed: float, delta: float) -> void:
	var flat := Vector3(point.x, global_position.y, point.z)
	global_position = global_position.move_toward(flat, speed * delta)
	set_walking(true)


# --- Group callbacks ----------------------------------------------------------

func apply_pulse(impulse: Vector3) -> void:
	if visible:
		pulsed.emit(impulse)


func get_pulse_point() -> Vector3:
	return global_position + Vector3.UP * 1.4


func on_dawnbreak(full_power: bool) -> void:
	if visible:
		dawnbroken.emit(full_power)


## Echo Call: the real copy's voice comes back from where it stands (3D sound and
## a gold ripple); a fake answers flat (a small grey shimmer).
func on_echo_call(_origin: Vector3) -> void:
	if not visible or not is_copy:
		return
	echo_called.emit()
	var feet := global_position
	if is_real:
		AudioManager.play_sound_at("real_voice", get_face_position(), 4.0)
		EchoCall.spawn_ring(get_parent(), feet, 5.0, 1.4, Color(1.0, 0.82, 0.4))
		var tween := create_tween()
		glow.light_color = Color(1.0, 0.82, 0.4)
		tween.tween_property(glow, "light_energy", 4.0, 0.1)
		tween.tween_property(glow, "light_energy", 0.0, 1.6)
	else:
		AudioManager.play_sound_at("fake_voice", get_face_position(), -6.0)
		EchoCall.spawn_ring(get_parent(), feet, 1.4, 0.6, Color(0.55, 0.55, 0.6))
