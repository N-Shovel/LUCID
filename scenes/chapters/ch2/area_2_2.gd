extends Node3D
## Area 2-2: The Silent Classroom. Introduces the Echoes: faceless students who
## only move while Ren isn't looking at them (see scenes/enemies/echo.gd).
##
## Story flow:
##   1. Ren steps in and the door slams shut behind them. Twenty students sit
##      perfectly still. They have no faces. (A short cutscene while they're
##      still asleep, so it's safe.) Entering the aisles wakes the class.
##   2. Get the key from the teacher's desk at the front. Tools:
##      - Keep your eyes on them; walk backward; turn quickly.
##      - Dawnbreak (Q) stuns every Echo in view for a few seconds: the mad dash.
##      - Stealth route (optional): Bend the pile of spare desks (hold E) into a
##        wall down the west side of the room, then sneak along the wall.
##   3. The chalkboard: "WHAT ARE YOU AFRAID OF?" Every time Ren looks away, a
##      new answer appears. Once all four are up, Mote asks who "her" is.
##   4. With the key, unlock the side door by the entrance (-> 2-3).
## Optional: Memory Fragment #4 (the phone) on the one empty desk in the middle,
## and a dream error (the calendar on the east wall).
## Echoes are everywhere once awake, so every Mote line after the intro is
## ambient (the safety rule in cutscene.gd).

## Seconds after the Echoes wake before Mote suggests Dawnbreak anyway.
const DAWNBREAK_HINT_SECONDS := 25.0
## Seconds after the Echoes wake before Mote points out the spare desks.
const DESK_HINT_SECONDS := 8.0
## BendRearrange: the pieces take this long to land (0.8 s + a small stagger each).
const WALL_SETTLE_SECONDS := 2.0

var has_key := false
var echoes_awake := false

var _awake_time := 0.0
var _said: Dictionary = {}

@onready var player: CharacterBody3D = $Player
@onready var navigation: NavigationRegion3D = $NavigationRegion3D
@onready var echoes: Array[Node] = $Echoes.get_children()
@onready var entry_door: Node3D = $EntryDoor
@onready var exit_door: Node3D = $ExitDoor
@onready var key: Node3D = $Key
@onready var chalkboard: Node3D = $Chalkboard
@onready var desk_bend: Bendable = $NavigationRegion3D/DeskPile/Bend
@onready var key_hint: HintMarker = $Hints/Key
@onready var exit_hint: HintMarker = $Hints/Exit


func _ready() -> void:
	set_physics_process(false)
	NavBaker.bake(navigation)
	key.taken.connect(_on_key_taken)
	chalkboard.finished.connect(func(): DialogueManager.start("ch2_chalkboard", false))
	desk_bend.bent.connect(_on_desks_bent)
	exit_door.open_attempted.connect(_on_exit_door_tried)
	player.respawned.connect(_on_player_respawned)
	for echo in echoes:
		echo.started_moving.connect(_on_first_echo_moved, CONNECT_ONE_SHOT)
	var start := GameState.debug_boss_start
	GameState.debug_boss_start = 0
	await get_tree().physics_frame
	if start == 1:
		# Debug: key already in hand at the same safe entrance.
		key.queue_free()
		_slam_door()
		_after_intro()
		_on_key_taken()
	elif GameState.has_flag("2-2:intro") or GameState.debug_skip_cutscenes:
		_slam_door()
		_after_intro()
	else:
		_intro()


func _process(delta: float) -> void:
	if not echoes_awake:
		return
	_awake_time += delta
	# Mote's tips, each once, never talking over another line.
	if _awake_time > DESK_HINT_SECONDS and not desk_bend.used and not has_key:
		_say_once("desks", "ch2_desk_hint")
	var drowsy: bool = player.drowsiness.value > GameState.drowsiness_floor + 5.0
	if GameState.has_ability("dawnbreak") and (drowsy or _awake_time > DAWNBREAK_HINT_SECONDS):
		_say_once("dawnbreak", "ch2_dawnbreak_hint")


