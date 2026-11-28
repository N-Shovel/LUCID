extends CharacterBody3D
## The Mara-Echo (Examiner Phase 2, "Comparison"): a tall figure without a face,
## shaped like Ren's sister. Story Bible: "whose attacks mirror Ren's own.
## Whatever Ren does, it does better and faster. Ren can't damage the Mara-Echo
## directly. Pulse passes right through it. Solution: Stop fighting it. If Ren
## stands still and lets it approach, the Mara-Echo stops and does nothing. It
## was never attacking; Ren was only seeing it as a threat. It fades away."
##
## How that plays here:
## - MIRROR (while Ren moves or attacks): it keeps a few meters away, matching
##   Ren's moves but faster (step forward and it steps back; circle and it
##   circles). Every Pulse Ren throws, it throws back BIGGER a moment later: the
##   push shoves Ren back, but it never adds Drowsiness. Dawnbreak: it flashes
##   brighter. Ren's Pulse passes right through it (a ripple, nothing else).
## - APPROACH (Ren stands still, no attacks): it walks slowly up to Ren.
## - CALM (it reached Ren and Ren is still still): it stops and does nothing.
##   After a few seconds it fades away (`faded`). Moving or attacking at any
##   point sends it back to MIRROR.
## Look: the Mara model (scenes/characters/mara.tscn), taller and tinted night-blue.

## Ren attacked it (Pulse passed through it). The fight counts these for Mote's hint.
signal attacked
signal faded

const MIRROR_DISTANCE := 5.5
const APPROACH_SPEED := 1.3
const CALM_DISTANCE := 1.7
## Ren has to stay still this long in front of it before it fades.
const CALM_SECONDS := 2.5
## Ren counts as still when slower than this (m/s) and this long after their
## last Pulse, Dawnbreak or jump.
const STILL_SPEED := 0.6
const STILL_GRACE := 0.8
const MIRROR_PULSE_DELAY := 0.3
const MIRROR_PULSE_RANGE := 9.0
const MIRROR_PULSE_FORCE := 9.0
const COLOR := Color(0.12, 0.15, 0.32)
const CALM_COLOR := Color(0.5, 0.58, 0.8)

enum State { HIDDEN, MIRROR, APPROACH, CALM, FADING }
var state := State.HIDDEN
## Seconds Ren has been standing still in front of it (CALM).
var calm_time := 0.0

var _player: CharacterBody3D
var _since_action := 99.0
var _skin := StandardMaterial3D.new()
var _alpha := 1.0

@onready var body: Node3D = $Body
## Pivots whose rotation.x the arm swing sets; _pose_arms() copies them onto the arm bones.
@onready var arm_left: Node3D = $ArmLeft
@onready var arm_right: Node3D = $ArmRight
@onready var skeleton: Skeleton3D = body.find_children("*", "Skeleton3D", true, false)[0]
@onready var light: OmniLight3D = $Light


func _ready() -> void:
	add_to_group("pulse_target")
	_skin.albedo_color = COLOR
	_skin.roughness = 0.5
	_skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_skin.emission_enabled = true
	_skin.emission = COLOR
	_skin.emission_energy_multiplier = 0.25
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _skin
	visible = false


## Appear at a spot, facing Ren, and start mirroring.
func appear(at: Vector3, player: CharacterBody3D) -> void:
	_player = player
	if not player.pulse.pulsed.is_connected(_on_player_pulsed):
		player.pulse.pulsed.connect(_on_player_pulsed)
		player.dawnbreak.used.connect(_on_player_dawnbreak)
	global_position = at
	_face(player.global_position)
	calm_time = 0.0
	_since_action = 99.0
	_set_alpha(0.0)
	visible = true
	state = State.MIRROR
	var tween := create_tween()
	tween.tween_method(_set_alpha, 0.0, 1.0, 1.0)


## Gone at once (the fight stops, or Ren falls asleep).
func vanish() -> void:
	state = State.HIDDEN
	visible = false
	velocity = Vector3.ZERO


func is_threatening() -> bool:
	return state == State.MIRROR


## Ren's Pulse passes right through it.
func apply_pulse(_impulse: Vector3) -> void:
	if state == State.HIDDEN or state == State.FADING:
		return
	attacked.emit()
	var tween := create_tween()
	tween.tween_property(_skin, "emission_energy_multiplier", 2.0, 0.05)
	tween.tween_property(_skin, "emission_energy_multiplier", 0.25, 0.4)


func get_pulse_point() -> Vector3:
	return global_position + Vector3.UP * 1.4


