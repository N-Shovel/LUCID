extends Node3D
## Area 3-2: The Hallway of Doors. The emotional turning point (Story Bible).
##
## Story flow:
##   1. Top of the stairs: a long upstairs hallway with far too many doors
##      (Mote and Ren talk about it).
##   2. The memory doors open in order: MARA'S ROOM, then the KITCHEN, then the
##      PORCH. The other doors never open ("the house wants us to go in order").
##   3. Swimming into a memory room plays the memory: glowing figures fade in
##      (memory_figure.tscn) while Ren watches (a short cutscene).
##        Mara's room: Ren (10) brings Mara (16) a glass of milk.
##        Kitchen:     Ren (14) overhears the parents. The room goes cold.
##        Porch:       the argument (Ren 19), and a door slams.
##   4. Then Mote asks Ren to call out: an ECHO CALL (F) near the memory brings
##      back what was said AFTER Ren left (EchoMemory, pale blue figures).
##   5. After the porch: "She... I didn't know." Memory Fragment #6 (the
##      unopened letter) appears on the porch steps and the attic door at the
##      end of the hall opens (-> 3-3).
## The water is still (player.calm_water) and Air drains like inside 3-1, with
## Warm Memory bubbles in the hallway and in every room.

## Air drained per second (same as inside the house in 3-1).
const AIR_DRAIN := 3.0
## Mote's paper is getting softer.
const MOTE_SOGGY := 0.3
## The memory rooms, in the order the house opens them.
const ROOMS: Array[String] = ["mara", "kitchen", "porch"]
const MEMORY_CONVERSATION := {
	"mara": "ch3_memory_mara_room", "kitchen": "ch3_memory_kitchen", "porch": "ch3_memory_porch" }
## Mote's line once the memory has played (asks Ren to call out).
const LISTEN_LINE := { "mara": "ch3_listen", "kitchen": "ch3_kitchen_cold", "porch": "ch3_porch_after" }
## What Echo Call brings back.
const ECHO_CONVERSATION := {
	"mara": "ch3_echo_mara_room", "kitchen": "ch3_echo_kitchen", "porch": "ch3_echo_porch" }
const ROOM_NAME := { "mara": "Mara's room", "kitchen": "the kitchen", "porch": "the porch" }
## The kitchen's light when the room goes cold.
const COLD_LIGHT := Color(0.45, 0.6, 0.9)

## Rooms whose story is finished (memory seen and echo heard).
var done: Dictionary = {}
var _playing: Dictionary = {}
var _said: Dictionary = {}
var _warm_kitchen_color: Color
var _warm_kitchen_energy := 0.0
var _letter_layer := 0

@onready var player: CharacterBody3D = $Player
@onready var doors := { "mara": $Doors/Mara, "kitchen": $Doors/Kitchen, "porch": $Doors/Porch }
@onready var attic_door: Node3D = $Doors/Attic
@onready var rooms := { "mara": $Rooms/Mara, "kitchen": $Rooms/Kitchen, "porch": $Rooms/Porch }
@onready var letter: StaticBody3D = $Rooms/Porch/Letter
@onready var kitchen_light: OmniLight3D = $Rooms/Kitchen/Light
@onready var attic_hint: HintMarker = $Hints/Attic
@onready var letter_hint: HintMarker = $Hints/Letter


