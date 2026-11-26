extends Node3D
## Area 3-1: The Living Room. Introduces Air and exploration (Story Bible).
##
## Story flow:
##   1. Opening cutscene: Ren floats in deep water above Grandma's house (two
##      stories, a blue door, warm yellow windows, a lullaby drifting up).
##      Ren can breathe out here "for now": Air doesn't drain yet.
##   2. Swim down to the blue door. It opens by itself.
##   3. Inside, the water is heavier: Air drains (about 33 s of breath). Warm
##      Memory bubbles (glowing orbs) give it back, and most of them play a
##      short memory (Mara and the bike, the pillow fort, Grandma cooking).
##   4. COMFORT ZONES: the old couch and the nest of blankets. Resting there
##      refills Air completely, but slowly fills Drowsiness, and a soft current
##      draws Ren in. Stay too long and Ren falls asleep deeper.
##   5. The stairs up are jammed with floating furniture: Bend it out of the
##      way (hold E), then swim up the stairwell (-> 3-2).
## Optional: Memory Fragment #5 (the family photo on the mantle) and two dream
## errors (the dry fishbowl by the couch, the candle burning on the mantle).
## There are no enemies, and the water is still (player.calm_water), so story
## beats may lock movement while Ren floats (see Cutscene.wait_until_safe).

## Air drained per second inside the house (Air is 100: about 33 s of breath).
const AIR_DRAIN := 3.0
## Seconds inside before Mote's arrow points at the stairs.
const STAIRS_HINT_SECONDS := 20.0
## Seconds between two plays of the lullaby from inside the house.
const LULLABY_EVERY := 14.0
## Mote's paper is a little soft already (it gets worse the deeper Ren goes).
const MOTE_SOGGY := 0.15

var inside := false
var jam_cleared := false

var _inside_time := 0.0
var _lullaby_left := 3.0
var _said: Dictionary = {}

@onready var player: CharacterBody3D = $Player
@onready var front_door: Node3D = $House/FrontDoor
@onready var stair_bend: Bendable = $StairJam/Bend
@onready var comfort_zones: Array[Node] = $ComfortZones.get_children()
@onready var checkpoint_door: Node3D = $CheckpointDoor
@onready var checkpoint_stairs: Node3D = $CheckpointStairs
@onready var door_hint: HintMarker = $Hints/Door
@onready var stairs_hint: HintMarker = $Hints/Stairs
@onready var exit_hint: HintMarker = $Hints/Exit
@onready var lullaby_spot: Node3D = $House/LullabySpot


func _ready() -> void:
	player.calm_water = true
	# Out here Ren can breathe, for now.
	player.air.drain_rate = 0.0
	player.mote.set_soggy(MOTE_SOGGY)
	GameState.mote_hud_strength = 1.0
	$Triggers/DoorApproach.triggered.connect(func(_p): _open_front_door())
	$Triggers/Inside.triggered.connect(func(_p): _go_inside())
	$Triggers/Stairs.triggered.connect(func(_p): _reach_stairs())
	stair_bend.bent.connect(_on_jam_bent)
	for zone in comfort_zones:
		zone.rested_first_time.connect(_say_once.bind("comfort", "ch3_comfort_first"))
		zone.getting_drowsy.connect(func(): DialogueManager.start("ch3_comfort_drowsy", false))
	player.air.changed.connect(_on_air_changed)
	var start := GameState.debug_boss_start
	GameState.debug_boss_start = 0
	await get_tree().physics_frame
	if start >= 1:
		# Debug: start inside (1) or at the stairs (2), the opening already seen.
		GameState.set_flag("3-1:opening")
		_open_front_door(true)
		var spot: Node3D = checkpoint_door if start == 1 else checkpoint_stairs
		player.global_position = spot.global_position
		player.rotation.y = spot.global_rotation.y
		GameState.set_checkpoint(spot.global_position, spot.global_rotation.y)
		_go_inside()
		if start == 2:
			_reach_stairs()
		return
	if GameState.has_flag("3-1:opening") or GameState.debug_skip_cutscenes:
		_after_opening()
	else:
		_opening()


func _process(delta: float) -> void:
	# The lullaby drifts up from somewhere inside, now and then.
	_lullaby_left -= delta
	if _lullaby_left <= 0.0:
		_lullaby_left = LULLABY_EVERY
		AudioManager.play_sound_at("lullaby", lullaby_spot.global_position, -4.0)
	if inside and not jam_cleared:
		_inside_time += delta
		if _inside_time > STAIRS_HINT_SECONDS:
			stairs_hint.active = true


# --- Opening ------------------------------------------------------------------

func _opening() -> void:
	await Cutscene.wait_until_safe(player)
	Cutscene.begin(player)
	await Cutscene.wait(self, 0.8)
	# Below: a small two-story house with a blue door, its windows warm and yellow.
	await Cutscene.look_at(player, front_door.global_position + Vector3.UP * 1.0, 2.5)
	AudioManager.play_sound_at("lullaby", lullaby_spot.global_position, -2.0)
	_lullaby_left = LULLABY_EVERY
	await Cutscene.wait(self, 1.5)
	await Cutscene.say("ch3_opening")
	await Cutscene.wait(self, 0.5)
	Cutscene.end(player)
	_after_opening()


func _after_opening() -> void:
	GameState.set_flag("3-1:opening")
	if inside:
		return
	GameState.set_objective("Swim down to the blue door  (look where you want to go, W to swim)")
	door_hint.active = true
	DialogueManager.start("ch3_swim_down", false)


## Ren swims down to the door. It opens by itself.
func _open_front_door(instantly: bool = false) -> void:
	if front_door.is_open:
		return
	front_door.open(0.0 if instantly else 1.6)
	door_hint.active = false


# --- Inside ----------------------------------------------------------------------

func _go_inside() -> void:
	if inside:
		return
	inside = true
	GameState.set_flag("3-1:inside")
	_open_front_door(true)
	door_hint.active = false
	# The water is heavier in here: now the breath runs out.
	player.air.drain_rate = AIR_DRAIN
	GameState.set_checkpoint(checkpoint_door.global_position, checkpoint_door.global_rotation.y)
	GameState.set_objective("Find the way upstairs. Breathe from the Warm Memories (the glowing orbs)")
	_say_once("inside", "ch3_inside")


func _reach_stairs() -> void:
	if jam_cleared:
		return
	stairs_hint.active = true
	GameState.set_objective("Bend the furniture jammed in the stairwell (hold E)")
	_say_once("jam", "ch3_jam")


func _on_jam_bent() -> void:
	jam_cleared = true
	GameState.set_flag("3-1:jam")
	stairs_hint.active = false
	exit_hint.active = true
	GameState.set_objective("Swim up the stairs")
	await Cutscene.wait(self, 1.5)
	_say_once("jam_cleared", "ch3_jam_cleared")


func _on_air_changed(value: float, max_value: float) -> void:
	if inside and value < max_value * 0.25:
		_say_once("air_low", "ch3_air_low")


## Mote's lines here are ambient (Ren keeps swimming), each said once.
func _say_once(key: String, conversation: String) -> void:
	if _said.has(key):
		return
	_said[key] = true
	DialogueManager.start(conversation, false)
