extends Node3D
## Area 2-1: The Loop. Whichever way Ren walks, they reach the same hallway
## again. Mote's rule: "Each time it repeats, something changes. Follow what's
## different."
##
## Story flow:
##   0. Opening cutscene: Ren lands on the checkered floor, the lights hum, a
##      bell rings and nobody comes. Mote climbs out of Ren's hood. The poster
##      says "YOU HAVE ONE CHANCE." ... look away ... "YOU ALREADY MISSED IT."
##   1. Walk off either end (or through any door) and you're back: Loop 1 begins.
##      Classroom 2-A's door is slightly open. Enter it.
##   2. Loop 2: a locker is humming. Open it: a hall pass for ROOM 2-F. Look
##      away and a door that wasn't there before, 2-F, has appeared. Enter it.
##   3. Loop 3: the clock on the wall runs backward. Walk BACKWARD (hold S, an
##      approved adaptation) off either end of the hallway to reach a new section.
##   4. The new section: Memory Fragment #3, and the door to the Silent Classroom.
## A WRONG TURN (another door, or walking off an end instead of following the
## change) doesn't lose progress: you're back in the same loop, but the hallway
## grows darker and more distorted each time. Mote hints when you're stuck.
##
## How the loop works: the hallway is 6 slices (48 m) long, with 3 extra slices
## past each end that look exactly like the slices at the OTHER end. Walking past
## an end moves Ren back by 48 m, which looks like nothing happened. Fog hides
## the far end, so the one-off things (the open door, the locker, the clock) are
## never in view at the moment of the jump (they're kept 16 m from both ends).
## Doors are different: entering one "blinks" (a quick fade) back to the start.

enum Stage { START, AJAR_DOOR, HUMMING_LOCKER, BACKWARD_CLOCK, OUT }

## Length of the looping part of the hallway, and where its ends are (z = +-24).
const LOOP_LENGTH := 48.0
const END_Z := 24.0
## After this many wrong turns the hallway is as distorted as it gets.
const MAX_DISTORTION_STEPS := 5
## Hours per second on the wall clock (a visible tick forward; Loop 3: backward).
const CLOCK_NORMAL := 1.0 / 60.0
const CLOCK_BACKWARD := -0.3
## Mote's hints: after this many seconds in a loop (or a wrong turn).
const HINT_SECONDS := 30.0
const CLOCK_LINE_SECONDS := 20.0
const BACKWARD_HINT_SECONDS := 40.0
const BACKWARD_HINT2_SECONDS := 75.0

var stage := Stage.START
var wrong_turns := 0
var has_pass := false

var _stage_wrong_turns := 0
var _stage_time := 0.0
var _pass_time := 0.0
var _blinking := false
var _said: Dictionary = {}
var _base_fog_end := 24.0
var _base_ambient := 0.25

@onready var player: CharacterBody3D = $Player
@onready var world_environment: WorldEnvironment = $WorldEnvironment
@onready var section: Array[Node] = [$Hallway/S0, $Hallway/S1, $Hallway/S2, $Hallway/S3, $Hallway/S4, $Hallway/S5]
@onready var module_2f: Node3D = $Hallway/S3
@onready var door_2a: Node3D = $Hallway/S2.door
@onready var door_2f: Node3D = $Hallway/S3.door
@onready var locker: Node3D = $HummingLocker
@onready var clock: Node3D = $WallClock
@onready var poster: Node3D = $Poster
@onready var start_marker: Marker3D = $Markers/Start
@onready var new_section_marker: Marker3D = $Markers/NewSection
@onready var door_hint: HintMarker = $Hints/Door2A
@onready var locker_hint: HintMarker = $Hints/Locker
@onready var door_2f_hint: HintMarker = $Hints/Door2F
@onready var exit_hint: HintMarker = $Hints/Exit


