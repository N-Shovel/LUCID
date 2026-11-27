class_name ExaminerFight
extends Node
## The Examiner boss fight: the GAMEPLAY of its three phases. The area script
## (area_2_boss.gd) owns the story around it: it calls start_phase(n), waits for
## `phase_won`, plays the cutscene between phases, and so on. Same split as the
## Lamplighter (lamplighter_fight.gd).
##
## The boss bar is the Examiner's health. Phase 1 takes it down to 40%; Phase 3's
## full-power Dawnbreak takes off 40% more. Answering its question heals it.
##
## PHASE 1 - The Pop Quiz. It throws glowing QUESTION MARKS (slow, they bounce
##   off the walls) and slams RED-INK Xs onto the floor (a faint X first, then
##   wet ink that fills Drowsiness). Four ANSWER SHEETS orbit it: Pulse one and
##   it flies into the Examiner's face (approved adaptation). 4 hits.
## PHASE 2 - Comparison. The Mara-Echo (mara_echo.gd) mirrors Ren, better and
##   faster; Pulse passes through it. Standing still lets it come close, stop,
##   and fade away. The Examiner only watches. Mote hints after ~30 s.
## PHASE 3 - The Final Question. Its face is fully cracked; it asks "ARE. YOU.
##   GOOD. ENOUGH?" over and over, louder each time, inside a storm of question
##   marks, red ink and thrown desks. Two huge panels, YES and NO, are traps:
##   picking either heals it (+20%) and makes the storm stronger. The real way:
##   notice that the floating question is a dream error (through the lens: it
##   fills Lucidity), walk through the storm to its base and use a FULL-POWER
##   Dawnbreak (Q while the Lucidity bar is full). If that doesn't finish it, it
##   asks again (and the question can be noticed again).
##
## Falling asleep keeps your progress (hits, health, the storm level) and starts
## the current phase over.

signal phase_won(phase: int)
## Ren picked a panel in Phase 3 (the area script and tests listen).
signal answered(answer: String)

const QUESTION_SCENE := preload("res://scenes/bosses/question_mark.tscn")
const INK_SCENE := preload("res://scenes/bosses/ink_mark.tscn")
const DESK_SCENE := preload("res://scenes/bosses/thrown_desk.tscn")

## The hall's floor is a circle this big (question marks bounce off its edge).
const ARENA_RADIUS := 13.2
## Hazards never land closer than this to the Examiner's middle (its base).
const BASE_CLEARANCE := 3.2

# Phase 1
const SHEET_HITS := 4
const SHEET_DAMAGE := 0.15
const PHASE1_QUESTION_INTERVAL := 3.2
const PHASE1_MAX_QUESTIONS := 3
const PHASE1_INK_INTERVAL := 6.5

# Phase 2
const MARA_HINT_SECONDS := 30.0
const MARA_HINT2_SECONDS := 60.0

# Phase 3
const FULL_POWER_DAMAGE := 0.4
const ANSWER_HEAL := 0.2
const REPEAT_SECONDS := 8.0
## Storm level 1..3: [question interval, max question marks, ink interval, desk interval].
const STORM := {
	1: [2.8, 4, 6.0, 5.0],
	2: [2.2, 6, 4.8, 3.8],
	3: [1.7, 8, 3.8, 2.8],
}

@export var player: CharacterBody3D
@export var examiner: Node3D
@export var mara_echo: CharacterBody3D
## Parent of the answer sheets (answer_sheet.tscn).
@export var sheets_root: Node3D
## Where question marks, ink and desks are added. Keep it at the world origin.
@export var summons_root: Node3D
@export var yes_panel: Node3D
@export var no_panel: Node3D

## 0 = not fighting, 1..3 = the current phase.
var phase := 0
## Answer sheets that hit its face (0..4).
var hits := 0
## 1 = full, 0 = defeated.
var health := 1.0
## Phase 3 storm strength (1..3). Each answer raises it.
var storm_level := 1
## Phase 2: Pulses Ren threw at the Mara-Echo, and seconds in the phase.
var mara_attacks := 0
var phase_time := 0.0
## Phase 3: YES/NO picks so far.
var answers: Array[String] = []

var _active := false
var _question_timer := 0.0
var _ink_timer := 0.0
var _desk_timer := 0.0
var _repeat_timer := 0.0
var _run_id := 0
var _tips_given: Dictionary = {}


