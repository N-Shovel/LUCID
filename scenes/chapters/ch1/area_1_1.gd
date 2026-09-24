extends Node3D
## Area 1-1: Town Square. Teaches looking around, noticing dream errors
## (Lucidity), and the first Bend.
##
## Story flow:
##   1. Opening cutscene: black screen and a slowing clock, Ren wakes on a bench,
##      meets Mote, looks up at the 13-hour clock.
##   2. Find the three dream errors (clock, upward fountain, scrambling sign).
##   3. Mote teaches Bend: the crates become stairs up to the shed roof.
##   4. Over the low wall behind the shed to the exit (-> 1-2).
## Optional: talk to the Baker three times; Memory Fragment #1 on a lamppost.

## Sitting on the bench: the eyes are this much lower than standing.
const SIT_EYE_OFFSET := -0.65
const ERRORS_NEEDED := 3

var _errors_found := 0
var _ticking := false

@onready var player: CharacterBody3D = $Player
@onready var clock: Node3D = $ClockTower/Clock13
@onready var baker: Node3D = $Townsfolk/Baker
@onready var dream_errors: Array[DreamError] = [
	$ClockTower/Clock13/DreamError, $UpwardFountain/DreamError, $ScrambleSign/DreamError]
@onready var crates_bend: Bendable = $CrateStairs/Bend
@onready var crates_hint: HintMarker = $Hints/Crates
@onready var roof_hint: HintMarker = $Hints/Roof
@onready var exit_hint: HintMarker = $Hints/Exit


func _ready() -> void:
	for dream_error in dream_errors:
		dream_error.noticed.connect(_on_dream_error_noticed)
	crates_bend.bent.connect(_on_crates_bent)
	$Triggers/Rooftop.triggered.connect(_on_rooftop_reached)
	if GameState.has_flag("1-1:opening") or GameState.debug_skip_cutscenes:
		_start_tutorial()
	else:
		_play_opening()


# --- Opening cutscene --------------------------------------------------------

func _play_opening() -> void:
	var hud = player.hud
	hud.fade_to(1.0, 0.0)
	player.mote.hide_instantly()
	player.eye_offset = SIT_EYE_OFFSET
	Cutscene.begin(player)

	# Black screen. A ticking clock, slowing down.
	_tick_slowly()
	await Cutscene.wait(self, 1.5)
	await Cutscene.say("ch1_opening_vo")
	_ticking = false
	await Cutscene.wait(self, 1.2)

	# The ticking stops. Ren opens their eyes (a slow, heavy blink).
	await hud.fade_to(0.3, 1.4).finished
	await hud.fade_to(0.85, 0.35).finished
	await hud.fade_to(0.0, 1.6).finished
	await Cutscene.wait(self, 0.8)

	# Townsfolk walking in slow circles, repeating their lines.
	await Cutscene.look_at(player, baker.global_position + Vector3.UP * 1.4, 2.2)
	await Cutscene.wait(self, 2.0)
	await Cutscene.look_at(player, player.global_position + Vector3(4, 1.2, 0), 1.4)

	# Something rustles in Ren's pocket: the paper unfolds into a fox.
	await player.mote.appear()
	await Cutscene.say("ch1_opening_mote")

	# The camera pans up to the clock tower.
	await Cutscene.look_at(player, clock.global_position, 2.5)
	await Cutscene.wait(self, 1.0)
	await Cutscene.say("ch1_opening_clock")

	# Stand up, look ahead, and hand over control.
	Cutscene.set_eye_height(player, 0.0, 0.8)
	await Cutscene.look_level(player, 1.0)
	Cutscene.end(player)
	_start_tutorial()


## Ticks that get further and further apart until _ticking goes false.
func _tick_slowly() -> void:
	_ticking = true
	var gap := 0.45
	while _ticking:
		AudioManager.play_sound("tick")
		await Cutscene.wait(self, gap)
		gap = minf(gap * 1.15, 1.6)


# --- Tutorial ---------------------------------------------------------------

func _start_tutorial() -> void:
	GameState.set_flag("1-1:opening")
	player.eye_offset = 0.0
	if crates_bend.used:
		return
	_update_objective()
	await Cutscene.wait(self, 0.8)
	DialogueManager.start("ch1_find_errors", false)


func _update_objective() -> void:
	GameState.set_objective("Find the dream errors (%d/%d)" % [_errors_found, ERRORS_NEEDED])


func _on_dream_error_noticed() -> void:
	_errors_found += 1
	if crates_bend.used:
		return
	if _errors_found < ERRORS_NEEDED:
		_update_objective()
		return
	# All three found: let Mote's comment finish, then teach Bend.
	while DialogueManager.is_active():
		await DialogueManager.dialogue_finished
	if crates_bend.used:
		return
	GameState.set_objective("Bend the crates into stairs (hold E)")
	crates_hint.active = true
	await Cutscene.say("ch1_bend_tutorial")


func _on_crates_bent() -> void:
	crates_hint.active = false
	roof_hint.active = true
	GameState.set_objective("Climb onto the shed roof")
	DialogueManager.start("ch1_after_bend", false)


func _on_rooftop_reached(_player: Node3D) -> void:
	roof_hint.active = false
	exit_hint.active = true
	GameState.set_objective("Head for the clock tower")
	DialogueManager.start("ch1_rooftop", false)