func _ready() -> void:
	# The fog and light change as the hallway distorts: work on a private copy.
	world_environment.environment = world_environment.environment.duplicate(true)
	_base_fog_end = world_environment.environment.fog_depth_end
	_base_ambient = world_environment.environment.ambient_light_energy
	for module in section:
		if module.door:
			module.door.entered.connect(_on_door_entered)
	locker.opened.connect(_on_locker_opened)
	var start := GameState.debug_boss_start
	GameState.debug_boss_start = 0
	await get_tree().physics_frame
	if start > 0:
		GameState.set_flag("2-1:opening")
		_skip_to(start)
	elif GameState.has_flag("2-1:opening") or GameState.debug_skip_cutscenes:
		_start_loop()
	else:
		_play_opening()


# --- Opening cutscene ---------------------------------------------------------

func _play_opening() -> void:
	var hud = player.hud
	hud.fade_to(1.0, 0.0)
	player.mote.hide_instantly()
	# Lying on the floor, looking up at the lights.
	player.eye_offset = -1.35
	Cutscene.begin(player)
	player.head.rotation.x = deg_to_rad(70.0)
	await Cutscene.wait(self, 1.0)
	# Ren lands hard on a checkered tile floor.
	AudioManager.play_sound("thud")
	await hud.fade_to(0.0, 1.4).finished
	await Cutscene.wait(self, 1.2)
	# Sit up: a long school hallway stretches in both directions, no end in sight.
	Cutscene.set_eye_height(player, -0.7, 1.0)
	await Cutscene.look_at(player, player.global_position + Vector3(0, 1.0, -30), 1.2)
	await Cutscene.wait(self, 1.2)
	await Cutscene.look_at(player, player.global_position + Vector3(0, 1.0, 30), 2.0)
	await Cutscene.wait(self, 0.6)
	# A school bell rings, but nobody comes.
	AudioManager.play_sound("bell")
	await Cutscene.wait(self, 2.5)
	await Cutscene.look_at(player, player.global_position + Vector3(0, 1.0, -30), 1.4)
	await Cutscene.set_eye_height(player, 0.0, 0.8)
	await Cutscene.say("ch2_opening_ren")
	# Mote climbs out of Ren's hood, a little crumpled.
	await player.mote.appear()
	await Cutscene.say("ch2_opening")
	# The poster: "YOU HAVE ONE CHANCE." Look away, look back: "YOU ALREADY MISSED IT."
	var poster_point: Vector3 = poster.global_position
	await Cutscene.look_at(player, poster_point, 1.2)
	await Cutscene.wait(self, 1.8)
	await Cutscene.look_at(player, player.global_position + Vector3(0, 1.4, -30), 0.9)
	await Cutscene.wait(self, 0.8)
	await Cutscene.look_at(player, poster_point, 0.7)
	await Cutscene.wait(self, 1.5)
	await Cutscene.say("ch2_poster")
	await Cutscene.look_at(player, player.global_position + Vector3(0, 1.6, -30), 0.8)
	Cutscene.end(player)
	_start_loop()


func _start_loop() -> void:
	GameState.set_flag("2-1:opening")
	player.eye_offset = 0.0
	player.mote.visible = true
	_apply_stage()
	_update_objective()
	await Cutscene.wait(self, 0.8)
	DialogueManager.start("ch2_find_way", false)


## Debug starts (F1 menu): 1-3 = that loop, 4 = the new section.
func _skip_to(start: int) -> void:
	if start >= 4:
		_apply_stage()
		_enter_new_section(false)
		return
	stage = start as Stage
	_apply_stage()
	_update_objective()


# --- The loop -----------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if _blinking or stage == Stage.OUT or not GameState.has_flag("2-1:opening"):
		return
	_stage_time += delta
	if has_pass:
		_pass_time += delta
	var z := player.global_position.z
	if z < -END_Z:
		_crossed_end(-1.0)
	elif z > END_Z:
		_crossed_end(1.0)
	_update_door_2f()
	_update_hints()


## Walked off the north (-1) or south (+1) end of the hallway.
func _crossed_end(direction: float) -> void:
	if stage == Stage.BACKWARD_CLOCK and is_walking_backward():
		_enter_new_section(true)
		return
	# Seamless wrap-around: the same spot at the other end.
	player.global_position.z -= direction * LOOP_LENGTH
	player._fall_start_y = player.global_position.y
	if stage == Stage.START:
		_advance_to(Stage.AJAR_DOOR)
		DialogueManager.start("ch2_first_loop", false)
	else:
		_wrong_turn()