func _ready() -> void:
	examiner.pulsed.connect(_on_examiner_pulsed)
	examiner.dawnbroken.connect(_on_examiner_dawnbroken)
	examiner.question.dream_error.noticed.connect(_on_question_noticed)
	mara_echo.attacked.connect(_on_mara_attacked)
	mara_echo.faded.connect(_on_mara_faded)
	for sheet in sheets():
		sheet.hit_face.connect(_on_sheet_hit)
	yes_panel.chosen.connect(_on_answer_chosen)
	no_panel.chosen.connect(_on_answer_chosen)
	player.fell_asleep.connect(_on_player_fell_asleep)
	player.respawned.connect(_on_player_respawned)


func sheets() -> Array[Node]:
	return sheets_root.get_children()


func is_active() -> bool:
	return _active


## Every question mark, ink X and desk in the hall right now.
func hazards() -> Array[Node]:
	return summons_root.get_children()


# --- Starting and stopping phases ------------------------------------------------

func start_phase(new_phase: int) -> void:
	phase = new_phase
	_active = true
	_run_id += 1
	phase_time = 0.0
	examiner.threatening = true
	match phase:
		1:
			_question_timer = 1.5
			_ink_timer = 4.0
			for i in sheets().size():
				var sheet: Node = sheets()[i]
				sheet.orbit_center = examiner.global_position
				sheet.face_target = examiner.get_face_position()
				sheet.angle = TAU * i / sheets().size()
				sheet.set_enabled(true)
			_update_phase1_objective()
		2:
			mara_attacks = 0
			# It watches; the Mara-Echo is the whole phase.
			examiner.threatening = false
			examiner.spread_arms(false)
			# (The phase-2 cutscene may already have brought it out.)
			if mara_echo.state == mara_echo.State.HIDDEN:
				mara_echo.appear(_mara_spot(), player)
			else:
				mara_echo.state = mara_echo.State.MIRROR
			GameState.set_objective("It copies everything you do. Only better.")
		3:
			examiner.crack_fully()
			if examiner.scale.x < 1.24:
				examiner.scale = Vector3.ONE * 1.25
			examiner.question.ask()
			yes_panel.set_shown(true)
			no_panel.set_shown(true)
			_question_timer = 2.0
			_ink_timer = 3.5
			_desk_timer = 4.0
			_repeat_timer = REPEAT_SECONDS
			GameState.set_objective("ARE. YOU. GOOD. ENOUGH?")
	_update_bar()


## End the fight (a phase was won, or a cutscene is about to play). Clears every
## hazard and puts it at rest.
func stop() -> void:
	_active = false
	_run_id += 1
	clear_summons()
	for sheet in sheets():
		sheet.set_enabled(false)
	mara_echo.vanish()
	yes_panel.set_shown(false)
	no_panel.set_shown(false)
	examiner.threatening = false
	examiner.reset_pose()


## Question marks pop, ink dries up, desks vanish.
func clear_summons() -> void:
	for node in hazards():
		if node.has_method("burn_out"):
			node.burn_out()
		else:
			node.queue_free()


func _win(won_phase: int) -> void:
	stop()
	phase_won.emit(won_phase)


# --- Every frame ------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not _active or player.is_movement_locked():
		return
	phase_time += delta
	match phase:
		1:
			examiner.face_toward(player.global_position, delta)
			_question_timer -= delta
			if _question_timer <= 0.0:
				_question_timer = PHASE1_QUESTION_INTERVAL
				_throw_questions(1, PHASE1_MAX_QUESTIONS)
			_ink_timer -= delta
			if _ink_timer <= 0.0:
				_ink_timer = PHASE1_INK_INTERVAL
				_slam_ink()
		2:
			examiner.face_toward(player.global_position, delta)
			if phase_time > MARA_HINT_SECONDS and mara_attacks > 0:
				_tip_once("ch2_boss_mara_hint")
			if phase_time > MARA_HINT2_SECONDS:
				_tip_once("ch2_boss_mara_hint2")
		3:
			_phase3_tick(delta)


