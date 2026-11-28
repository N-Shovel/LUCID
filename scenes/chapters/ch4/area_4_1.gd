extends Node3D
## Area 4-1: The Collapsing Descent. A fast, intense level that remixes every
## past chapter (Story Bible). Ren goes DOWN an upside-down tower hanging in a
## starry void, and every floor is an earlier layer falling apart.
##
## Story flow:
##   0. Opening cutscene at the "top" of the tower: Ren looks down into the
##      galaxy (far below, the faint light of the Throne). "Okay. Down it is."
##      The first step makes the tower shudder; pieces break off; the
##      Somnarch's voice: "...Come down, Ren. Let's talk."
##      The middle of the floor has caved in: drop through it.
##   1. FLOOR OF DUSK (Ch. 1): a pitch-black street full of Drowsers. Dead
##      lanterns line it. Dawnbreak (Q) lights every one in reach, but the dark
##      puts them out again after a few seconds, so Ren hurries from light to
##      light. The cracked end of the street drops Ren to...
##   2. FLOOR OF LOOPS (Ch. 2): a hallway that loops AND collapses. Each loop one
##      thing is different (an ajar door / a wrong room number / a slice whose
##      light is out): go through that door, before the time runs out and the
##      floor falls away. Wrong turns wake more Echoes. Three loops, then the
##      floor gives way under Ren...
##   3. FLOOR OF WATER (Ch. 3): Ren lands in a small room and the water rises.
##      Less air, rarer Warm Memories, and the memories are Ren's OWN good
##      moments ("These are... mine. Good things I did."). Memory Fragment #7
##      (Mara's voicemail) is in a side alcove. The exit at the bottom leads to
##      the Hall of Masks (4-2).
## Mote is gone (it dissolved at the end of Ch. 3): no hint arrow, no enemy
## warnings; Ren talks to themself instead.
## Falling into the void anywhere = falling asleep deeper (back to the floor's
## last checkpoint).

enum Floor { TOP, DUSK, LOOPS, WATER }
## The three things that can be different in a loop (one per loop, in order).
enum Change { AJAR_DOOR, WRONG_NUMBER, DARK_SLICE }

## Each loop's time limit before the floor falls away (seconds).
const LOOP_SECONDS := 45.0
## When the floor starts cracking audibly (seconds left).
const CRACK_WARNING_SECONDS := 15.0
const LOOP_COUNT := 3
## Which slice (0..4, from the start) holds the different door in loops 1-3.
const LOOP_SLICES := [1, 4, 2]
const LOOP_CHANGES := [Change.AJAR_DOOR, Change.WRONG_NUMBER, Change.DARK_SLICE]
## Echoes awake in loop 1; each later loop and each wrong turn wakes one more.
const FIRST_ECHOES := 2
## Air drained per second on the Floor of Water (100 = 20 s of breath).
const WATER_AIR_DRAIN := 5.0
## How far the water rises when Ren lands there (meters) and how fast.
const WATER_RISE := 6.0
const WATER_RISE_SECONDS := 7.0

var current_floor := Floor.TOP
## 0..2 while on the Floor of Loops (3 = done).
var loop := 0
var loop_time_left := LOOP_SECONDS
var wrong_turns := 0
var awake_echoes := 0
var water_risen := false

var _moving := false
var _blinking := false
var _cracked_warning := false
var _crack_debris_left := 0.0
var _said: Dictionary = {}
var _lantern_was_lit := false

@onready var player: CharacterBody3D = $Player
@onready var world_environment: WorldEnvironment = $WorldEnvironment
@onready var navigation: NavigationRegion3D = $NavigationRegion3D
@onready var throne: Node3D = $Throne
@onready var lanterns: Array[Node] = $Lanterns.get_children()
@onready var drowsers: Array[Node] = $Drowsers.get_children()
@onready var slices: Array[Node] = $NavigationRegion3D/Hallway.get_children()
@onready var echoes: Array[Node] = $Echoes.get_children()
@onready var water: Area3D = $Water
@onready var bubbles: Array[Node] = [$Bubble1, $Bubble2, $Bubble3]
@onready var markers := {Floor.DUSK: $Markers/Dusk, Floor.LOOPS: $Markers/Loops, Floor.WATER: $Markers/Water}
@onready var _water_start_y: float = water.position.y