## Moving away from where Ren is looking (the S key), at walking pace.
func is_walking_backward() -> bool:
	var facing := -player.global_basis.z
	var moving := Vector3(player.velocity.x, 0.0, player.velocity.z)
	return moving.length() > 1.0 and Vector3(facing.x, 0.0, facing.z).normalized().dot(moving.normalized()) < -0.5


func _on_door_entered(door: Node3D) -> void:
	if _blinking or stage == Stage.OUT:
		return
	var right_door := (stage == Stage.START) \
		or (stage == Stage.AJAR_DOOR and door == door_2a) \
		or (stage == Stage.HUMMING_LOCKER and door == door_2f)
	if right_door:
		var next: Stage = Stage.AJAR_DOOR if stage == Stage.START else (stage + 1) as Stage
		if stage == Stage.AJAR_DOOR:
			DialogueManager.start("ch2_loop1_enter", false)
		await _blink_to_start(_advance_to.bind(next))
		if next == Stage.AJAR_DOOR:
			DialogueManager.start("ch2_first_loop", false)
	else:
		await _blink_to_start(_wrong_turn)


## A quick fade to black, back to the start of the hallway, and fade in again.
## `while_dark` runs while the screen is black (so changes are never seen).
func _blink_to_start(while_dark: Callable) -> void:
	_blinking = true
	await player.hud.fade_to(1.0, 0.15).finished
	player.global_position = start_marker.global_position
	player._fall_start_y = player.global_position.y
	player.rotation.y = start_marker.global_rotation.y
	player.head.rotation.x = 0.0
	player.velocity = Vector3.ZERO
	while_dark.call()
	_reset_doors()
	await Cutscene.wait(self, 0.2)
	player.hud.fade_to(0.0, 0.4)
	_blinking = false


func _advance_to(next: Stage) -> void:
	stage = next
	_stage_time = 0.0
	_stage_wrong_turns = 0
	GameState.set_flag("2-1:loop%d" % int(stage))
	_apply_stage()
	_update_objective()
	_flicker()


## Put the hallway in the state of the current loop (only its one change).
func _apply_stage() -> void:
	has_pass = false
	_pass_time = 0.0
	locker.reset()
	locker.set_humming(stage == Stage.HUMMING_LOCKER)
	module_2f.set_board_over_door(true)
	clock.tick_speed = CLOCK_BACKWARD if stage == Stage.BACKWARD_CLOCK else CLOCK_NORMAL
	for hint in [door_hint, locker_hint, door_2f_hint, exit_hint]:
		hint.active = false
	_reset_doors()


## Every door closed, except 2-A in Loop 1 (slightly open).
func _reset_doors() -> void:
	for module in section:
		if module.door and module.door.visible:
			module.door.close(0.0)
	door_2a.set_ajar(stage == Stage.AJAR_DOOR)


## Not what the loop wanted: same loop, but darker and more distorted.
func _wrong_turn() -> void:
	wrong_turns += 1
	_stage_wrong_turns += 1
	_apply_distortion()
	_flicker()
	if wrong_turns == 1:
		DialogueManager.start("ch2_wrong_turn", false)
	elif not _said.has("wrong_again"):
		_said["wrong_again"] = true
		DialogueManager.start("ch2_wrong_turn_again", false)


## 0..1: how distorted the hallway is (grows with every wrong turn).
func distortion() -> float:
	return minf(float(wrong_turns) / MAX_DISTORTION_STEPS, 1.0)


func _apply_distortion() -> void:
	var amount := distortion()
	for module in $Hallway.get_children():
		module.distortion = amount
	var environment := world_environment.environment
	environment.fog_depth_end = lerpf(_base_fog_end, _base_fog_end * 0.55, amount)
	environment.ambient_light_energy = lerpf(_base_ambient, _base_ambient * 0.35, amount)
	environment.fog_light_color = Color(0.02, 0.025, 0.03).lerp(Color(0.12, 0.01, 0.02), amount)


## The lights stutter for a moment: something just changed.
func _flicker() -> void:
	AudioManager.play_sound("flicker")
	for module in $Hallway.get_children():
		module.flicker_now()


