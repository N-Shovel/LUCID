extends CharacterBody3D
## Echo (Ch. 2 enemy): a faceless student. THE rule: it only moves while Ren
## ISN'T looking at it. Keep your eyes on them, walk backward, turn fast.
##
## "Looking at it" = SightCheck (scripts/systems/sight_check.gd): any part of it
## inside the camera's current view, not hidden behind a wall. The view uses the
## camera's real field of view, so raising the Dream Lens (narrower view, lens
## frame over the edges) lets Echoes at the edges of the screen creep closer.
##
## - Touching Ren (within `touch_range`) fills Drowsiness fast, even while you
##   stare at it, so don't let them get close.
## - Whisperers (`whisper_line` set) also fill Drowsiness from a few meters away
##   and whisper their line ("Why even try?").
## - Dawnbreak stuns every Echo in view (at any range) for a few seconds: they
##   glow gold and can't move even when you turn your back. Pulse shoves them.
## - They stay still (DORMANT) until the area switches them on (`active`), and
##   never move while a cutscene or blocking dialogue holds Ren still.
## - `direct_chase` Echoes glide through the air, ignoring walls: they rise to
##   Ren's height, then come straight at them (the Stairwell of Grades chase).
##   The others walk on the navigation mesh (the classroom).
## Every time one moves it strikes a new pose (arms, head tilt). It only moves
## unseen, so you never see it change: it's just different when you look back.
## The uniform, blank face and articulated limbs share one model in both areas.

## The first time this Echo moves (Mote's "It moved!" line).
signal started_moving

@export var active := false
## Sitting at a desk at the start (it stands up the first time it moves).
@export var seated := false
## Individual students hold their starting pose until Ren looks away.
@export_range(-90.0, 90.0) var resting_head_turn := 0.0
@export var move_speed := 3.6
## Glide straight at the player in 3D, ignoring walls and navigation.
@export var direct_chase := false
## Only comes after the player while they're this close.
@export var chase_range := 40.0
@export var touch_range := 1.3
## Drowsiness per second while it touches Ren.
@export var touch_drowsiness := 30.0
## A conversation id (data/dialogue/ch2.json). Empty = doesn't whisper.
@export var whisper_line := ""
@export var whisper_range := 4.0
@export var whisper_drowsiness := 6.0

enum State { DORMANT, STILL, MOVING, STUNNED }

const STUN_SECONDS := 5.0
const FULL_POWER_STUN_SECONDS := 9.0
## Seconds between whispered lines, shared by every Echo (so they take turns).
const WHISPER_COOLDOWN := 7.0
## Seated Echoes sit this much lower than standing.
const SEAT_DROP := 0.45
const SKIN_COLOR := Color(0.86, 0.8, 0.76)
const STUN_COLOR := Color(1.0, 0.85, 0.45)

static var _last_whisper_ms := -100000

var state := State.DORMANT
## Seen by Ren this physics frame.
var seen := false

var _home: Transform3D
var _sitting := false
var _stun_left := 0.0
var _knockback := Vector3.ZERO
var _has_moved := false
var _pose_timer := 0.0
var _repath_timer := 0.0
var _skin := StandardMaterial3D.new()

@onready var agent: NavigationAgent3D = $NavigationAgent3D
@onready var body: Node3D = $Body
@onready var head: Node3D = $Body/BlankFace
@onready var arm_left: Node3D = $Body/SleeveL
@onready var arm_right: Node3D = $Body/SleeveR


func _ready() -> void:
	add_to_group("enemy")
	add_to_group("pulse_target")
	add_to_group("dawnbreak_target")
	_home = global_transform
	_skin.albedo_color = SKIN_COLOR
	_skin.roughness = 0.62
	for mesh in [$Body/BlankFace, $Body/SleeveL/FingersL, $Body/SleeveR/FingersR]:
		mesh.material_override = _skin
	if direct_chase:
		# It glides through the air and through the steps.
		collision_mask = 0
	_set_sitting(seated)
	state = State.STILL if active else State.DORMANT


## Switch it on (it starts following the Echo rule) or off (it freezes).
func set_active(on: bool) -> void:
	active = on
	if not on:
		state = State.DORMANT


## Back to where it started (after Ren falls asleep), still and unstunned.
func reset() -> void:
	global_transform = _home
	velocity = Vector3.ZERO
	_knockback = Vector3.ZERO
	_stun_left = 0.0
	_set_pose(0.0, 0.0, 0.0)
	_set_sitting(seated)
	state = State.STILL if active else State.DORMANT


# --- Called by the player's abilities -------------------------------------------

func apply_pulse(impulse: Vector3) -> void:
	_knockback = impulse if direct_chase else Vector3(impulse.x, 0.0, impulse.z)


func get_pulse_point() -> Vector3:
	return _points()[1]


## Dawnbreak asks: am I hit? Every Echo Ren can see is, however far away.
func is_hit_by_dawnbreak() -> bool:
	return active and _is_seen()


func on_dawnbreak(full_power: bool) -> void:
	_stun_left = FULL_POWER_STUN_SECONDS if full_power else STUN_SECONDS
	state = State.STUNNED


## Mote's enemy warnings (and the safe-ground check) count awake Echoes.
func is_threatening() -> bool:
	return active and state != State.STUNNED


func is_stunned() -> bool:
	return state == State.STUNNED


# --- Every frame --------------------------------------------------------------