func _ready() -> void:
	player.calm_water = true
	player.air.drain_rate = AIR_DRAIN
	player.mote.set_soggy(MOTE_SOGGY)
	GameState.mote_hud_strength = 1.0
	_warm_kitchen_color = kitchen_light.light_color
	_warm_kitchen_energy = kitchen_light.light_energy
	for key in ROOMS:
		doors[key].entered.connect(func(_door): _on_room_entered(key))
		doors[key].open_attempted.connect(_on_door_tried)
		(rooms[key].get_node("Echo") as EchoMemory).heard.connect(_on_echo_heard.bind(key))
	attic_door.open_attempted.connect(_on_door_tried)
	attic_door.entered.connect(func(_door): GameState.set_flag("3-2:attic"))
	for door in $Doors/Other.get_children():
		door.open_attempted.connect(_on_door_tried)
	# The letter waits, hidden, until Ren has heard Mara on the steps.
	_letter_layer = letter.collision_layer
	_show_letter(false)
	player.air.changed.connect(_on_air_changed)

	var start := GameState.debug_boss_start
	GameState.debug_boss_start = 0
	await get_tree().physics_frame
	if start >= 1:
		# Debug: 1 = Mara's room done, 2 = the kitchen done too, 3 = all three done.
		GameState.set_flag("3-2:enter")
		for i in mini(start, ROOMS.size()):
			_mark_done(ROOMS[i], true)
		var spot: Node3D = $Checkpoints.get_child(mini(start, ROOMS.size()))
		player.global_position = spot.global_position
		player.rotation.y = spot.global_rotation.y
		GameState.set_checkpoint(spot.global_position, spot.global_rotation.y)
		return
	_point_to_next_door()
	if GameState.has_flag("3-2:enter") or GameState.debug_skip_cutscenes:
		GameState.set_flag("3-2:enter")
		return
	await Cutscene.wait_until_safe(player)
	Cutscene.begin(player)
	await Cutscene.look_at(player, attic_door.global_position + Vector3.UP * 1.2, 1.5)
	await Cutscene.say("ch3_hallway_enter")
	Cutscene.end(player)
	GameState.set_flag("3-2:enter")


# --- The memory rooms ---------------------------------------------------------------

func _on_room_entered(key: String) -> void:
	if done.has(key) or _playing.has(key):
		return
	_playing[key] = true
	(rooms[key].get_node("DoorHint") as HintMarker).active = false
	var memory := _figures(key, "Memory")
	if GameState.debug_skip_cutscenes:
		if key == "kitchen":
			_go_cold(0.0)
	else:
		await Cutscene.wait_until_safe(player)
		Cutscene.begin(player)
		AudioManager.play_sound("memory")
		await Cutscene.look_at(player, rooms[key].get_node("Focus").global_position, 1.2)
		for figure in memory:
			figure.fade_to(1.0, 1.4)
		await Cutscene.wait(self, 1.6)
		await Cutscene.say(MEMORY_CONVERSATION[key])
		if key == "kitchen":
			# The room goes cold and the water darkens.
			_go_cold(2.5)
			await Cutscene.wait(self, 2.0)
		elif key == "porch":
			AudioManager.play_sound_at("slam", rooms[key].get_node("Focus").global_position, 3.0)
			await Cutscene.wait(self, 0.6)
		# Ren left the room here: the memory stops (the figures dim, but stay).
		AudioManager.play_sound("memory_end")
		for figure in memory:
			figure.fade_to(0.25, 1.2)
		await Cutscene.wait(self, 1.2)
		Cutscene.end(player)
	GameState.set_flag("3-2:%s_memory" % key)
	# "Call out, Ren. Listen to what happened after you left."
	(rooms[key].get_node("Echo") as EchoMemory).listening = true
	(rooms[key].get_node("EchoHint") as HintMarker).active = true
	GameState.set_objective("Call out with Echo Call [F] to hear what happened after Ren left")
	_ambient(LISTEN_LINE[key])


## Echo Call reached the memory: what was said after Ren left comes back.
func _on_echo_heard(key: String) -> void:
	(rooms[key].get_node("EchoHint") as HintMarker).active = false
	for figure in _figures(key, "Memory"):
		figure.fade_to(0.0, 1.0)
	var after := _figures(key, "After")
	for figure in after:
		figure.fade_to(0.9, 1.5)
	if key == "porch":
		AudioManager.play_sound_at("sob", rooms[key].get_node("Echo").global_position, 2.0)
	await _ambient(ECHO_CONVERSATION[key])
	await _ambient_done()
	if key == "kitchen":
		_warm_up(3.0)
	await Cutscene.wait(self, 1.0)
	for figure in after:
		figure.fade_to(0.0, 2.5)
	_mark_done(key, false)
	if key == "porch":
		await _didnt_know()