# --- Intro ------------------------------------------------------------------------

func _intro() -> void:
	# The Echoes are still asleep (not threatening), so this is safe ground.
	await Cutscene.wait_until_safe(player)
	Cutscene.begin(player)
	await Cutscene.wait(self, 0.6)
	_slam_door()
	await Cutscene.wait(self, 0.8)
	# Twenty students, sitting perfectly still.
	await Cutscene.look_at(player, Vector3(-1.5, 1.2, -9), 1.6)
	await Cutscene.wait(self, 1.2)
	await Cutscene.look_at(player, Vector3(3.0, 1.1, -6), 1.4)
	await Cutscene.wait(self, 0.8)
	await Cutscene.say("ch2_classroom_intro")
	await Cutscene.look_at(player, key.global_position, 1.2)
	await Cutscene.wait(self, 0.6)
	await Cutscene.look_at(player, player.global_position + Vector3(0, 1.6, -10), 0.8)
	Cutscene.end(player)
	_after_intro()


## The door Ren came through slams shut and won't open again.
func _slam_door() -> void:
	entry_door.close(0.15)
	entry_door.locked = true
	AudioManager.play_sound_at("slam", entry_door.global_position + Vector3.UP * 1.2)


func _after_intro() -> void:
	GameState.set_flag("2-2:intro")
	if not has_key:
		key_hint.active = true
	_prepare_entry()


func _prepare_entry() -> void:
	if not has_key:
		GameState.set_objective("Cross the yellow line when ready. Get the key from the teacher's desk")
	# A key held through the previous doorway or the fade mustn't walk Ren
	# over the line. A fresh movement press works immediately.
	for action in ["move_forward", "move_back", "move_left", "move_right"]:
		Input.action_release(action)
	set_physics_process(true)


func _physics_process(_delta: float) -> void:
	if not player.can_act():
		return
	if player.position.z >= $EntryLine.position.z:
		return
	set_physics_process(false)
	echoes_awake = true
	for echo in echoes:
		echo.set_active(true)
	if not has_key:
		GameState.set_objective("Get the key from the teacher's desk")


func _on_first_echo_moved() -> void:
	if _said.has("moved"):
		return
	_said["moved"] = true
	# Give Ren a moment to look back and see it.
	await Cutscene.wait(self, 1.2)
	DialogueManager.start("ch2_echo_moved", false)


# --- The desk wall (stealth route) -------------------------------------------------

func _on_desks_bent() -> void:
	DialogueManager.start("ch2_desk_wall", false)
	# Once the desks have landed, rebuild the Echoes' map: the wall blocks them.
	await Cutscene.wait(self, WALL_SETTLE_SECONDS)
	NavBaker.bake(navigation)


# --- The key and the way out -------------------------------------------------------

func _on_key_taken() -> void:
	has_key = true
	GameState.set_flag("2-2:key")
	key_hint.active = false
	exit_hint.active = true
	exit_door.locked = false
	GameState.set_objective("Unlock the side door by the entrance")
	DialogueManager.start("ch2_got_key", false)


func _on_exit_door_tried(_door: Node3D) -> void:
	if not has_key:
		_say_once("locked_exit", "ch2_door_slam")


## Falling asleep: back at the entrance, and the class is seated again.
## (The key stays in Ren's pocket.)
func _on_player_respawned() -> void:
	echoes_awake = false
	# The desk and Dawnbreak hints count again from waking up.
	_awake_time = 0.0
	for echo in echoes:
		echo.set_active(false)
		echo.reset()
	_prepare_entry()


func _say_once(key_name: String, conversation: String) -> void:
	if _said.has(key_name) or DialogueManager.is_active():
		return
	_said[key_name] = true
	DialogueManager.start(conversation, false)
