extends Node
## The Phase 3a checks. Started by tests/phase3a_test.gd (see there for how to run).
## A play-through of areas 2-1, 2-2 and 2-3 that drives Ren with REAL input:
## held movement keys, E / Right Click (lens) / Left Click (Pulse) / Q
## (Dawnbreak) presses, and E presses to get through blocking dialogue. It never
## calls notice(), bend(), open() or the like directly. Where a test needs Ren
## somewhere specific it places them there (like the F1 menu's teleport), and
## turning the view uses the mouse when the window can capture it, otherwise
## the same yaw/pitch turn Cutscene.look_at does.
## Set the environment variable HOP_DEBUG=1 to print every stair jump in 2-3.

var _failures := 0
var _mouse_noted := false


func _ready() -> void:
	GameState.debug_invincible = false
	GameState.grant_abilities_for_chapter(2)
	# Optional: only one area's tests, e.g. `... -s res://tests/phase3a_test.gd -- 2-3`.
	var only: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else ""
	if only.is_empty() or only == "2-1":
		await _test_2_1_opening()
		GameState.debug_skip_cutscenes = true
		await _test_2_1_dream_errors()
		await _test_2_1_loop()
		await _test_2_1_new_section()
		await _test_2_1_debug_starts()
	if only.is_empty() or only == "2-2":
		await _test_2_2_intro()
		GameState.debug_skip_cutscenes = true
		await _test_2_2_echo_rule()
		await _test_2_2_lens_narrows_view()
		await _test_2_2_dawnbreak_and_pulse()
		await _test_2_2_touch_and_sleep()
		await _test_2_2_desk_wall()
		await _test_2_2_chalkboard_key_exit()
	if only.is_empty() or only == "2-3":
		GameState.debug_skip_cutscenes = true
		await _test_2_3_wrong_grades()
		await _test_2_3_report_card()
		await _test_under_first_flight()
		await _test_2_3_climb_and_swarm()
		await _test_2_3_fall_and_debug_start()
	print("\nphase3a_test: %s (%d failures)" % ["PASSED" if _failures == 0 else "FAILED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


# --- Helpers -----------------------------------------------------------------

func _check(condition: bool, description: String) -> void:
	if condition:
		print("  ok    ", description)
	else:
		_failures += 1
		printerr("  FAIL  ", description)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _load_area(area_id: String, debug_start: int = 0) -> Node:
	_release_all()
	GameState.clear_flags_with_prefix(area_id + ":")
	GameState.debug_boss_start = debug_start
	GameState.go_to_area(area_id)
	await _frames(4)
	return get_tree().current_scene


## One key press + release for an action (goes through input like a real key).
func _tap(action: String) -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().process_frame


func _release_all() -> void:
	for action in ["move_forward", "move_back", "move_left", "move_right", "jump", "interact", "lens", "sprint", "crouch"]:
		Input.action_release(action)


## Press E through blocking dialogue (like a player reading every line) until
## `done` is true. Ambient lines play on by themselves.
func _press_through_dialogue(max_frames: int, done: Callable) -> void:
	for i in max_frames:
		if done.call():
			return
		if DialogueManager.is_active() and DialogueManager._blocking and i % 8 == 0:
			await _tap("interact")
		await get_tree().physics_frame


## Wait for a blocking conversation to be read (E presses), then for the short
## input lock after it (real time), so the next key press counts.
func _settle() -> void:
	await _press_through_dialogue(900, func(): return not (DialogueManager.is_active() and DialogueManager._blocking))
	await _frames(5)
	OS.delay_msec(300)


## Put Ren somewhere (like the F1 menu's checkpoint teleport), facing `yaw_degrees`
## (0 = north, 90 = west, -90 = east, 180 = south).
func _place(player: Node3D, position: Vector3, yaw_degrees: float) -> void:
	_release_all()
	await _settle()
	while player._asleep:
		await get_tree().physics_frame
	player.global_position = position
	player._fall_start_y = position.y
	player.rotation.y = deg_to_rad(yaw_degrees)
	player.head.rotation.x = 0.0
	player.velocity = Vector3.ZERO
	await _frames(2)


## Turn Ren's view to a point, like moving the mouse. Uses real mouse motion when
## the mouse is captured (a window), otherwise the same turn in code (headless
## runs can't capture the mouse).
func _aim(player: Node3D, point: Vector3) -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var to_point: Vector3 = point - player.camera.global_position
		var yaw := atan2(-to_point.x, -to_point.z)
		var pitch := atan2(to_point.y, Vector2(to_point.x, to_point.z).length())
		var event := InputEventMouseMotion.new()
		event.relative = Vector2(-wrapf(yaw - player.rotation.y, -PI, PI), -(pitch - player.head.rotation.x)) / GameState.mouse_sensitivity
		Input.parse_input_event(event)
		await get_tree().process_frame
	else:
		if not _mouse_noted:
			_mouse_noted = true
			print("  (no captured mouse in this run: aiming turns the view in code)")
		await Cutscene.look_at(player, point, 0.02)
	await _frames(2)


## Hold a key for up to `max_frames`, stopping early once `until` is true.
func _hold(action: String, max_frames: int, until: Callable = func(): return false) -> void:
	Input.action_press(action)
	for i in max_frames:
		await get_tree().physics_frame
		if until.call():
			break
	Input.action_release(action)


## Raise the Dream Lens (hold Right Click) while looking at `point` for `frames`.
func _look_through_lens(player: Node3D, point: Vector3, frames: int) -> void:
	await _aim(player, point)
	Input.action_press("lens")
	# The lens rises over 0.2 s of real time (the frames here are faster).
	await get_tree().create_timer(0.3).timeout
	await _frames(frames)


## Wait (up to max_frames) until `done` is true.
func _wait_for(max_frames: int, done: Callable) -> void:
	for i in max_frames:
		if done.call():
			return
		await get_tree().physics_frame


## Wait until a line has been shown (ambient lines take a few seconds each).
func _wait_said(text: String, max_frames: int = 600) -> void:
	await _wait_for(max_frames, func(): return _said(text))


func _said(text: String) -> bool:
	for line in DialogueManager.history:
		if line["text"] == text:
			return true
	return false


# --- Area 2-1: The Loop -----------------------------------------------------------

func _test_2_1_opening() -> void:
	print("\n[2-1] Opening cutscene")
	GameState.debug_skip_cutscenes = false
	GameState.grant_abilities_for_chapter(2)
	var area := await _load_area("2-1")
	var player: CharacterBody3D = area.player
	_check(player.is_in_cutscene(), "the area starts in a cutscene")
	_check(not player.mote.visible, "Mote is hidden until it climbs out of Ren's hood")
	await _press_through_dialogue(4000, func(): return GameState.has_flag("2-1:opening"))
	await _frames(30)
	_check(GameState.has_flag("2-1:opening"), "the opening cutscene finishes")
	_check(not player.is_in_cutscene() and player.mote.visible, "control returns, Mote is there")
	_check(_said("No. No, no, no. Not this place.") and _said("It's every school I've ever been in. At once."), "Ren and Mote say their Bible lines")
	_check(area.poster.current_text() == "YOU ALREADY MISSED IT.", "looking away and back changed the poster (it says '%s')" % area.poster.current_text().replace("\n", " "))
	_check(GameState.objective == "Find a way out of the hallway", "objective: find a way out")


func _test_2_1_dream_errors() -> void:
	print("\n[2-1] Dream errors: the poster and the trophy case")
	var area := await _load_area("2-1")
	var player: CharacterBody3D = area.player
	player.lucidity.value = 0.0
	var poster: Node3D = area.poster
	var poster_point: Vector3 = poster.global_position

	# Without the lens: nothing is noticed, but looking away still changes it.
	await _place(player, Vector3(0.6, 0, 11), 0)
	await _aim(player, poster_point)
	await _frames(60)
	_check(not poster.get_node("DreamError").is_noticed, "staring without the lens notices nothing")
	var before: String = poster.current_text()
	await _aim(player, player.global_position + Vector3(0, 1.6, -20))
	await _aim(player, poster_point)
	_check(poster.current_text() != before, "looking away and back changes the words ('%s' -> '%s')" % [before.replace("\n", " "), poster.current_text().replace("\n", " ")])

	# Through the lens: noticed, and it becomes a normal poster.
	await _look_through_lens(player, poster_point, 50)
	_check(poster.get_node("DreamError").is_noticed, "0.6 s through the lens notices the poster")
	_check(is_equal_approx(player.lucidity.value, 34.0), "it fills Lucidity (%.0f)" % player.lucidity.value)
	Input.action_release("lens")
	await _frames(60)
	_check(poster.current_text() == "NO RUNNING\nIN THE HALLS", "it's an ordinary poster now")
	await _aim(player, player.global_position + Vector3(0, 1.6, -20))
	await _aim(player, poster_point)
	_check(poster.current_text() == "NO RUNNING\nIN THE HALLS", "and it stops changing when you look away")

	# The case starts with the same winner on every trophy.
	var trophies: Node3D = area.get_node("TrophyCase")
	var plaque: Vector3 = trophies.get_node("Plaque").global_position
	await _place(player, Vector3(-1.0, 0, -1.5), -90)
	await _aim(player, plaque)
	await _frames(40)
	_check(trophies.shows_wrong_text(), "with the lens down, every award says MARA ALVAREZ")
	_check(not trophies.get_node("DreamError").is_noticed, "looking without the lens does not correct the case")
	_check(trophies.get_node("LensInscriptions").visible, "the same name appears over all three cups")
	await _look_through_lens(player, plaque, 5)
	_check(trophies.shows_wrong_text(), "a brief look through the lens leaves the anomaly visible")
	await _frames(45)
	_check(trophies.get_node("DreamError").is_noticed, "the trophy case is noticed")
	Input.action_release("lens")
	await _frames(80)
	_check(not trophies.shows_wrong_text(), "once noticed the names are normal again")
	_check(not trophies.get_node("LensInscriptions").visible, "the impossible glass inscriptions disappear")
	await _wait_said("Can we not.")
	_check(_said("Can we not."), "Mote comments, Ren shuts it down")


func _test_2_1_loop() -> void:
	print("\n[2-1] The loop")
	var area := await _load_area("2-1")
	var player: CharacterBody3D = area.player
	_check(area.stage == area.Stage.START, "starts before Loop 1")
	_check(not area.door_2a.state == area.door_2a.DoorState.AJAR, "2-A is closed at first")

	# Walk north off the end: seamlessly back at the south end.
	await _place(player, Vector3(0, 0, -18), 0)
	var wrapped := false
	var last_z := player.global_position.z
	Input.action_press("move_forward")
	for i in 240:
		await get_tree().physics_frame
		if player.global_position.z > last_z + 20.0:
			wrapped = true
			break
		last_z = player.global_position.z
	await _frames(20)
	_release_all()
	_check(wrapped and player.global_position.z > 15.0, "walking off the north end comes back in at the south end (z %.1f)" % player.global_position.z)
	_check(player.hud.fade.color.a < 0.01, "no fade: the wrap-around is seamless")
	_check(area.stage == area.Stage.AJAR_DOOR, "Loop 1 begins")
	_check(area.door_2a.state == area.door_2a.DoorState.AJAR, "classroom 2-A's door is slightly open now")
	await _wait_said("Each time it repeats, something changes. Follow what's different.")
	_check(_said("Each time it repeats, something changes. Follow what's different."), "Mote teaches the loop rule")

	# A wrong turn: another classroom door leads back to the start, darker.
	var door_2c: Node3D = area.get_node("Hallway/S1").door
	await _place(player, Vector3(-0.3, 0, 12), 90)
	await _aim(player, door_2c.global_position + Vector3(0, 1.2, 0))
	_check(player.aim.target.has("interactable"), "aiming at door 2-C shows [E] Open")
	await _tap("interact")
	await _frames(50)
	_check(door_2c.is_open(), "E opens door 2-C")
	await _aim(player, door_2c.global_position + Vector3(-2, 1.4, 0))
	await _hold("move_forward", 150, func(): return area._blinking)
	await _frames(40)
	_check(player.global_position.distance_to(area.start_marker.global_position) < 0.5, "walking into it leads back to the start of the hallway")
	_check(area.stage == area.Stage.AJAR_DOOR and area.wrong_turns == 1, "a wrong turn: same loop, progress kept")
	_check(area.distortion() > 0.0 and area.get_node("Hallway/S0").distortion > 0.0, "the hallway grows darker and more distorted (%.1f)" % area.distortion())
	_check(not door_2c.is_open(), "the doors are closed again")
	await _wait_for(600, func(): return area.door_hint.active)
	_check(area.door_hint.active and _said("That door. 2-A. Was it open before?"), "after a wrong turn Mote hints at door 2-A (arrow + line)")

	# Loop 1: enter 2-A.
	await _place(player, Vector3(-0.3, 0, 4), 90)
	await _aim(player, area.door_2a.global_position + Vector3(0, 1.2, -0.3))
	await _tap("interact")
	await _frames(50)
	await _aim(player, area.door_2a.global_position + Vector3(-2, 1.4, 0))
	await _hold("move_forward", 150, func(): return area._blinking)
	await _frames(40)
	_check(area.stage == area.Stage.HUMMING_LOCKER, "going through 2-A: Loop 2 begins")
	_check(area.door_2a.state == area.door_2a.DoorState.CLOSED, "2-A is closed again")
	_check(area.locker.humming, "a locker is humming")
	_check(not area.door_2f.visible, "there's no room 2-F yet (just a bulletin board)")

	# Loop 2: open the humming locker, get the hall pass.
	await _place(player, Vector3(0.2, 0, 5.25), -90)
	await _aim(player, area.locker.global_position + Vector3(0, 1.2, 0))
	_check(player.aim.target.has("interactable"), "aiming at the humming locker shows [E] Open the locker")
	await _tap("interact")
	await _frames(30)
	_check(area.has_pass and area.locker.is_open, "the locker opens: a hall pass")
	_check(GameState.objective == "Find room 2-F", "objective: find room 2-F")
	_check(area.door_2f.visible, "behind Ren's back (not seen), room 2-F has appeared")
	await _aim(player, Vector3(-1.9, 1.5, -4))
	await _wait_said("...That door wasn't there before.")
	_check(_said("...That door wasn't there before."), "looking at it, Mote notices")

	# Enter 2-F.
	await _place(player, Vector3(-0.3, 0, -4), 90)
	await _aim(player, area.door_2f.global_position + Vector3(0, 1.2, 0.3))
	await _tap("interact")
	await _frames(50)
	await _aim(player, area.door_2f.global_position + Vector3(-2, 1.4, 0))
	await _hold("move_forward", 150, func(): return area._blinking)
	await _frames(40)
	_check(area.stage == area.Stage.BACKWARD_CLOCK, "going through 2-F: Loop 3 begins")
	_check(area.clock.tick_speed < 0.0 and not area.door_2f.visible and not area.locker.humming, "the clock runs backward (and only that changed)")

	# Loop 3: walking forward off an end is a wrong turn (twice), with hints.
	var turns_before: int = area.wrong_turns
	for direction in [0, 180]:
		var start_z := -18.0 if direction == 0 else 18.0
		await _place(player, Vector3(0, 0, start_z), direction)
		var z0 := player.global_position.z
		await _hold("move_forward", 240, func(): return absf(player.global_position.z - z0) > 20.0)
		await _frames(5)
	await _wait_said("Try it. Turn around, then walk BACKWARD down the hall, all the way to the end. Hold S.", 1500)
	_check(area.stage == area.Stage.BACKWARD_CLOCK and area.wrong_turns == turns_before + 2, "walking forward off the ends just loops (2 more wrong turns)")
	_check(_said("Ren. The clock. It's running backward."), "Mote points out the backward clock")
	_check(_said("Try it. Turn around, then walk BACKWARD down the hall, all the way to the end. Hold S."), "stuck: Mote explains walking backward (hold S)")

	# Walk BACKWARD off the north end: facing south, holding S.
	await _place(player, Vector3(0, 0, -17), 180)
	await _hold("move_back", 300, func(): return area.stage == area.Stage.OUT)
	await _frames(60)
	_check(area.stage == area.Stage.OUT, "walking backward off the end breaks the loop")
	_check(player.global_position.x > 35.0, "Ren is in the new section (x %.1f)" % player.global_position.x)
	_check(GameState.checkpoint_position.x > 35.0, "a checkpoint is set there")
	_check(GameState.objective == "Go through the door at the end of the hall", "objective: the door at the end of the hall")


func _test_2_1_new_section() -> void:
	print("\n[2-1] The new section: Fragment #3 and the way out")
	var area := get_tree().current_scene
	var player: CharacterBody3D = area.player
	var fragment: Node3D = area.get_node("NewSection/MemoryFragment3")
	await _place(player, Vector3(40, 0, -0.5), 0)
	await _aim(player, fragment.global_position + Vector3(0, 1.0, 0))
	_check(player.aim.target.has("interactable"), "aiming at the test paper shows [E] Pick up")
	await _tap("interact")
	await _frames(10)
	_check(3 in GameState.fragments_collected, "Memory Fragment #3 collected")
	var door: Node3D = area.get_node("NewSection/ClassroomDoor")
	await _place(player, Vector3(40, 0, -10), 0)
	await _aim(player, door.global_position + Vector3(0.3, 1.2, 0))
	await _tap("interact")
	await _frames(50)
	await _aim(player, door.global_position + Vector3(0, 1.4, -3))
	await _hold("move_forward", 200, func(): return GameState.current_area != "2-1")
	await _frames(10)
	_check(GameState.current_area == "2-2", "through the door: the Silent Classroom (2-2)")


func _test_2_1_debug_starts() -> void:
	print("\n[2-1] Debug starts")
	var area := await _load_area("2-1", 3)
	_check(area.stage == area.Stage.BACKWARD_CLOCK and area.clock.tick_speed < 0.0, "F1 'Loop 3' starts with the backward clock")
	area = await _load_area("2-1", 4)
	_check(area.stage == area.Stage.OUT and area.player.global_position.x > 35.0, "F1 'The new section' starts there")


# --- Area 2-2: The Silent Classroom ---------------------------------------------

## Echo1 sits at the front-left desk (x -4.5, the row nearest the entrance).
func _echo_near_door(area: Node) -> Node3D:
	return area.get_node("Echoes/Echo1")


func _test_2_2_intro() -> void:
	print("\n[2-2] The Silent Classroom: intro")
	GameState.debug_skip_cutscenes = false
	var area := await _load_area("2-2")
	var player: CharacterBody3D = area.player
	await _wait_for(60, func(): return player.is_in_cutscene())
	_check(player.is_in_cutscene(), "arriving starts a short cutscene")
	var echo: Node3D = _echo_near_door(area)
	_check(not echo.active and not echo.is_threatening(), "the Echoes are still asleep during it (safe ground)")
	await _press_through_dialogue(3000, func(): return GameState.has_flag("2-2:intro"))
	await _frames(10)
	await _frames(120)
	_check(not player.is_in_cutscene() and not area.echoes_awake and not echo.is_threatening(), "looking around the entrance stays safe after the intro")
	await _settle()
	Input.action_press("move_forward")
	await _wait_for(160, func(): return area.echoes_awake)
	Input.action_release("move_forward")
	_check(area.echoes_awake and echo.active, "walking over the marked line wakes the class")
	_check(area.entry_door.locked and not area.entry_door.is_open(), "the door slammed shut behind Ren")
	_check(GameState.objective == "Get the key from the teacher's desk", "objective: the key on the teacher's desk")
	_check(_said("Ren... they don't have faces."), "Mote: they don't have faces")
	var seated := 0
	for e in area.echoes:
		seated += 1 if e.seated else 0
	_check(area.echoes.size() == 20 and seated == 19, "20 Echoes: 19 at desks, 1 standing (got %d, %d)" % [area.echoes.size(), seated])


func _test_2_2_echo_rule() -> void:
	print("\n[2-2] The Echo rule: they only move when you're not looking")
	var area := await _load_area("2-2")
	var player: CharacterBody3D = area.player
	await _place(player, Vector3(-7, 0, -2.2), 0)
	GameState.debug_invincible = true
	var echo: Node3D = _echo_near_door(area)
	await _place(player, Vector3(-6.9, 0, 0.4), 0)
	await _aim(player, echo.global_position + Vector3.UP * 0.9)
	var start: Vector3 = echo.global_position
	await _frames(90)
	_check(echo.seen and echo.global_position.distance_to(start) < 0.05, "stared at, it doesn't move at all")
	# Turn around (face the back wall).
	await _aim(player, player.global_position + Vector3(0, 1.6, 10))
	var before := echo.global_position.distance_to(player.global_position)
	await _frames(45)
	var after := echo.global_position.distance_to(player.global_position)
	_check(after < before - 1.0, "back turned, it comes closer (%.1f m -> %.1f m)" % [before, after])
	_check(not echo._sitting, "it stood up (unseen)")
	# Look back: frozen again, in a new pose.
	await _aim(player, echo.global_position + Vector3.UP * 1.2)
	var frozen_at: Vector3 = echo.global_position
	await _frames(60)
	_check(echo.global_position.distance_to(frozen_at) < 0.05, "looking back freezes it where it is")
	_check(echo.is_threatening(), "awake Echoes count for Mote's enemy warnings")
	await _wait_said("Keep your eyes on them. They only move when you're not looking.")
	_check(_said("It MOVED. When you looked away, it moved!"), "Mote: it moved when you looked away")
	GameState.debug_invincible = false


func _test_2_2_lens_narrows_view() -> void:
	print("\n[2-2] The Dream Lens narrows the view: Echoes creep in from the edges")
	var area := await _load_area("2-2")
	var player: CharacterBody3D = area.player
	await _place(player, Vector3(-7, 0, -2.2), 0)
	GameState.debug_invincible = true
	var echo: Node3D = _echo_near_door(area)
	await _place(player, Vector3(-7, 0, 0.6), 0)
	# Turn so the Echo is 35 degrees to the right of the middle of the screen.
	var to_echo: Vector3 = echo.global_position - player.global_position
	player.rotation.y = atan2(-to_echo.x, -to_echo.z) + deg_to_rad(35.0)
	await _frames(30)
	var start: Vector3 = echo.global_position
	_check(echo.seen and echo.global_position.distance_to(start) < 0.05, "35 degrees off to the side, lens down: in view, it stays still")
	Input.action_press("lens")
	await get_tree().create_timer(0.3).timeout
	await _frames(30)
	_check(player.lens.is_raised() and not echo.seen, "lens up: the narrower view no longer sees it")
	_check(echo.global_position.distance_to(start) > 0.5, "so it creeps closer (moved %.1f m)" % echo.global_position.distance_to(start))
	Input.action_release("lens")
	await get_tree().create_timer(0.3).timeout
	await _frames(5)
	var stopped_at: Vector3 = echo.global_position
	await _frames(30)
	_check(echo.seen and echo.global_position.distance_to(stopped_at) < 0.05, "lens down again: seen, frozen")
	GameState.debug_invincible = false


func _test_2_2_dawnbreak_and_pulse() -> void:
	print("\n[2-2] Dawnbreak stuns every Echo in view; Pulse shoves them")
	var area := await _load_area("2-2")
	var player: CharacterBody3D = area.player
	await _place(player, Vector3(-7, 0, -2.2), 0)
	GameState.debug_invincible = true
	await _place(player, Vector3(-3, 0, -1.2), 0)
	await _aim(player, Vector3(-1.5, 1.0, -10))
	var in_view: Array = area.echoes.filter(func(e): return e.seen)
	var behind: Array = area.echoes.filter(func(e): return not e.seen)
	player.dawnbreak._cooldown_left = 0.0
	await _tap("dawnbreak")
	await _frames(3)
	var all_stunned := in_view.all(func(e): return e.is_stunned())
	_check(in_view.size() >= 10 and all_stunned, "Q: every Echo in view is stunned (%d of %d in view)" % [in_view.size(), area.echoes.size()])
	_check(behind.all(func(e): return not e.is_stunned()), "the ones out of view aren't")
	var positions := in_view.map(func(e): return e.global_position)
	await _aim(player, player.global_position + Vector3(0, 1.6, 10))
	await _frames(90)
	var moved := 0
	for i in in_view.size():
		if in_view[i].global_position.distance_to(positions[i]) > 0.05:
			moved += 1
	_check(moved == 0, "stunned, they stay put even with Ren's back turned (%d moved)" % moved)
	await _frames(300)
	_check(not in_view[0].is_stunned(), "the stun wears off after a few seconds")

	# Pulse: shove an Echo that got close.
	var echo: Node3D = _echo_near_door(area)
	echo.reset()
	# From its east side, so it's shoved west into the open (not into its desk).
	await _place(player, echo.global_position + Vector3(2.2, 0, 0), 90)
	await _aim(player, echo.get_pulse_point())
	var before: float = echo.global_position.distance_to(player.global_position)
	player.pulse._cooldown_left = 0.0
	await _tap("pulse")
	await _frames(20)
	_check(echo.global_position.distance_to(player.global_position) > before + 1.0, "Left Click pushes an Echo back")
	GameState.debug_invincible = false


func _test_2_2_touch_and_sleep() -> void:
	print("\n[2-2] Their touch makes Ren fall asleep; the class resets")
	var area := await _load_area("2-2")
	var player: CharacterBody3D = area.player
	await _place(player, Vector3(-7, 0, -2.2), 0)
	GameState.set_drowsiness_floor(0.0)
	player.drowsiness.value = 0.0
	# Stand in the aisle with Ren's back to the class.
	await _place(player, Vector3(-3, 0, -1.2), 180)
	await _wait_for(900, func(): return player.drowsiness.value > 20.0)
	_check(player.drowsiness.value > 20.0, "Echoes reaching Ren fill Drowsiness (%.0f)" % player.drowsiness.value)
	await _wait_said("There's too many! Your alarm clock light, Q! It'll stun every one you can see.")
	_check(_said("There's too many! Your alarm clock light, Q! It'll stun every one you can see."), "Mote suggests Dawnbreak")
	await _wait_for(1800, func(): return player._asleep)
	_check(player._asleep, "left alone with them, Ren falls asleep deeper")
	await _wait_for(300, func(): return not player._asleep)
	await _frames(5)
	var echo: Node3D = _echo_near_door(area)
	_check(echo._sitting and echo.global_position.distance_to(echo._home.origin) < 0.01, "waking up: every Echo is back in its seat")
	_check(player.global_position.distance_to(GameState.checkpoint_position) < 0.3 and player.global_position.distance_to(Vector3(-7, 0, 0.6)) < 1.5, "and Ren is back at the entrance")
	await _frames(120)
	_check(not area.echoes_awake and not echo.active, "the entrance stays safe after respawning")
	GameState.set_drowsiness_floor(0.0)


func _test_2_2_desk_wall() -> void:
	print("\n[2-2] Stealth route: Bend the spare desks into a wall")
	var area := await _load_area("2-2")
	var player: CharacterBody3D = area.player
	GameState.debug_invincible = true
	player.lucidity.value = 50.0
	var stack: Node3D = area.get_node("NavigationRegion3D/DeskPile/Stack1")
	await _place(player, Vector3(-5.8, 0, 0.4), -90)
	await _aim(player, stack.global_position + Vector3(0, 0.8, 0))
	_check(player.aim.target.has("bendable"), "aiming at the pile: [Hold E] Build a wall")
	await _hold("interact", 70)
	await _frames(150)
	_check(area.desk_bend.used and is_equal_approx(player.lucidity.value, 25.0), "holding E Bends it (25 Lucidity)")
	var last: Node3D = area.get_node("NavigationRegion3D/DeskPile/Stack8")
	_check(absf(stack.global_position.x + 6.0) < 0.05 and absf(last.global_position.z + 16.0) < 0.05, "the desks line up into a wall at x -6")
	await _wait_said("A wall! They can't get through that. Stick to the edge.")
	# The Echoes' map was rebuilt: from the middle of the room to the corridor
	# behind the wall, the only way is around the far end.
	var map: RID = area.navigation.get_navigation_map()
	await _frames(5)
	var path := NavigationServer3D.map_get_path(map, Vector3(-4.5, 0, -8), Vector3(-7.2, 0, -8), true)
	var length := 0.0
	for i in range(1, path.size()):
		length += path[i].distance_to(path[i - 1])
	_check(length > 15.0, "Echoes have to go all the way around the wall (path %.0f m, straight line 2.7 m)" % length)
	GameState.debug_invincible = false


func _test_2_2_chalkboard_key_exit() -> void:
	print("\n[2-2] The chalkboard, the phone, the calendar, the key, the way out")
	var area := await _load_area("2-2")
	var player: CharacterBody3D = area.player
	# (A debug-menu cheat, so the Echoes don't put Ren to sleep while the test reads.)
	GameState.debug_invincible = true
	var board: Node3D = area.chalkboard
	var board_point: Vector3 = board.get_node("Answers").global_position
	await _place(player, Vector3(-3, 0, -17.5), 0)
	for i in 4:
		await _aim(player, board_point)
		await _frames(5)
		await _aim(player, player.global_position + Vector3(0, 1.6, 10))
		await _frames(5)
	_check(board.written == 4 and board.answers_label.text.ends_with("Talking to her."), "each look away writes a new answer (4: '...Talking to her.')")
	await _aim(player, board_point)
	await _wait_said("Nobody. Let's go.", 900)
	_check(_said("Them? Her? Who's \"her,\" Ren?") and _said("Nobody. Let's go."), "Mote asks who 'her' is; Ren: 'Nobody. Let's go.'")

	# Fragment #4 on the empty desk.
	var phone: Node3D = area.get_node("MemoryFragment4")
	await _place(player, Vector3(-3, 0, -10.2), -90)
	await _aim(player, phone.global_position + Vector3(0, 0.95, 0))
	await _tap("interact")
	await _frames(5)
	_check(4 in GameState.fragments_collected, "Memory Fragment #4 (the unsent text) collected")

	# The calendar starts with every day marked TEST.
	var calendar: Node3D = area.get_node("WallCalendar")
	await _place(player, Vector3(6.2, 0, -8), -90)
	await _aim(player, calendar.global_position)
	_check(calendar.shows_wrong_text(), "without the lens every day says TEST")
	await _look_through_lens(player, calendar.global_position, 5)
	await _frames(55)
	_check(calendar.get_node("DreamError").is_noticed, "and it can be noticed")
	_check(not calendar.shows_wrong_text(), "the calendar returns to ordinary dates")
	Input.action_release("lens")

	# The exit is locked without the key.
	await _place(player, Vector3(-6.6, 0, -1), 90)
	await _aim(player, area.exit_door.global_position + Vector3(0, 1.2, 0.3))
	await _tap("interact")
	await _frames(10)
	_check(not area.exit_door.is_open(), "without the key the side door won't open")

	# The key.
	await _place(player, Vector3(0.5, 0, -17.3), 0)
	await _aim(player, area.key.global_position + Vector3(0, 0.1, 0))
	_check(player.aim.target.has("interactable"), "aiming at the key: [E] Take the key")
	await _tap("interact")
	await _frames(5)
	_check(area.has_key and not area.exit_door.locked, "E takes the key; the side door unlocks")
	_check(GameState.objective == "Unlock the side door by the entrance" and area.exit_hint.active, "objective + Mote's arrow: the side door")

	await _place(player, Vector3(-6.6, 0, -1), 90)
	await _aim(player, area.exit_door.global_position + Vector3(0, 1.2, 0.3))
	await _tap("interact")
	await _frames(50)
	_check(area.exit_door.is_open(), "with the key it opens")
	await _aim(player, area.exit_door.global_position + Vector3(-3, 1.4, 0))
	await _hold("move_forward", 200, func(): return GameState.current_area != "2-2")
	await _frames(10)
	_check(GameState.current_area == "2-3", "through it: the Stairwell of Grades (2-3)")
	GameState.debug_invincible = false
	# F1 debug start: key already in hand.
	area = await _load_area("2-2", 1)
	await _frames(3)
	_check(area.has_key and not area.exit_door.locked and not area.echoes_awake, "F1 key-in-hand starts at the safe entrance")


# --- Area 2-3: The Stairwell of Grades --------------------------------------------

const LANES := [-4.0, -2.0, 0.0, 2.0, 4.0]
## The C path, bottom to top, as lane numbers (0 = west).
const FLIGHT1_PATH := [2, 1, 1, 0, 1, 2, 3, 3]
const FLIGHT2_PATH := [0, 1, 2, 3, 4, 4, 3, 2]


func _step(area: Node, flight: int, row: int, lane: int) -> Node3D:
	return area.get_node("Stairs/Step%d_%d%s" % [flight, row, "abcde"[lane]])


## One jump the way a player does it: back up to the far side of the step
## you're on, turn toward the target, hold W for a run-up, press Space at the
## edge, let go of W over the target.
## `target` = the middle of the top of the step (or landing) to land on;
## `from` = the middle of the step Ren is standing on (unknown = just go).
## Returns true if Ren is standing on the target afterwards.
func _hop(player: Node3D, target: Vector3, from: Vector3 = Vector3.INF) -> bool:
	# How far Ren can back up and run before the edge of this step (grade steps
	# are 1.6 x 1.2 m; keep the 0.35 m body radius on the step).
	var edge := INF
	if from != Vector3.INF:
		var direction := Vector3(target.x - from.x, 0, target.z - from.z).normalized()
		var reach_x := INF if is_zero_approx(direction.x) else 0.45 / absf(direction.x)
		var reach_z := INF if is_zero_approx(direction.z) else 0.25 / absf(direction.z)
		var back := minf(reach_x, reach_z)
		edge = minf(INF if is_zero_approx(direction.x) else 0.8 / absf(direction.x), INF if is_zero_approx(direction.z) else 0.6 / absf(direction.z))
		# Back up for a run-up.
		await _walk_to(player, from - direction * back)
		edge += back
	var start := player.global_position
	var to_target := target - start
	player.rotation.y = atan2(-to_target.x, -to_target.z)
	player.head.rotation.x = 0.0
	Input.action_press("move_forward")
	var jumped_at := -1
	for i in 120:
		await get_tree().physics_frame
		var here := player.global_position
		var flat := Vector2(target.x - here.x, target.z - here.z).length()
		var moved := Vector2(here.x - start.x, here.z - start.z).length()
		var blocked := i > 6 and Vector2(player.velocity.x, player.velocity.z).length() < 1.0
		var at_edge := moved > (edge - 0.15 if edge != INF else 0.35)
		# A jump at running speed carries about 2.2 m: take off when the target
		# is about that far (or at the edge, or if something's in the way).
		var speed := Vector2(player.velocity.x, player.velocity.z).length()
		var in_range := flat < 1.55 and speed > 3.0
		if jumped_at < 0 and (in_range or at_edge or blocked):
			Input.action_press("jump")
			jumped_at = i
		elif jumped_at >= 0:
			Input.action_release("jump")
			if flat < 0.6 and not player.is_on_floor():
				# Over the target: let go of W and tap S to stop drifting.
				Input.action_release("move_forward")
				Input.action_press("move_back")
			elif player.is_on_floor():
				Input.action_release("move_back")
			if player.is_on_floor() and here.y > target.y - 0.1 and i > jumped_at + 8:
				break
			if here.y < target.y - 2.5:
				break
	_release_all()
	await _frames(12)
	var landed := player.global_position
	if OS.get_environment("HOP_DEBUG") != "":
		print("    hop from ", start, " to ", target, " landed ", landed, " floor ", player.is_on_floor())
	return absf(landed.y - target.y) < 0.12 and Vector2(landed.x - target.x, landed.z - target.z).length() < 1.1


## Walk (hold W) to a point on the same level.
func _walk_to(player: Node3D, point: Vector3) -> void:
	var to_point := point - player.global_position
	player.rotation.y = atan2(-to_point.x, -to_point.z)
	player.head.rotation.x = 0.0
	await _hold("move_forward", 240, func(): return Vector2(point.x - player.global_position.x, point.z - player.global_position.z).length() < 0.3)
	await _frames(10)


func _test_2_3_wrong_grades() -> void:
	print("\n[2-3] The Stairwell of Grades: D/F crumble, A/B rise, C holds")
	var area := await _load_area("2-3")
	var player: CharacterBody3D = area.player
	_check(GameState.objective.contains("C on every row"), "objective: climb the stairs")
	# Jump onto the F at the bottom-left.
	var f_step := _step(area, 1, 1, 0)
	_check(f_step.grade == "F", "row 1, west lane is an F")
	await _place(player, Vector3(LANES[0], 0, 0.3), 0)
	await _hop(player, f_step.global_position)
	await _frames(30)
	_check(f_step.collision_layer == 0 and player.global_position.y < 0.2, "landing on the F: it crumbles and Ren drops to the floor (y %.2f)" % player.global_position.y)
	await _wait_said("The bad grades crumble. Noted.")
	_check(_said("The bad grades crumble. Noted."), "Mote: the bad grades crumble")
	await _frames(360)
	_check(f_step.collision_layer == 1 and absf(f_step.position.y - 0.55) < 0.01, "a few seconds later the step is back")

	# Jump onto the A at the bottom-right.
	var a_step := _step(area, 1, 1, 4)
	_check(a_step.grade == "A", "row 1, east lane is an A")
	await _place(player, Vector3(LANES[4], 0, 0.3), 0)
	await _hop(player, a_step.global_position)
	var highest := 0.0
	for i in 90:
		highest = maxf(highest, player.global_position.y)
		await get_tree().physics_frame
	_check(highest > 3.5, "landing on the A: it shoots up with Ren on it (up to y %.1f)" % highest)
	await _wait_said("The good ones float away. Too high to be any use.")
	await _wait_for(400, func(): return absf(player.global_position.y - 0.55) < 0.05 and player.is_on_floor())
	_check(absf(player.global_position.y - 0.55) < 0.05, "then it sinks back down, carrying Ren")

	# The C in the middle holds.
	var c_step := _step(area, 1, 1, 2)
	await _place(player, Vector3(0, 0, 0.3), 0)
	var ok := await _hop(player, c_step.global_position)
	await _frames(120)
	_check(ok and c_step.collision_layer == 1 and absf(player.global_position.y - 0.55) < 0.05, "landing on the C: it holds, and stays put")
	await _wait_said("Have you noticed? The C's haven't moved at all.")
	_check(_said("Have you noticed? The C's haven't moved at all."), "after a few mistakes Mote points out the C's")


func _test_2_3_report_card() -> void:
	print("\n[2-3] The report card")
	var area := get_tree().current_scene
	var player: CharacterBody3D = area.player
	var card: Node3D = area.get_node("ReportCard")
	await _place(player, Vector3(-2.5, 0, 2.5), 90)
	await _aim(player, card.global_position)
	_check(card.shows_wrong_text(), "without the lens the report card shows all F's")
	await _look_through_lens(player, card.global_position, 5)
	await _frames(55)
	_check(card.get_node("DreamError").is_noticed, "noticed")
	_check(not card.shows_wrong_text(), "the report card shows the original grades through the lens")
	Input.action_release("lens")
	await _frames(30)
	_check(not card.shows_wrong_text(), "the original grades stay when the lens is lowered")


func _test_under_first_flight() -> void:
	var area := await _load_area("2-3")
	var player: CharacterBody3D = area.player
	await _place(player, Vector3(0, 1.0, -10), 0)
	await _wait_for(60, func(): return player._asleep)
	_check(player._asleep, "slipping beneath the first flight triggers recovery")
	await _wait_for(300, func(): return not player._asleep)
	_check(player.global_position.distance_to(GameState.checkpoint_position) < 0.4, "the player returns to the stair entrance")
	GameState.set_drowsiness_floor(0.0)


func _test_2_3_climb_and_swarm() -> void:
	print("\n[2-3] The climb (real jumps along the C's) and the Echo swarm")
	var area := await _load_area("2-3")
	var player: CharacterBody3D = area.player
	await _place(player, Vector3(0, 0, 1.5), 0)
	var failed_at := ""
	var from := Vector3.INF
	for row in range(1, 9):
		var target := _step(area, 1, row, FLIGHT1_PATH[row - 1]).global_position
		if not await _hop(player, target, from):
			failed_at = "flight 1, row %d" % row
			break
		from = target
	_check(failed_at.is_empty(), "flight 1 climbed on the C's only (%s)" % ("all 8 rows" if failed_at.is_empty() else "fell at " + failed_at))
	var on_landing := await _hop(player, Vector3(LANES[3], 4.95, -13.4), from)
	await _frames(10)
	_check(on_landing and area.swarm_started, "reaching the halfway landing: the Echoes swarm")
	_check(GameState.checkpoint_position.distance_to(area.landing_checkpoint.global_position) < 0.1 or GameState.checkpoint_position.y > 4.0, "the landing is a checkpoint")
	await _wait_said("Keep climbing! Turn and look at them if they get close!")
	_check(_said("Ren. Something's coming up the stairs."), "Mote: something's coming up the stairs")

	# They're coming: with Ren's back turned, they close in...
	var echo: Node3D = area.echoes[0]
	var before: float = echo.global_position.distance_to(player.global_position)
	await _frames(90)
	var after: float = echo.global_position.distance_to(player.global_position)
	_check(after < before - 1.5, "back turned: they glide up the stairwell (%.1f m -> %.1f m)" % [before, after])
	# ...turn around and they freeze.
	await _aim(player, echo.global_position + Vector3.UP * 1.2)
	var frozen_at: Vector3 = echo.global_position
	await _frames(40)
	_check(echo.global_position.distance_to(frozen_at) < 0.05, "turning to look freezes them")
	# Dawnbreak to buy time, then climb flight 2, glancing back when they get close.
	player.dawnbreak._cooldown_left = 0.0
	await _tap("dawnbreak")
	await _frames(2)
	_check(area.echoes.any(func(e): return e.is_stunned()), "Q stuns the ones in view")
	# Wait for the stun to wear off (still watching them), so the climb is a real chase.
	await _frames(330)
	await _walk_to(player, Vector3(LANES[FLIGHT2_PATH[0]], 4.95, -14.9))
	failed_at = ""
	var glances := 0
	from = Vector3.INF
	for row in range(1, 9):
		var target := _step(area, 2, row, FLIGHT2_PATH[row - 1]).global_position
		if not await _hop(player, target, from):
			failed_at = "flight 2, row %d" % row
			break
		from = target
		# An Echo within 6 m: turn and stare it down for a moment; Pulse it
		# away if it's really close.
		for e in area.echoes:
			var distance: float = e.global_position.distance_to(player.global_position)
			if not e.is_stunned() and distance < 6.0:
				glances += 1
				await _aim(player, e.get_pulse_point())
				await _frames(20)
				if distance < 3.5:
					player.pulse._cooldown_left = 0.0
					await _tap("pulse")
					await _frames(10)
				break
	if OS.get_environment("HOP_DEBUG") != "":
		for e in area.echoes:
			print("    echo ", e.name, " at ", e.global_position, " state ", e.state, " dist ", e.global_position.distance_to(player.global_position))
	_check(failed_at.is_empty(), "flight 2 climbed with the swarm behind (%s, %d glances back)" % ["all 8 rows" if failed_at.is_empty() else "fell at " + failed_at, glances])
	_check(not player._asleep and player.drowsiness.value < 100.0, "Ren made it without falling asleep (Drowsiness %.0f)" % player.drowsiness.value)
	var on_top := await _hop(player, Vector3(LANES[2], 9.9, -28.5), from)
	await _frames(10)
	_check(on_top and GameState.has_flag("2-3:top") and area.echoes.all(func(e): return not e.active), "the top landing: the Echoes stop")
	_check(GameState.objective == "Go through the FINAL EXAM doors" and area.exit_hint.active, "objective + arrow: the FINAL EXAM doors")
	await _hold("move_forward", 200, func(): return GameState.current_area != "2-3")
	await _frames(10)
	_check(GameState.current_area == "2-boss", "through the doors: the Examiner's area (2-boss, built in Phase 3b)")


func _test_2_3_fall_and_debug_start() -> void:
	print("\n[2-3] Falling off flight 2, and the debug start")
	var area := await _load_area("2-3", 1)
	var player: CharacterBody3D = area.player
	await _frames(5)
	_check(area.swarm_started and player.global_position.y > 4.0, "F1 'Halfway landing' starts there with the swarm on its way")
	GameState.set_drowsiness_floor(0.0)
	# Walk off the side of the first C of flight 2 into the pit.
	var first := _step(area, 2, 1, 0)
	await _place(player, first.global_position, -90)
	await _hold("move_forward", 120, func(): return player._asleep)
	_check(player._asleep, "falling into the pit = falling asleep")
	await _wait_for(300, func(): return not player._asleep)
	await _frames(5)
	_check(player.global_position.y > 4.0 and player.global_position.distance_to(GameState.checkpoint_position) < 0.3, "wake up at the checkpoint")
	_check(area.echoes.all(func(e): return e.global_position.distance_to(e._home.origin) < 1.0), "the Echoes are back at the bottom")
	GameState.set_drowsiness_floor(0.0)