## The room's story is over: open the next door (or the attic and the letter).
## `quiet` = no lines (debug starts).
func _mark_done(key: String, quiet: bool) -> void:
	done[key] = true
	GameState.set_flag("3-2:%s" % key)
	var index := ROOMS.find(key)
	var checkpoint: Node3D = $Checkpoints.get_child(index + 1)
	if not quiet:
		GameState.set_checkpoint(checkpoint.global_position, checkpoint.global_rotation.y)
	if quiet:
		doors[key].locked = false
		doors[key].open(0.0)
	if index + 1 < ROOMS.size():
		var next: Node3D = doors[ROOMS[index + 1]]
		next.locked = false
		next.open(0.0 if quiet else 1.5)
		_point_to_next_door()
	elif quiet:
		_show_letter(true)
		_open_attic(true)


func _didnt_know() -> void:
	if not GameState.debug_skip_cutscenes:
		await Cutscene.wait_until_safe(player)
		Cutscene.begin(player)
		await Cutscene.look_at(player, rooms["porch"].get_node("Echo").global_position, 1.2)
		await Cutscene.say("ch3_didnt_know")
		Cutscene.end(player)
	GameState.set_flag("3-2:didnt_know")
	_show_letter(true)
	_open_attic(false)
	await _ambient("ch3_letter")
	await _ambient_done()
	await _ambient("ch3_attic_open")


func _open_attic(instantly: bool) -> void:
	attic_door.locked = false
	attic_door.open(0.0 if instantly else 1.5)
	attic_hint.active = true
	GameState.set_objective("Go up to the attic (the door at the end of the hall)")


func _show_letter(shown: bool) -> void:
	if not is_instance_valid(letter):
		return  # already collected
	letter.visible = shown
	letter.collision_layer = _letter_layer if shown else 0
	letter.interactable.enabled = shown
	letter_hint.active = shown


## The hint arrow points at the next memory door; the objective names it.
func _point_to_next_door() -> void:
	for key in ROOMS:
		(rooms[key].get_node("DoorHint") as HintMarker).active = false
	for key in ROOMS:
		if not done.has(key):
			(rooms[key].get_node("DoorHint") as HintMarker).active = true
			GameState.set_objective("Swim into %s" % ROOM_NAME[key])
			return


func _on_door_tried(door: Node3D) -> void:
	if door.locked:
		_say_once("not_yet", "ch3_door_not_yet")


# --- The cold kitchen --------------------------------------------------------------

func _go_cold(seconds: float) -> void:
	AudioManager.play_sound("cold")
	for figure in _figures("kitchen", "Memory"):
		figure.set_tint(figure.COLD, seconds)
	_tween_light(COLD_LIGHT, _warm_kitchen_energy * 0.45, seconds)


func _warm_up(seconds: float) -> void:
	_tween_light(_warm_kitchen_color, _warm_kitchen_energy, seconds)


func _tween_light(light_color: Color, energy: float, seconds: float) -> void:
	if seconds <= 0.0:
		kitchen_light.light_color = light_color
		kitchen_light.light_energy = energy
		return
	var tween := create_tween().set_parallel()
	tween.tween_property(kitchen_light, "light_color", light_color, seconds)
	tween.tween_property(kitchen_light, "light_energy", energy, seconds)


# --- Helpers -------------------------------------------------------------------------

func _figures(key: String, group_name: String) -> Array[Node]:
	return rooms[key].get_node(group_name).get_children()


## Start an ambient (non-blocking) line, first letting any line already playing finish.
func _ambient(conversation: String) -> void:
	await _ambient_done()
	DialogueManager.start(conversation, false)


func _ambient_done() -> void:
	while DialogueManager.is_active():
		await DialogueManager.dialogue_finished


func _on_air_changed(value: float, max_value: float) -> void:
	# Not over another line (an echo memory plays only once); it comes later if Air stays low.
	if value < max_value * 0.25 and not DialogueManager.is_active():
		_say_once("air_low", "ch3_air_low")


func _say_once(key: String, conversation: String) -> void:
	if _said.has(key):
		return
	_said[key] = true
	DialogueManager.start(conversation, false)
