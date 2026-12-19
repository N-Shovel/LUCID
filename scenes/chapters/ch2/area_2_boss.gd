extends Node3D
## Area 2-boss: the FINAL EXAM lecture hall. The Examiner fight, the closing
## cutscene, Anchor 2 (the Phone, which grants Echo Call) and the flood into
## Chapter 3. The fight's GAMEPLAY is in scenes/bosses/examiner_fight.gd; this
## script owns the story around it (same split as area_1_boss.gd).
##
## Story flow:
##   1. Intro: "REN ALVAREZ. You are late..." (blocking dialogue on arrival,
##      before anything attacks).
##   2. Phases 1-3. Between phases, a short cutscene: it summons the Mara-Echo
##      (-> phase 2); its face fully cracks and it towers over Ren (-> phase 3).
##      During the fight Mote only speaks in ambient lines (the safety rule).
##   3. Defeat: it collapses into a heap of desks and blank paper; the red ink
##      drains away.
##   4. Closing: silence, then a phone buzzes in the rubble. Tap E to dig it out:
##      ANCHOR 2 + Echo Call. Ren's thumb hovers over Mara's messages ("Later.").
##   5. Mote has Ren try Echo Call (F); the echo comes back from the doors, wet.
##      Water pours in under the doors and rises over Ren; the Somnarch speaks.
##      -> area 3-1.
## Debug: GameState.debug_boss_start (from the F1 menu) starts at a phase (1-3) or
## at the closing (4).

## Where every phase's checkpoint is (just inside the doors).
const ENTRY := Vector3(0, 0, 11.5)
## Pause after the Anchor banner appears, so it can be read.
const ANCHOR_PAUSE := 4.0
## How long Mote waits for Ren to try Echo Call before the water comes anyway.
const ECHO_CALL_WAIT := 20.0

@onready var player: CharacterBody3D = $Player
@onready var fight: ExaminerFight = $Fight
@onready var examiner: Node3D = $Examiner
@onready var mara_echo: CharacterBody3D = $MaraEcho
@onready var phone: Node3D = $Phone
@onready var doors: Node3D = $Doors
@onready var water_seep: MeshInstance3D = $Water/Seep
@onready var water_surface: MeshInstance3D = $Water/Surface
@onready var phone_hint: HintMarker = $Hints/Phone

var _echo_called := false


func _ready() -> void:
	phone.taken.connect(_on_phone_taken)
	player.echo_call.used.connect(func(): _echo_called = true)
	GameState.set_objective("")
	var start := GameState.debug_boss_start
	GameState.debug_boss_start = 0
	# Let the player finish setting up (its checkpoint) before the story starts.
	await get_tree().physics_frame
	match start:
		1, 2, 3:
			GameState.set_flag("2-boss:intro")
			_setup_for_phase(start)
			_run_fight(start)
		4:
			_setup_defeated()
			_closing()
		_:
			_intro()


# --- Intro and the fight --------------------------------------------------------

func _intro() -> void:
	if GameState.has_flag("2-boss:intro") or GameState.debug_skip_cutscenes:
		GameState.set_flag("2-boss:intro")
		_run_fight(1)
		return
	# It starts as a heap of desks in the middle of the hall...
	examiner.set_collapsed(false)
	await Cutscene.wait_until_safe(player)
	Cutscene.begin(player)
	await Cutscene.look_at(player, examiner.global_position + Vector3.UP * 0.8, 1.0)
	# ...and the Examiner rises: the desks fly up into a tower, the face lights.
	AudioManager.play_sound_at("rumble", examiner.global_position + Vector3.UP, 6.0)
	Cutscene.look_at(player, examiner.get_standing_face_position(), 3.0)
	await examiner.rise(3.0)
	await Cutscene.look_at(player, examiner.get_face_position(), 0.4)
	AudioManager.play_sound_at("examiner", examiner.get_face_position(), 6.0)
	await Cutscene.wait(self, 0.4)
	await Cutscene.say("ch2_boss_intro")
	await Cutscene.look_level(player, 0.6)
	Cutscene.end(player)
	GameState.set_flag("2-boss:intro")
	_run_fight(1)


