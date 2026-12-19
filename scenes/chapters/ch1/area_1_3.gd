extends Node3D
## Area 1-3: The Clock Tower Climb. The first platforming challenge.
##
## Route (bottom to top, see the layout comment in area_1_3.tscn):
##   Entry floor -> Gear A (turns forward: just ride it) -> balcony and west
##   walkway past two pendulums -> Gear B (turns BACKWARD: Bend it) -> north
##   walkway -> floating clock-face stepping stones (one pendulum) -> east ledge
##   -> Gear C (backward again) -> the landing with the time puzzle.
## Time puzzle: set the three big clocks to 6:00 (hold E on each). Solving it
## raises floating planks up to the door at the top (-> the boss, Phase 2b).
## Falling more than a few meters = falling asleep (back to the last checkpoint).
## This is a platforming area, so every Mote line here is ambient (never blocks
## movement): see the safety rule in cutscene.gd.

## How far you can drop before it counts as falling asleep.
const MAX_FALL := 5.0
const CLOCKS_SOLVED := "1-3:clocks_solved"

@onready var player: CharacterBody3D = $Player
@onready var gear_b: Node3D = $Gears/GearB
@onready var gear_c: Node3D = $Gears/GearC
@onready var clocks: Array[Node] = $TimePuzzle/Clocks.get_children()
@onready var planks: Array[Node] = $TimePuzzle/Planks.get_children()
@onready var exit_hint: HintMarker = $Hints/Exit
@onready var gear_hint: HintMarker = $Hints/Gear

## Where each plank ends up once the puzzle is solved.
var _plank_targets: Array[Vector3] = []


func _ready() -> void:
	player.max_fall_height = MAX_FALL
	GameState.set_objective("Climb the clock tower")
	for gear in [gear_b, gear_c]:
		gear.reversed.connect(_on_gear_reversed)
	for clock in clocks:
		clock.settled.connect(_on_clock_settled)
	$Triggers/GearB.triggered.connect(_on_backward_gear_reached.bind(gear_b))
	$Triggers/GearC.triggered.connect(_on_backward_gear_reached.bind(gear_c))
	$Triggers/Puzzle.triggered.connect(_on_puzzle_reached)
	if GameState.has_flag(CLOCKS_SOLVED):
		# A freshly loaded scene already has its planks at their final positions.
		_lock_clocks_and_show_exit()
		return
	_hide_planks()
	await Cutscene.wait(self, 1.0)
	DialogueManager.start("ch1_tower_enter", false)


# --- Gears ------------------------------------------------------------------

func _on_backward_gear_reached(_player: Node3D, gear: Node3D) -> void:
	if not gear.is_backward():
		return
	gear_hint.global_position = gear.global_position
	gear_hint.active = true
	GameState.set_objective("Reverse the gear (hold E on it)")
	DialogueManager.start("ch1_gear_backward", false)


func _on_gear_reversed() -> void:
	gear_hint.active = false
	GameState.set_objective("Climb to the top of the tower" if GameState.has_flag(CLOCKS_SOLVED) else "Climb the clock tower")
	DialogueManager.start("ch1_gear_fixed", false)


# --- Time puzzle -------------------------------------------------------------

## The trigger covers the whole landing, including the top of Gear C's ride, so
## the player may still be on a moving platform here. (This used to be blocking
## dialogue, which froze the player on the gear.)
func _on_puzzle_reached(_player: Node3D) -> void:
	if GameState.has_flag(CLOCKS_SOLVED):
		return
	GameState.set_objective("Set all three clocks to six (hold E on a clock)")
	DialogueManager.start("ch1_time_puzzle", false)


func _on_clock_settled(_hour: int) -> void:
	for clock in clocks:
		if not clock.is_at_target():
			return
	_solve_puzzle()


func _solve_puzzle() -> void:
	if GameState.has_flag(CLOCKS_SOLVED):
		return
	GameState.set_flag(CLOCKS_SOLVED)
	_lock_clocks_and_show_exit()
	AudioManager.play_sound("door")
	DialogueManager.start("ch1_time_puzzle_solved", false)
	_raise_planks()


func _lock_clocks_and_show_exit() -> void:
	# Keep the Bend nodes so the aim ray can clear their prompt and highlight.
	for clock in clocks:
		clock.shown_time = clock.target_hour
		var spin: Bendable = clock.get_node("Spin")
		spin.enabled = false
	GameState.set_objective("Climb to the top of the tower")
	exit_hint.active = true


## The planks wait out of sight below their final spots until the puzzle is solved.
func _hide_planks() -> void:
	for plank in planks:
		_plank_targets.append(plank.position)
		plank.position.y -= 6.0
		plank.visible = false
		plank.collision_layer = 0


func _raise_planks() -> void:
	for i in planks.size():
		var plank: StaticBody3D = planks[i]
		plank.visible = true
		var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_interval(i * 0.25)
		tween.tween_property(plank, "position", _plank_targets[i], 1.2)
		# Solid only once it has arrived, so it can't shove the player on the way up.
		tween.tween_callback(func(): plank.collision_layer = 1)