func _phase3_tick(delta: float) -> void:
	examiner.face_toward(player.global_position, delta)
	var storm: Array = STORM[storm_level]
	_question_timer -= delta
	if _question_timer <= 0.0:
		_question_timer = storm[0]
		_throw_questions(2 if storm_level < 3 else 3, storm[1])
	_ink_timer -= delta
	if _ink_timer <= 0.0:
		_ink_timer = storm[2]
		_slam_ink()
	_desk_timer -= delta
	if _desk_timer <= 0.0:
		_desk_timer = storm[3]
		_throw_desk()
	# "ARE. YOU. GOOD. ENOUGH?", louder each time.
	_repeat_timer -= delta
	if _repeat_timer <= 0.0:
		_repeat_timer = REPEAT_SECONDS
		if examiner.question.is_asking():
			examiner.question.repeat_louder()
			examiner.boom()
			AudioManager.play_sound_at("examiner", examiner.get_face_position(), -2.0 + 2.0 * examiner.question.loudness)
			if not DialogueManager.is_active():
				DialogueManager.start("ch2_boss_question", false)
	if phase_time > 25.0 and examiner.question.is_asking():
		_tip_once("ch2_boss_question_hint")


# --- Hazards -----------------------------------------------------------------------

## Throw `count` question marks in a fan at Ren (if fewer than `max_alive` fly).
func _throw_questions(count: int, max_alive: int) -> void:
	var alive := hazards().filter(func(n): return n.has_method("launch_toward")).size()
	if alive >= max_alive:
		return
	examiner.throw_pose(0.6)
	AudioManager.play_sound_at("question", examiner.global_position + Vector3.UP * 4.0, 3.0)
	var to_player := player.global_position - examiner.global_position
	to_player.y = 0.0
	var forward := to_player.normalized() if to_player.length() > 0.1 else Vector3.BACK
	for i in mini(count, max_alive - alive):
		# Spread the fan: -20, 0, +20 degrees around "straight at Ren".
		var spread := deg_to_rad(20.0) * (i - (count - 1) / 2.0)
		var direction := forward.rotated(Vector3.UP, spread)
		var question := QUESTION_SCENE.instantiate()
		question.arena_radius = ARENA_RADIUS
		question.arena_center = Vector3(examiner.global_position.x, 0.0, examiner.global_position.z)
		# summons_root sits at the origin, so local = world position.
		question.position = examiner.global_position + direction * 2.6 + Vector3.UP * 1.2
		summons_root.add_child(question)
		question.launch_toward(question.position + direction * 10.0)


## Slam a red-ink X where Ren is standing (give or take a little).
func _slam_ink() -> void:
	examiner.slam_pose(1.2)
	var mark := INK_SCENE.instantiate()
	mark.position = _hazard_spot(1.2)
	mark.rotation.y = randf() * TAU
	summons_root.add_child(mark)


## It grabs a desk or a chair off the floor and throws it from its hand.
func _throw_desk() -> void:
	var desk := DESK_SCENE.instantiate()
	desk.chair = randf() < 0.5
	summons_root.add_child(desk)
	var id := _run_id
	var hand: Vector3 = await examiner.throw_object(desk)
	if not is_instance_valid(desk):
		return  # cleared (fell asleep, cutscene)
	if id != _run_id or not _active:
		desk.queue_free()
		return
	desk.throw(hand, _hazard_spot(1.5))


## A floor point near Ren, inside the hall and away from the Examiner's base.
func _hazard_spot(scatter: float) -> Vector3:
	var spot := Vector3(player.global_position.x, 0.0, player.global_position.z)
	spot += Vector3(randf_range(-scatter, scatter), 0.0, randf_range(-scatter, scatter))
	var center := Vector3(examiner.global_position.x, 0.0, examiner.global_position.z)
	var from_center := spot - center
	if from_center.length() < BASE_CLEARANCE:
		spot = center + (from_center.normalized() if from_center.length() > 0.01 else Vector3.BACK) * BASE_CLEARANCE
	return spot.limit_length(ARENA_RADIUS - 1.0)


# --- Phase 1: answer sheets -------------------------------------------------------

func _on_sheet_hit() -> void:
	if phase != 1 or not _active:
		return
	hits += 1
	health = maxf(health - SHEET_DAMAGE, 0.0)
	examiner.flash_hit()
	examiner.set_sheet_damage(float(hits) / SHEET_HITS)
	AudioManager.play_sound_at("boss_hit", examiner.get_face_position(), 6.0)
	AudioManager.play_sound_at("crack", examiner.get_face_position(), 4.0)
	_update_bar()
	if hits == 1:
		_tip_once("ch2_boss_first_crack")
	if hits >= SHEET_HITS:
		_win(1)
	else:
		_update_phase1_objective()