func _physics_process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if not active or player == null:
		state = State.DORMANT
		_update_look()
		return
	seen = _is_seen()
	_update_state(player, delta)

	var move := Vector3.ZERO
	# Echoes never move while movement is locked, knockback included.
	if _knockback.length() > 0.2 and not player.is_movement_locked():
		move = _knockback
		_knockback = _knockback.move_toward(Vector3.ZERO, 25.0 * delta)
	elif state == State.MOVING:
		move = _steer(player, delta) * move_speed
	if not direct_chase:
		move.y = 0.0
	velocity = move
	move_and_slide()

	if state == State.MOVING:
		# Unseen, so it can snap to face Ren and change its pose.
		var to_player := player.global_position - global_position
		if Vector2(to_player.x, to_player.z).length() > 0.1:
			rotation.y = atan2(-to_player.x, -to_player.z)
		_pose_timer -= delta
		if _pose_timer <= 0.0:
			_pose_timer = randf_range(0.3, 0.7)
			_set_pose(randf_range(-80.0, 20.0), randf_range(-80.0, 20.0), randf_range(-25.0, 25.0))
	_update_harm(player, delta)
	_update_look()


func _update_state(player: Node3D, delta: float) -> void:
	if _stun_left > 0.0:
		_stun_left -= delta
		state = State.STUNNED
		return
	var too_far := global_position.distance_to(player.global_position) > chase_range
	# A player held still by a cutscene or dialogue is never chased.
	if seen or too_far or player.is_movement_locked() or not player.eyes_open():
		state = State.STILL
		return
	state = State.MOVING
	if not _has_moved:
		_has_moved = true
		started_moving.emit()
	if _sitting:
		_set_sitting(false)


## Which way to move this frame (length 0..1).
func _steer(player: Node3D, delta: float) -> Vector3:
	var goal := player.global_position
	var to_goal := goal - global_position
	var flat := Vector3(to_goal.x, 0.0, to_goal.z)
	if flat.length() < touch_range * 0.6:
		return Vector3.ZERO
	if direct_chase:
		var to_player := goal + Vector3.UP * 0.2 - global_position
		# Rise to Ren's height first, then come across. Coming up a stairwell in
		# a straight line would pass UNDER the steps, where Ren can't see (and
		# so can't freeze) it; up in the open air it's always in plain view.
		if to_player.y > 0.5 and flat.length() > 2.0:
			var drift := flat.normalized() * 0.35
			return Vector3(drift.x, 1.0, drift.z).normalized()
		return to_player.normalized()
	# Re-plan the path a few times a second rather than every frame.
	_repath_timer -= delta
	if _repath_timer <= 0.0:
		_repath_timer = 0.25
		agent.target_position = goal
	var next := goal
	if NavigationServer3D.map_get_iteration_id(agent.get_navigation_map()) > 0 and not agent.is_navigation_finished():
		next = agent.get_next_path_position()
	var direction := next - global_position
	direction.y = 0.0
	if direction.length() < 0.05:
		direction = flat
	return direction.normalized()


func _update_harm(player: Node3D, delta: float) -> void:
	if state == State.STUNNED or player.is_movement_locked():
		return
	var distance := global_position.distance_to(player.global_position)
	if distance < touch_range:
		player.drowsiness.add(touch_drowsiness * delta)
	if not whisper_line.is_empty() and distance < whisper_range:
		player.drowsiness.add(whisper_drowsiness * delta)
		var now := Time.get_ticks_msec()
		if now - _last_whisper_ms > WHISPER_COOLDOWN * 1000.0 and not DialogueManager.is_active():
			_last_whisper_ms = now
			AudioManager.play_sound_at("whisper", _points()[0])
			DialogueManager.start(whisper_line, false)


# --- Being seen ---------------------------------------------------------------

## Can Ren see any part of it (head, chest, hips, shoulders)?
func _is_seen() -> bool:
	return SightCheck.player_sees_any(self, _points())


## Points on the body to test, highest first: head, chest, hips, then the two
## shoulders (left/right as the camera sees them, so an Echo at the edge of the
## screen counts as seen as soon as a shoulder is on screen).
func _points() -> Array[Vector3]:
	var drop := SEAT_DROP if _sitting else 0.0
	var base := global_position + Vector3.UP * -drop
	var points: Array[Vector3] = [base + Vector3.UP * 1.6, base + Vector3.UP * 1.2, base + Vector3.UP * 0.8]
	var camera := get_viewport().get_camera_3d()
	if camera:
		var side: Vector3 = camera.global_basis.x * 0.3
		points.append(points[1] + side)
		points.append(points[1] - side)
	return points


# --- Looks ----------------------------------------------------------------------

func _set_sitting(on: bool) -> void:
	_sitting = on
	body.position.y = -SEAT_DROP if on else 0.0
	# Fold at the hips and knees so shoes stay below the desk when seated.
	for thigh: Node3D in [$Body/ThighL, $Body/ThighR]:
		thigh.rotation_degrees.x = 85.0 if on else 0.0
	for shin: Node3D in [$Body/ThighL/ShinL, $Body/ThighR/ShinR]:
		shin.rotation_degrees.x = -85.0 if on else 0.0
	head.rotation_degrees.y = resting_head_turn if on else 0.0
	if on:
		_set_pose(-73.0, -74.0, 4.0)


## Arm angles (degrees, forward is negative) and head tilt.
func _set_pose(left: float, right: float, tilt: float) -> void:
	arm_left.rotation_degrees.x = -left
	arm_right.rotation_degrees.x = -right
	head.rotation_degrees.z = tilt


## Gold while stunned by Dawnbreak.
func _update_look() -> void:
	_skin.albedo_color = STUN_COLOR if state == State.STUNNED else SKIN_COLOR
	_skin.emission_enabled = state == State.STUNNED
	_skin.emission = STUN_COLOR