func _ready() -> void:
	# The fog and light change per floor: work on a private copy.
	world_environment.environment = world_environment.environment.duplicate(true)
	NavBaker.bake(navigation)
	# Mote dissolved at the end of Chapter 3. Ren is on their own now.
	player.mote.hide_instantly()
	GameState.mote_hud_strength = 0.0
	player.air.drain_rate = 0.0
	player.respawned.connect(_on_respawned)
	$Triggers/Drop.triggered.connect(func(_p): _fall_to(Floor.DUSK))
	$Triggers/DuskEnd.triggered.connect(func(_p): _fall_to(Floor.LOOPS))
	$Triggers/LoopSouth.triggered.connect(func(_p): _on_loop_end())
	$Triggers/LoopNorth.triggered.connect(func(_p): _on_loop_end())
	for slice in slices:
		slice.door.entered.connect(_on_door_entered)
	for lantern in lanterns:
		lantern.lit_changed.connect(_on_lantern_lit_changed)
	for echo in echoes:
		echo.set_active(false)
	for bubble in bubbles:
		bubble.body_entered.connect(_on_bubble_popped.bind(bubble), CONNECT_DEFERRED)
	var start := GameState.debug_boss_start
	GameState.debug_boss_start = 0
	_set_mood(Floor.TOP, 0.0)
	await get_tree().physics_frame
	if start >= 1:
		# Debug: 1 = Floor of Dusk, 2 = Floor of Loops, 3 = Floor of Water.
		GameState.set_flag("4-1:opening")
		_arrive(start as Floor)
		return
	if GameState.has_flag("4-1:opening") or GameState.debug_skip_cutscenes:
		_after_opening()
	else:
		_opening()


func _process(delta: float) -> void:
	if current_floor == Floor.LOOPS:
		_update_loop_timer(delta)


# --- Opening (the top of the tower) -------------------------------------------

func _opening() -> void:
	await Cutscene.wait_until_safe(player)
	Cutscene.begin(player)
	await Cutscene.wait(self, 0.8)
	# Over the edge: the tower hangs down into an endless galaxy. Far below,
	# a faint soft light.
	await Cutscene.look_at(player, throne.global_position, 2.6)
	await Cutscene.wait(self, 1.4)
	await Cutscene.say("ch4_opening_ren")
	await Cutscene.look_at(player, player.global_position + Vector3(0, 1.0, -6), 1.2)
	# The first step... and the whole tower shudders.
	var step := create_tween()
	step.tween_property(player, "global_position", player.global_position + Vector3(0, 0, -0.8), 0.5)
	await step.finished
	_shudder(1.4)
	await Cutscene.wait(self, 1.6)
	await Cutscene.say("ch4_opening_somnarch")
	await Cutscene.look_level(player, 0.6)
	Cutscene.end(player)
	_after_opening()


func _after_opening() -> void:
	GameState.set_flag("4-1:opening")
	GameState.set_objective("Go down: drop through the broken middle of the floor")
	await Cutscene.wait(self, 0.6)
	_say_once("way_down", "ch4_way_down")


## The tower shudders: a rumble, a shake of the view, pieces breaking off the
## rim and falling into the stars.
func _shudder(seconds: float) -> void:
	AudioManager.play_sound("rumble")
	CollapseDebris.burst($Debris, player.global_position + Vector3(0, 0, -6), 14, 6.0)
	var head: Node3D = player.head
	var start := head.position
	var tween := create_tween()
	for i in int(seconds / 0.05):
		tween.tween_property(head, "position", start + Vector3(randf_range(-0.04, 0.04), randf_range(-0.03, 0.03), 0), 0.05)
	tween.tween_property(head, "position", start, 0.05)


# --- Moving between floors ----------------------------------------------------

## The floor gives way: a rumble, the screen goes black as Ren falls, and Ren
## lands on the next floor down.
func _fall_to(next: Floor) -> void:
	if _moving or next <= current_floor:
		return
	_moving = true
	AudioManager.play_sound("crumble")
	CollapseDebris.burst($Debris, player.global_position, 10, 3.0)
	player.set_cutscene_mode(true)
	await player.hud.fade_to(1.0, 0.7).finished
	_arrive(next)
	await Cutscene.wait(self, 0.4)
	AudioManager.play_sound("thud")
	player.hud.fade_to(0.0, 0.8)
	player.set_cutscene_mode(false)
	_moving = false
	_on_floor_started(next)