# --- Every frame --------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if state == State.HIDDEN or state == State.FADING or _player == null:
		return
	if _player.is_movement_locked():
		velocity = Vector3.ZERO
		return
	_since_action += delta
	if Input.is_action_just_pressed("jump"):
		_since_action = 0.0
	var flat_velocity := Vector2(_player.velocity.x, _player.velocity.z).length()
	var ren_still := flat_velocity < STILL_SPEED and _since_action > STILL_GRACE and _player.is_on_floor()
	var to_ren := _player.global_position - global_position
	to_ren.y = 0.0
	var distance := to_ren.length()

	match state:
		State.MIRROR:
			if ren_still:
				state = State.APPROACH
		State.APPROACH, State.CALM:
			if not ren_still:
				state = State.MIRROR
				calm_time = 0.0

	var move := Vector3.ZERO
	match state:
		State.MIRROR:
			# Hold MIRROR_DISTANCE, on the line from Ren, faster than Ren.
			var away := -to_ren.normalized() if distance > 0.05 else Vector3.FORWARD
			var spot := _player.global_position + away * MIRROR_DISTANCE
			var to_spot := spot - global_position
			to_spot.y = 0.0
			var speed := maxf(flat_velocity * 1.4, 2.5)
			move = to_spot.limit_length(1.0) * speed if to_spot.length() > 0.2 else Vector3.ZERO
			_set_arms(-80.0)
		State.APPROACH:
			if distance > CALM_DISTANCE:
				move = to_ren.normalized() * APPROACH_SPEED
			else:
				state = State.CALM
			_set_arms(-30.0)
		State.CALM:
			# It stops, and does nothing.
			calm_time += delta
			_set_arms(0.0)
			if calm_time >= CALM_SECONDS:
				_fade_away()
	velocity = move
	move_and_slide()
	_face(_player.global_position)
	_skin.albedo_color = Color(COLOR.lerp(CALM_COLOR, 1.0 if state == State.CALM else 0.0), _alpha)


func _face(point: Vector3) -> void:
	var to_point := point - global_position
	if Vector2(to_point.x, to_point.z).length() > 0.1:
		rotation.y = atan2(-to_point.x, -to_point.z)


func _set_arms(pitch: float) -> void:
	arm_left.rotation_degrees.x = lerpf(arm_left.rotation_degrees.x, -pitch, 0.1)
	arm_right.rotation_degrees.x = lerpf(arm_right.rotation_degrees.x, -pitch, 0.1)
	_pose_arm("mixamorig_LeftArm", arm_left.rotation.x)
	_pose_arm("mixamorig_RightArm", arm_right.rotation.x)


# --- Mirroring Ren -------------------------------------------------------------

## Ren pulsed (at it or not): it pulses back, bigger. It shoves, nothing more.
func _on_player_pulsed() -> void:
	_since_action = 0.0
	if state == State.HIDDEN or state == State.FADING:
		return
	state = State.MIRROR
	calm_time = 0.0
	await get_tree().create_timer(MIRROR_PULSE_DELAY).timeout
	if state == State.HIDDEN or state == State.FADING or _player == null:
		return
	AudioManager.play_sound_at("pulse", global_position + Vector3.UP * 1.4, 6.0)
	EchoCall.spawn_ring(get_tree().current_scene, global_position, MIRROR_PULSE_RANGE, 0.5, CALM_COLOR)
	var away := _player.global_position - global_position
	away.y = 0.0
	if away.length() < MIRROR_PULSE_RANGE:
		# Knocked back hard, but not hurt: it was never attacking.
		_player.apply_knockback(away.normalized() * MIRROR_PULSE_FORCE + Vector3.UP * 3.0)


## Ren's Dawnbreak: it shines brighter (and isn't stunned).
func _on_player_dawnbreak(_full_power: bool) -> void:
	_since_action = 0.0
	if state == State.HIDDEN or state == State.FADING:
		return
	state = State.MIRROR
	calm_time = 0.0
	var tween := create_tween()
	tween.tween_property(light, "light_energy", 14.0, 0.1)
	tween.tween_property(light, "light_energy", 0.6, 0.9)


func _fade_away() -> void:
	state = State.FADING
	velocity = Vector3.ZERO
	var tween := create_tween()
	tween.tween_method(_set_alpha, 1.0, 0.0, 2.0)
	tween.tween_callback(func():
		# vanish() or a new appear() cut the fade short: no free win.
		if state != State.FADING:
			return
		visible = false
		state = State.HIDDEN
		faded.emit())


func _set_alpha(alpha: float) -> void:
	_alpha = alpha
	_skin.albedo_color.a = alpha
	light.light_energy = 0.6 * alpha


## Turn an arm bone around the body's sideways (X) axis by `angle`, from its rest pose.
func _pose_arm(bone_name: String, angle: float) -> void:
	var bone := skeleton.find_bone(bone_name)
	if bone < 0:
		return
	var axis := ((skeleton.global_transform.affine_inverse() * global_transform).basis.orthonormalized() * Vector3.RIGHT).normalized()
	var parent := skeleton.get_bone_parent(bone)
	var parent_rest := skeleton.get_bone_global_rest(parent).basis if parent >= 0 else Basis()
	var raised := Basis(axis, angle) * skeleton.get_bone_global_rest(bone).basis
	skeleton.set_bone_pose_rotation(bone, (parent_rest.inverse() * raised).get_rotation_quaternion())
