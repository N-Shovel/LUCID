extends Node3D
## Area 2-3: The Stairwell of Grades. A tense climb, then an escape.
##
## Every step has a letter grade on its front (scenes/props/grade_step.gd):
## D and F crumble, A and B shoot up out of reach, C holds. Find the path of
## C's: "being okay is enough to move forward."
##
## Story flow:
##   1. Flight 1 (8 rows) up to the halfway landing (a checkpoint).
##   2. On the landing, the Echoes swarm from below: they glide up the stairwell
##      after Ren, moving only while Ren isn't looking. Climb flight 2 (8 rows),
##      turning now and then to freeze them. Dawnbreak stuns the ones in view.
##   3. The top landing: double doors marked FINAL EXAM (-> the Examiner, 2-boss).
## Falling more than a few meters = falling asleep (back to the last checkpoint;
## the stairs and the Echoes reset). This is a platforming and chase area, so
## every Mote line here is ambient (the safety rule in cutscene.gd).
## Optional: a lens-only dream error (the report card by the bottom landing).

## How far you can drop before it counts as falling asleep. Falling off flight 1
## and flight 2 leads into the same recovery pit.
const MAX_FALL := 4.5
## Mote points out the C's after this many wrong steps.
const HINT_AFTER_MISTAKES := 2

var swarm_started := false
var mistakes := 0

var _said: Dictionary = {}

@onready var player: CharacterBody3D = $Player
@onready var steps: Array[Node] = $Stairs.get_children()
@onready var echoes: Array[Node] = $Echoes.get_children()
@onready var landing_checkpoint: Node3D = $CheckpointLanding
@onready var exit_hint: HintMarker = $Hints/Exit


func _ready() -> void:
	player.max_fall_height = MAX_FALL
	for step in steps:
		step.crumbled.connect(_on_wrong_step.bind("crumbled"))
		step.rose.connect(_on_wrong_step.bind("rose"))
	$Triggers/Landing.triggered.connect(func(_p): _start_swarm())
	$Triggers/Top.triggered.connect(func(_p): _on_top_reached())
	player.respawned.connect(_on_player_respawned)
	var start := GameState.debug_boss_start
	GameState.debug_boss_start = 0
	GameState.set_objective("Follow a C on every row. The C steps hold.")
	await get_tree().physics_frame
	if start == 1:
		# Debug: start on the halfway landing, with the Echoes on their way.
		player.global_position = landing_checkpoint.global_position
		player.rotation.y = landing_checkpoint.global_rotation.y
		GameState.set_checkpoint(landing_checkpoint.global_position, landing_checkpoint.global_rotation.y)
		_start_swarm()
		return
	await Cutscene.wait(self, 1.0)
	DialogueManager.start("ch2_stairwell_enter", false)


func _physics_process(_delta: float) -> void:
	# A crumbled or raised tile can leave Ren below a flight without a long fall.
	# Use the original stair slope so moving tiles cannot drag the boundary upward.
	var z := player.position.z
	var height := 0.0
	if z < -0.8 and z > -12.0:
		height = -z * (0.55 / 1.4)
	elif z < -16.0 and z > -27.5:
		height = 4.95 + (-z - 15.4) * (0.55 / 1.4)
	else:
		return
	if player.position.y < height - 1.25:
		player.fall_asleep()


func _on_wrong_step(kind: String) -> void:
	mistakes += 1
	if kind == "crumbled":
		_say_once("crumbled", "ch2_step_crumbled")
	else:
		_say_once("rose", "ch2_step_rose")
	if mistakes >= HINT_AFTER_MISTAKES:
		_say_once("c_hint", "ch2_steps_hint")


## Halfway up: the Echoes come up the stairwell from below.
func _start_swarm() -> void:
	if swarm_started:
		return
	swarm_started = true
	GameState.set_flag("2-3:swarm")
	# The landing is the checkpoint for flight 2 (wherever on it Ren stands).
	GameState.set_checkpoint(landing_checkpoint.global_position, landing_checkpoint.global_rotation.y)
	GameState.set_objective("Keep to the C steps. Look back to freeze the Echoes")
	for echo in echoes:
		echo.set_active(true)
	DialogueManager.start("ch2_swarm", false)


func _on_top_reached() -> void:
	GameState.set_flag("2-3:top")
	# Safe at the top: the Echoes stop where they are.
	for echo in echoes:
		echo.set_active(false)
	exit_hint.active = true
	GameState.set_objective("Go through the FINAL EXAM doors")
	_say_once("exam", "ch2_final_exam")


## Falling asleep: the stairs are whole again and the Echoes go back down.
func _on_player_respawned() -> void:
	for step in steps:
		step.reset()
	for echo in echoes:
		echo.reset()


func _say_once(key: String, conversation: String) -> void:
	if _said.has(key):
		return
	_said[key] = true
	DialogueManager.start(conversation, false)