## Put Ren on a floor (no fades) and set it up. Also used by the debug starts.
func _arrive(next: Floor) -> void:
	_leave_floor(current_floor)
	current_floor = next
	var marker: Node3D = markers[next]
	player.global_position = marker.global_position
	player._fall_start_y = marker.global_position.y
	player.rotation.y = marker.global_rotation.y
	player.head.rotation.x = 0.0
	player.velocity = Vector3.ZERO
	GameState.set_checkpoint(marker.global_position, marker.global_rotation.y)
	_set_mood(next, 0.0)
	match next:
		Floor.DUSK:
			GameState.set_flag("4-1:dusk")
			GameState.set_objective("Cross the dark street. Light the dead lanterns with Dawnbreak (Q)")
		Floor.LOOPS:
			GameState.set_flag("4-1:loops")
			_start_loops()
		Floor.WATER:
			GameState.set_flag("4-1:water")
			GameState.set_objective("Swim down to the light at the bottom")
			player.air.drain_rate = WATER_AIR_DRAIN
			_rise_water(_moving)
	if not _moving:
		_on_floor_started(next)


## Ren's first lines on a floor (after the landing fade).
func _on_floor_started(started: Floor) -> void:
	match started:
		Floor.DUSK:
			_say_once("dusk", "ch4_dusk_enter")
		Floor.LOOPS:
			_say_once("loops", "ch4_loops_enter")
		Floor.WATER:
			_say_once("water", "ch4_water_enter")


func _leave_floor(old: Floor) -> void:
	if old == Floor.LOOPS:
		for echo in echoes:
			echo.set_active(false)
	if old == Floor.DUSK:
		# Not "they're going out" while Ren drops away: these are put out on purpose.
		_lantern_was_lit = false
		for lantern in lanterns:
			lantern.put_out()


## Each floor has its own darkness and fog.
func _set_mood(mood: Floor, seconds: float) -> void:
	var environment := world_environment.environment
	var settings := {
		Floor.TOP: [0.45, Color(0.05, 0.04, 0.1), 160.0],
		Floor.DUSK: [0.03, Color(0.06, 0.03, 0.09), 40.0],
		Floor.LOOPS: [0.2, Color(0.04, 0.05, 0.06), 30.0],
		Floor.WATER: [0.3, Color(0.03, 0.09, 0.14), 22.0],
	}
	var values: Array = settings[mood]
	var tween := create_tween().set_parallel()
	var duration := maxf(seconds, 0.001)
	tween.tween_property(environment, "ambient_light_energy", values[0], duration)
	tween.tween_property(environment, "fog_light_color", values[1], duration)
	tween.tween_property(environment, "fog_depth_end", values[2], duration)
	$Moon.visible = mood == Floor.TOP


# --- Floor of Dusk ------------------------------------------------------------

func _on_lantern_lit_changed(on: bool) -> void:
	if on:
		_lantern_was_lit = true
	elif _lantern_was_lit and current_floor == Floor.DUSK:
		_say_once("fading", "ch4_dusk_fading")


# --- Floor of Loops -----------------------------------------------------------

func _start_loops() -> void:
	loop = 0
	wrong_turns = 0
	awake_echoes = FIRST_ECHOES
	_apply_loop()


## Set the hallway up for the current loop: only its one change, a full timer,
## the Echoes back in place (the right number of them awake).
func _apply_loop() -> void:
	loop_time_left = LOOP_SECONDS
	_cracked_warning = false
	for i in slices.size():
		var slice: Node3D = slices[i]
		slice.door.close(0.0)
		slice.door.label = "4-%s" % "ABCDE"[i]
		slice.set_process(true)
	if loop < LOOP_COUNT:
		var slice: Node3D = slices[LOOP_SLICES[loop]]
		match LOOP_CHANGES[loop]:
			Change.AJAR_DOOR:
				slice.door.set_ajar(true)
			Change.WRONG_NUMBER:
				slice.door.label = "4-?"
			Change.DARK_SLICE:
				# Its light is out: stop its flicker code (only _process, so the
				# door and its trigger keep working), then switch it and the
				# ceiling panel off.
				slice.set_process(false)
				slice.light.light_energy = 0.0
				slice._panel_material.emission_energy_multiplier = 0.0
		for i in slices.size():
			slices[i].flicker_now(0.6)
	for i in echoes.size():
		var echo: Node = echoes[i]
		echo.reset()
		echo.set_active(i < awake_echoes)
	_update_loop_objective()