func _update_objective() -> void:
	match stage:
		Stage.START:
			GameState.set_objective("Find a way out of the hallway")
		Stage.OUT:
			GameState.set_objective("Go through the door at the end of the hall")
		_:
			if stage == Stage.HUMMING_LOCKER and has_pass:
				GameState.set_objective("Find room 2-F")
			else:
				GameState.set_objective("Something changed. Follow what's different")


# --- Loop 2: the humming locker and room 2-F ---------------------------------------

func _on_locker_opened() -> void:
	has_pass = true
	_pass_time = 0.0
	locker_hint.active = false
	GameState.show_message("You found a hall pass: ROOM 2-F")
	DialogueManager.start("ch2_hall_pass", false)
	_update_objective()


## Room 2-F appears once Ren has the pass, but only while Ren isn't looking at
## the bulletin board it replaces. The first time it's seen, Mote comments.
func _update_door_2f() -> void:
	if stage != Stage.HUMMING_LOCKER or not has_pass:
		return
	var spot: Vector3 = module_2f.global_position + Vector3(-1.9, 1.5, 0)
	if not door_2f.visible:
		if not SightCheck.player_sees(self, spot):
			module_2f.set_board_over_door(false)
			door_2f.close(0.0)
	elif not _said.has("2f") and SightCheck.player_sees(self, spot):
		_said["2f"] = true
		DialogueManager.start("ch2_2f_appeared", false)


# --- Mote's hints ---------------------------------------------------------------

func _update_hints() -> void:
	var stuck := _stage_wrong_turns > 0
	match stage:
		Stage.AJAR_DOOR:
			if (stuck or _stage_time > HINT_SECONDS) and _say_once("hint_door", "ch2_hint_door"):
				door_hint.active = true
		Stage.HUMMING_LOCKER:
			if not has_pass and (stuck or _stage_time > HINT_SECONDS) and _say_once("hint_hum", "ch2_loop2_hint"):
				locker_hint.active = true
			# Found the pass but can't find the room: point at it.
			door_2f_hint.active = has_pass and door_2f.visible and (_pass_time > HINT_SECONDS or _stage_wrong_turns > 1)
		Stage.BACKWARD_CLOCK:
			var clock_seen := SightCheck.player_sees(self, clock.global_position)
			if clock_seen or _stage_time > CLOCK_LINE_SECONDS:
				_say_once("clock", "ch2_loop3_clock")
			if _said.has("clock") and (_stage_wrong_turns >= 1 or _stage_time > BACKWARD_HINT_SECONDS):
				_say_once("backward", "ch2_backward_hint")
			if _said.has("backward") and (_stage_wrong_turns >= 2 or _stage_time > BACKWARD_HINT2_SECONDS):
				_say_once("backward2", "ch2_backward_hint2")


## Play an ambient Mote line the first time only. Returns true once it has been said.
func _say_once(key: String, conversation: String) -> bool:
	if not _said.has(key):
		# Don't talk over another line; try again next frame.
		if DialogueManager.is_active():
			return false
		_said[key] = true
		DialogueManager.start(conversation, false)
	return true


# --- The new section ------------------------------------------------------------

func _enter_new_section(blink: bool) -> void:
	stage = Stage.OUT
	GameState.set_flag("2-1:out")
	if blink:
		_blinking = true
		await player.hud.fade_to(1.0, 0.2).finished
	# Same way round as the main hallway, so Ren keeps facing the same way.
	var yaw: float = player.rotation.y if blink else new_section_marker.global_rotation.y
	player.global_position = new_section_marker.global_position
	player._fall_start_y = player.global_position.y
	player.rotation.y = yaw
	player.velocity = Vector3.ZERO
	GameState.set_checkpoint(new_section_marker.global_position, new_section_marker.global_rotation.y)
	for hint in [door_hint, locker_hint, door_2f_hint]:
		hint.active = false
	exit_hint.active = true
	_update_objective()
	if blink:
		await Cutscene.wait(self, 0.3)
		player.hud.fade_to(0.0, 0.6)
		_blinking = false
		AudioManager.play_sound("bell")
		DialogueManager.start("ch2_new_section", false)