func _run_fight(from_phase: int) -> void:
	for phase in range(from_phase, 4):
		GameState.set_checkpoint(ENTRY, 0.0)
		fight.start_phase(phase)
		DialogueManager.start("ch2_boss_phase%d" % phase, false)
		await fight.phase_won
		if phase < 3:
			await _transition_to(phase + 1)
	await _defeat()
	await _closing()


func _transition_to(phase: int) -> void:
	var skip := GameState.debug_skip_cutscenes
	if not skip:
		# The fight has cleared every hazard, so this is safe ground.
		await Cutscene.wait_until_safe(player)
		Cutscene.begin(player)
		await Cutscene.look_at(player, examiner.get_face_position(), 1.0)
	if phase == 2:
		# It spreads its arms, and a tall faceless figure steps out of the dark.
		if not skip:
			examiner.spread_arms(true, 0.8)
			AudioManager.play_sound_at("examiner", examiner.get_face_position(), 6.0)
			await Cutscene.wait(self, 0.8)
			mara_echo.appear(fight._mara_spot(), player)
			await Cutscene.look_at(player, mara_echo.global_position + Vector3.UP * 1.6, 1.2)
			await Cutscene.say("ch2_boss_mara_appears")
			examiner.spread_arms(false, 0.6)
	else:
		# The Mara-Echo has faded. Then its face fully cracks, and it towers over
		# Ren and asks one question.
		if not skip:
			await Cutscene.say("ch2_boss_mara_faded")
			await Cutscene.look_at(player, examiner.get_face_position(), 0.6)
			AudioManager.play_sound_at("shatter", examiner.get_face_position(), 6.0)
		examiner.crack_fully()
		await examiner.tower(0.0 if skip else 1.5)
		if not skip:
			await Cutscene.look_at(player, examiner.get_face_position(), 0.8)
			AudioManager.play_sound_at("examiner", examiner.get_face_position(), 8.0)
			await Cutscene.say("ch2_boss_final_question")
	if not skip:
		await Cutscene.look_level(player, 0.6)
		Cutscene.end(player)


func _defeat() -> void:
	player.hud.hide_boss_bar()
	GameState.set_objective("")
	if GameState.debug_skip_cutscenes:
		_setup_defeated()
		return
	await Cutscene.wait_until_safe(player)
	Cutscene.begin(player)
	await Cutscene.look_at(player, examiner.get_face_position(), 0.8)
	# It collapses into a heap of desks and blank paper. The red ink drains away.
	AudioManager.play_sound_at("collapse", examiner.global_position + Vector3.UP * 3.0, 8.0)
	examiner.collapse(2.5)
	await Cutscene.look_at(player, examiner.global_position + Vector3.UP * 0.5, 2.5)
	await Cutscene.wait(self, 1.5)
	await Cutscene.look_level(player, 0.6)
	Cutscene.end(player)


# --- Closing cutscene and Anchor 2 --------------------------------------------

func _closing() -> void:
	GameState.set_flag("2-boss:defeated")
	if not GameState.debug_skip_cutscenes:
		# In the silence, a phone buzzes somewhere in the rubble.
		await Cutscene.wait(self, 1.5)
	phone.start_buzzing()
	GameState.set_objective("Something is buzzing in the rubble")
	phone_hint.active = true
	DialogueManager.start("ch2_closing_buzz", false)