func _update_loop_objective() -> void:
	if current_floor != Floor.LOOPS or loop >= LOOP_COUNT:
		return
	GameState.set_objective("Loop %d of %d: go through the door where something is different  (%d s)" \
		% [loop + 1, LOOP_COUNT, ceili(loop_time_left)])


func _update_loop_timer(delta: float) -> void:
	if loop >= LOOP_COUNT or _blinking or player.is_movement_locked() or not player.eyes_open():
		return
	var before := ceili(loop_time_left)
	loop_time_left -= delta
	if ceili(loop_time_left) != before:
		_update_loop_objective()
	if loop_time_left <= CRACK_WARNING_SECONDS:
		if not _cracked_warning:
			_cracked_warning = true
			AudioManager.play_sound("rumble")
			DialogueManager.start("ch4_loops_cracking", false)
		# Bits of ceiling and floor keep breaking off.
		_crack_debris_left -= delta
		if _crack_debris_left <= 0.0:
			_crack_debris_left = 2.0
			CollapseDebris.burst($Debris, player.global_position + Vector3(0, 2.5, -3), 4, 1.5, Color(0.6, 0.6, 0.55), 6.0)
	if loop_time_left <= 0.0:
		# Too slow: the floor falls away under Ren (the loop starts over).
		AudioManager.play_sound("crumble")
		loop_time_left = LOOP_SECONDS
		player.fall_asleep()


func _on_door_entered(door: Node3D) -> void:
	if _blinking or current_floor != Floor.LOOPS or loop >= LOOP_COUNT:
		return
	if door == slices[LOOP_SLICES[loop]].door:
		loop += 1
		GameState.set_flag("4-1:loop%d" % loop)
		if loop >= LOOP_COUNT:
			# The last right door: the floor gives way for good.
			_fall_to(Floor.WATER)
			return
		awake_echoes = mini(awake_echoes + 1, echoes.size())
		await _blink(_apply_loop)
		DialogueManager.start("ch4_loops_next", false)
	else:
		_wrong_turn()


## Walked into one of the black veils at the ends of the hallway.
func _on_loop_end() -> void:
	if current_floor == Floor.LOOPS and not _blinking and loop < LOOP_COUNT:
		_wrong_turn()


## Back to the start of the loop (the timer keeps running), one more Echo awake.
func _wrong_turn() -> void:
	wrong_turns += 1
	awake_echoes = mini(awake_echoes + 1, echoes.size())
	var keep_time := loop_time_left
	await _blink(func():
		_apply_loop()
		loop_time_left = keep_time
		_update_loop_objective())
	DialogueManager.start("ch4_loops_wrong", false)


## A quick fade to black, back to the start of the hallway, and in again.
func _blink(while_dark: Callable) -> void:
	_blinking = true
	await player.hud.fade_to(1.0, 0.15).finished
	var marker: Node3D = markers[Floor.LOOPS]
	player.global_position = marker.global_position
	player._fall_start_y = marker.global_position.y
	player.rotation.y = marker.global_rotation.y
	player.head.rotation.x = 0.0
	player.velocity = Vector3.ZERO
	while_dark.call()
	await Cutscene.wait(self, 0.2)
	player.hud.fade_to(0.0, 0.4)
	_blinking = false


# --- Floor of Water -----------------------------------------------------------

## The water rises and fills the landing room (instantly for debug starts).
func _rise_water(animated: bool) -> void:
	if water_risen:
		return
	water_risen = true
	if not animated:
		water.position.y = _water_start_y + WATER_RISE
		return
	AudioManager.play_sound("water")
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(water, "position:y", _water_start_y + WATER_RISE, WATER_RISE_SECONDS)


func _on_bubble_popped(body: Node3D, _bubble: Node) -> void:
	if not body.is_in_group("player") or _said.has("mine"):
		return
	# After the first of Ren's own memories finishes: "These are... mine."
	_said["mine"] = true
	await Cutscene.wait(self, 1.0)
	while DialogueManager.is_active():
		await DialogueManager.dialogue_finished
	DialogueManager.start("ch4_memories_mine", false)


# --- Falling asleep -----------------------------------------------------------

func _on_respawned() -> void:
	match current_floor:
		Floor.DUSK:
			for lantern in lanterns:
				lantern.put_out()
		Floor.LOOPS:
			# The loop starts over (with the same number of Echoes awake).
			_apply_loop()


## Ren's lines here are ambient (keep moving), each said once.
func _say_once(key: String, conversation: String) -> void:
	if _said.has(key):
		return
	_said[key] = true
	DialogueManager.start(conversation, false)