func _update_phase1_objective() -> void:
	GameState.set_objective("Pulse the answer sheets into its face (%d/%d)" % [hits, SHEET_HITS])


func _on_examiner_pulsed(_impulse: Vector3) -> void:
	if not _active:
		return
	AudioManager.play_sound_at("clink", examiner.global_position + Vector3.UP * 2.0, 2.0)
	if phase == 1:
		_tip_once("ch2_boss_pulse_tip")


# --- Phase 2: the Mara-Echo ------------------------------------------------------

## In front of Ren, a little toward the Examiner (where it can be seen).
func _mara_spot() -> Vector3:
	var flat_player := Vector3(player.global_position.x, 0.0, player.global_position.z)
	var to_examiner := Vector3(examiner.global_position.x, 0.0, examiner.global_position.z) - flat_player
	var direction := to_examiner.normalized() if to_examiner.length() > 0.1 else Vector3.FORWARD
	var spot := flat_player + direction * 6.0
	if spot.distance_to(Vector3(examiner.global_position.x, 0.0, examiner.global_position.z)) < BASE_CLEARANCE:
		spot = flat_player + direction.rotated(Vector3.UP, PI / 2.0) * 6.0
	return spot.limit_length(ARENA_RADIUS - 1.0)


func _on_mara_attacked() -> void:
	if phase == 2 and _active:
		mara_attacks += 1
		AudioManager.play_sound_at("whisper", mara_echo.global_position + Vector3.UP * 1.4, 0.0)
		if mara_attacks == 1:
			_tip_once("ch2_boss_mara_passes")


func _on_mara_faded() -> void:
	if phase == 2 and _active:
		_win(2)


# --- Phase 3: the final question --------------------------------------------------

func _on_answer_chosen(answer: String) -> void:
	if phase != 3 or not _active:
		return
	answers.append(answer)
	health = minf(health + ANSWER_HEAL, 1.0)
	storm_level = mini(storm_level + 1, 3)
	examiner.heal()
	AudioManager.play_sound_at("heal", examiner.get_face_position(), 6.0)
	if not examiner.question.is_asking():
		examiner.question.ask()
	_update_bar()
	DialogueManager.start("ch2_boss_answer_" + answer.to_lower(), false)
	answered.emit(answer)
	_trap_tip_later()


func _trap_tip_later() -> void:
	await Cutscene.wait(self, 3.0)
	if phase == 3 and _active:
		_tip_once("ch2_boss_trap")


func _on_question_noticed() -> void:
	if phase != 3 or not _active:
		return
	GameState.set_objective("Walk through the storm to its base. Full-power Dawnbreak [Q]")
	DialogueManager.start("ch2_boss_not_real", false)


func _on_examiner_dawnbroken(full_power: bool) -> void:
	if phase != 3 or not _active:
		return
	if not full_power:
		AudioManager.play_sound_at("clink", examiner.get_face_position(), 4.0)
		_tip_once("ch2_boss_not_full")
		return
	health = maxf(health - FULL_POWER_DAMAGE, 0.0)
	examiner.flash_hit()
	AudioManager.play_sound_at("boss_hit", examiner.get_face_position(), 8.0)
	_update_bar()
	if health <= 0.001:
		_win(3)
		return
	# Still standing (Ren answered it before): it asks again.
	examiner.question.ask()
	GameState.set_objective("ARE. YOU. GOOD. ENOUGH?")
	DialogueManager.start("ch2_boss_asks_again", false)


# --- Falling asleep during the fight -------------------------------------------

func _on_player_fell_asleep() -> void:
	if not _active:
		return
	_run_id += 1
	clear_summons()
	mara_echo.vanish()


## Back at the checkpoint: pick the phase up again.
func _on_player_respawned() -> void:
	if not _active:
		return
	start_phase(phase)


# --- Helpers --------------------------------------------------------------------

func _update_bar() -> void:
	player.hud.show_boss_bar("The Examiner", health, Color(0.85, 0.1, 0.12))


func _tip_once(conversation: String) -> void:
	if _tips_given.has(conversation):
		return
	_tips_given[conversation] = true
	DialogueManager.start(conversation, false)