func _on_phone_taken() -> void:
	phone_hint.active = false
	GameState.set_objective("")
	GameState.collect_anchor(2)
	GameState.set_flag("2-boss:anchor")
	if GameState.debug_skip_cutscenes:
		phone.put_away()
		await Cutscene.wait(self, 0.5)
		_try_echo_call()
		return
	await Cutscene.wait_until_safe(player)
	Cutscene.begin(player)
	# It's Ren's own phone, glowing: 3 UNREAD MESSAGES FROM MARA.
	phone.hold_in_front(player.camera)
	await Cutscene.look_level(player, 0.4)
	await Cutscene.wait(self, ANCHOR_PAUSE)
	# Ren's thumb hovers over the messages without opening them.
	await Cutscene.say("ch2_closing_phone")
	phone.put_away()
	await Cutscene.wait(self, 0.6)
	Cutscene.end(player)
	_try_echo_call()


## NEW (not in the Bible): Mote has Ren try the new ability before the flood, so
## the first use of Echo Call is taught here. The echo comes back from the doors.
func _try_echo_call() -> void:
	GameState.set_objective("Try Echo Call [F]")
	_echo_called = false
	DialogueManager.start("ch2_echo_call_try", false)
	var waited := 0.0
	while not _echo_called and waited < ECHO_CALL_WAIT:
		await get_tree().physics_frame
		waited += get_physics_process_delta_time()
	GameState.set_objective("")
	# The answer comes back from under the doors... and it sounds wet.
	await Cutscene.wait(self, 0.8)
	AudioManager.play_sound_at("echo_return", doors.global_position + Vector3.UP, 6.0)
	EchoCall.spawn_ring(self, doors.global_position, 3.0, 0.8)
	_water_seeps(2.0)
	DialogueManager.start("ch2_echo_call_wet", false)
	await Cutscene.wait(self, 0.5 if GameState.debug_skip_cutscenes else 3.0)
	await _flood()


## Water starts pouring in from under the doors.
func _water_seeps(seconds: float) -> void:
	water_seep.visible = true
	AudioManager.play_sound_at("water", doors.global_position, 4.0)
	var tween := create_tween()
	tween.tween_property(water_seep, "scale:z", 6.0, maxf(seconds, 0.001))
	tween.parallel().tween_property(water_seep, "position:z", 11.2, maxf(seconds, 0.001))


## It rises fast, over Ren's knees, waist and chest. The Somnarch speaks. The
## water swallows the screen.
func _flood() -> void:
	GameState.set_flag("2-boss:flood")
	if not GameState.debug_skip_cutscenes:
		await Cutscene.wait_until_safe(player)
		Cutscene.begin(player)
		await Cutscene.look_at(player, doors.global_position + Vector3.UP * 0.5, 1.0)
		water_surface.visible = true
		AudioManager.play_sound("water")
		var rise := create_tween().set_trans(Tween.TRANS_SINE)
		rise.tween_property(water_surface, "position:y", 2.4, 5.0)
		await Cutscene.look_level(player, 1.0)
		await Cutscene.wait(self, 3.0)
		await Cutscene.say("ch2_somnarch_vo")
		await player.hud.fade_to(1.0, 1.5).finished
		await Cutscene.wait(self, 0.8)
	GameState.set_flag("2-boss:done")
	GameState.go_to_area("3-1")


# --- Set-up for the debug starts ---------------------------------------------

## The debug menu can start at any phase: put the hall in the state it would be in.
func _setup_for_phase(phase: int) -> void:
	if phase >= 2:
		fight.hits = ExaminerFight.SHEET_HITS
		fight.health = 1.0 - ExaminerFight.SHEET_HITS * ExaminerFight.SHEET_DAMAGE
		examiner.set_sheet_damage(1.0)
	if phase >= 3:
		examiner.crack_fully()
		examiner.scale = Vector3.ONE * 1.25


## As it is right after the defeat cutscene.
func _setup_defeated() -> void:
	fight.hits = ExaminerFight.SHEET_HITS
	fight.health = 0.0
	fight.stop()
	examiner.crack_fully()
	examiner.set_collapsed()
	player.hud.hide_boss_bar()
	GameState.set_flag("2-boss:intro")
