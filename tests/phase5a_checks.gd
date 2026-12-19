extends Node
## The Phase 5a checks. Started by tests/phase5a_test.gd (see there for how to run).
## Areas 4-1 (the Collapsing Descent: the top, the Floor of Dusk, the Floor of
## Loops, the Floor of Water) and 4-2 (the Hall of Masks): the opening, the
## fading lanterns, the loop timer and doors, the rising water, Fragment #7,
## breaking masks, the sleeping doors (Unlock) and the debug starts.

var _failures := 0
var _mouse_noted := false


func _ready() -> void:
	GameState.debug_invincible = false
	GameState.grant_abilities_for_chapter(4)
	var only: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else ""
	if only.is_empty() or only == "4-1":
		GameState.debug_skip_cutscenes = false
		await _test_4_1_opening()
		GameState.debug_skip_cutscenes = true
		await _test_4_1_dusk()
		await _test_4_1_loops()
		await _test_4_1_loop_timer()
		await _test_4_1_water()
	if only.is_empty() or only == "4-2":
		GameState.debug_skip_cutscenes = false
		await _test_4_2_opening_and_masks()
		GameState.debug_skip_cutscenes = true
		await _test_4_2_doors()
		await _test_4_2_debug_starts()
	print("\nphase5a_test: %s (%d failures)" % ["PASSED" if _failures == 0 else "FAILED", _failures])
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
	DialogueManager.stop()
	GameState.clear_flags_with_prefix(area_id + ":")
	GameState.debug_boss_start = debug_start
	GameState.go_to_area(area_id)
	await _frames(4)
	return get_tree().current_scene


func _tap(action: String) -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().process_frame
	await _frames(2)


func _release_all() -> void:
	for action in ["move_forward", "move_back", "move_left", "move_right", "jump", "interact", "lens", "sprint", "crouch"]:
		Input.action_release(action)


## Read blocking dialogue (E presses, like a player) until `done` is true.
func _press_through_dialogue(max_frames: int, done: Callable) -> void:
	for i in max_frames:
		if done.call():
			return
		if DialogueManager.is_active() and DialogueManager._blocking and i % 8 == 0:
			await _tap("interact")
		await get_tree().physics_frame


func _settle() -> void:
	await _press_through_dialogue(900, func(): return not (DialogueManager.is_active() and DialogueManager._blocking))
	await _frames(5)
	OS.delay_msec(300)


## Put Ren somewhere (like the F1 menu's teleport), facing `yaw_degrees`
## (0 = north, 90 = west, -90 = east, 180 = south). Full breath.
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
	player.air.value = player.air.max_value
	await _frames(2)


func _aim(player: Node3D, point: Vector3) -> void:
	if not _mouse_noted:
		_mouse_noted = true
		print("  (aiming turns the view in code, like Cutscene.look_at)")
	await Cutscene.look_at(player, point, 0.02)
	await _frames(2)


func _hold(action: String, max_frames: int, until: Callable = func(): return false) -> void:
	Input.action_press(action)
	for i in max_frames:
		await get_tree().physics_frame
		if until.call():
			break
	Input.action_release(action)


func _wait_for(max_frames: int, done: Callable) -> void:
	for i in max_frames:
		if done.call():
			return
		await get_tree().physics_frame


func _said(conversation_text: String) -> bool:
	for line in DialogueManager.history:
		if line["text"] == conversation_text:
			return true
	return false


func _first_line(conversation_id: String) -> String:
	return DialogueManager._conversations[conversation_id][0]["text"]


# --- Area 4-1: The Collapsing Descent ---------------------------------------------

func _test_4_1_opening() -> void:
	print("\n[4-1] The opening: the top of the upside-down tower")
	var area := await _load_area("4-1")
	var player: CharacterBody3D = area.player
	_check(not player.mote.visible, "Mote is gone (no paper fox)")
	await _wait_for(120, func(): return player.is_in_cutscene())
	_check(player.is_in_cutscene(), "the opening cutscene starts")
	await _wait_for(600, func(): return DialogueManager._active_id == "ch4_opening_ren")
	_check(DialogueManager._active_id == "ch4_opening_ren", "'Okay. Down it is.' (looking down at the Throne)")
	await _press_through_dialogue(900, func(): return DialogueManager._active_id == "ch4_opening_somnarch")
	_check(DialogueManager._active_id == "ch4_opening_somnarch", "the tower shudders, the Somnarch: '...Come down, Ren.'")
	await _press_through_dialogue(1200, func(): return not player.is_in_cutscene())
	_check(not player.is_in_cutscene(), "the cutscene ends")
	_check(GameState.objective.begins_with("Go down"), "objective: drop through the broken floor")
	# Walk into the hole (real W) and fall down the shaft.
	await _place(player, Vector3(0, 0.1, 3.0), 0)
	await _hold("move_forward", 300, func(): return area.current_floor == area.Floor.DUSK)
	await _wait_for(200, func(): return area.current_floor == area.Floor.DUSK and not area._moving)
	_check(area.current_floor == area.Floor.DUSK, "dropping through the hole lands Ren on the Floor of Dusk")
	_check(player.global_position.distance_to(Vector3(100, 0.1, 1)) < 3.0, "at the start of the dark street")


func _test_4_1_dusk() -> void:
	print("\n[4-1] The Floor of Dusk: lanterns that go out again")
	var area := await _load_area("4-1", 1)
	var player: CharacterBody3D = area.player
	await _frames(10)
	_check(area.current_floor == area.Floor.DUSK, "debug start 1: the Floor of Dusk")
	_check(GameState.objective.contains("Dawnbreak"), "objective: light the lanterns with Dawnbreak")
	var lantern: Node3D = area.lanterns[0]
	_check(not lantern.lit, "the lanterns are dead")
	await _place(player, lantern.global_position + Vector3(2.0, 0.1, 3.0), 0)
	await _aim(player, lantern.global_position + Vector3.UP * 2.0)
	player.lucidity.value = 40.0
	await _tap("dawnbreak")
	await _frames(10)
	_check(lantern.lit, "Dawnbreak (real Q) lights the lantern in reach")
	_check(lantern._zone.lit, "its pool of light keeps Drowsers out")
	var far: Node3D = area.lanterns[area.lanterns.size() - 1]
	_check(not far.lit, "lanterns far away stay dark")
	await _wait_for(60 * 12, func(): return not lantern.lit)
	_check(not lantern.lit, "the dark puts it out again after a few seconds")
	await _wait_for(120, func(): return _said(_first_line("ch4_dusk_fading")))
	_check(_said(_first_line("ch4_dusk_fading")), "Ren: the lights won't stay lit")
	# The crack at the end of the street.
	await _place(player, Vector3(100, 0.1, -71), 0)
	await _hold("move_forward", 200, func(): return area.current_floor == area.Floor.LOOPS)
	await _wait_for(200, func(): return not area._moving)
	_check(area.current_floor == area.Floor.LOOPS, "the cracked end of the street drops Ren to the Floor of Loops")


func _enter_door(player: Node3D, door: Node3D) -> void:
	# Open it like a player (aim + tap E), then step into the room.
	await _place(player, door.global_position + door.global_basis.z * 1.6 + Vector3.UP * 0.1, rad_to_deg(door.global_rotation.y))
	await _aim(player, door.global_position + Vector3.UP * 1.2)
	await _tap("interact")
	await _frames(50)
	await _hold("move_forward", 150, func(): return door.to_local(player.global_position).z < -1.6 or player.global_position.distance_to(door.global_position) > 4.0)
	await _frames(5)


func _test_4_1_loops() -> void:
	print("\n[4-1] The Floor of Loops: find the different door, three times")
	var area := await _load_area("4-1", 2)
	var player: CharacterBody3D = area.player
	await _frames(10)
	_check(area.current_floor == area.Floor.LOOPS and area.loop == 0, "debug start 2: loop 1")
	_check(GameState.objective.begins_with("Loop 1 of 3"), "objective counts down: " + GameState.objective)
	var right: Node3D = area.slices[area.LOOP_SLICES[0]].door
	_check(right.state != right.DoorState.CLOSED, "loop 1: one door stands ajar")
	var awake := func(): return area.echoes.filter(func(e): return e.active).size()
	_check(awake.call() == area.FIRST_ECHOES, "%d Echoes are awake" % area.FIRST_ECHOES)
	# A wrong door first.
	var wrong: Node3D = area.slices[0].door
	await _enter_door(player, wrong)
	await _wait_for(60, func(): return area.wrong_turns > 0 and not area._blinking)
	_check(area.wrong_turns == 1 and area.loop == 0, "a wrong door: back to the start of the same loop")
	_check(awake.call() == area.FIRST_ECHOES + 1, "and one more Echo wakes up")
	# The right one.
	await _enter_door(player, right)
	await _wait_for(60, func(): return area.loop == 1 and not area._blinking)
	_check(area.loop == 1, "the ajar door leads on to loop 2")
	var numbered: Node3D = area.slices[area.LOOP_SLICES[1]].door
	_check(numbered.label == "4-?", "loop 2: one door has a wrong number")
	await _enter_door(player, numbered)
	await _wait_for(60, func(): return area.loop == 2 and not area._blinking)
	_check(area.loop == 2, "on to loop 3")
	var dark_slice: Node3D = area.slices[area.LOOP_SLICES[2]]
	_check(dark_slice.light.light_energy == 0.0, "loop 3: one slice of hallway is dark")
	# Walking back out the far end is a wrong turn too.
	await _place(player, Vector3(200, 0.1, -37.5), 0)
	await _hold("move_forward", 120, func(): return area.wrong_turns > 1)
	await _wait_for(60, func(): return not area._blinking)
	_check(area.wrong_turns == 2 and area.loop == 2, "walking into the black end of the hall loops back")
	# Four Echoes are awake by now and the test teleports Ren around with its
	# back to them: put them to sleep so they don't catch Ren mid-check.
	_check(awake.call() == area.FIRST_ECHOES + 4, "two wrong turns + two new loops: %d Echoes awake" % awake.call())
	for echo in area.echoes:
		echo.set_active(false)
	await _enter_door(player, dark_slice.door)
	await _wait_for(200, func(): return area.current_floor == area.Floor.WATER and not area._moving)
	_check(area.current_floor == area.Floor.WATER, "the third right door: the floor gives way, down to the Floor of Water")
	_check(area.echoes.all(func(e): return not e.active), "the Echoes stay behind")


func _test_4_1_loop_timer() -> void:
	print("\n[4-1] The loop timer: too slow and the floor falls away")
	var area := await _load_area("4-1", 2)
	var player: CharacterBody3D = area.player
	await _frames(10)
	for echo in area.echoes:
		echo.set_active(false)
	area.awake_echoes = 0
	area.loop_time_left = area.CRACK_WARNING_SECONDS + 0.5
	await _wait_for(90, func(): return area._cracked_warning)
	_check(area._cracked_warning, "15 s left: the floor starts cracking")
	await _wait_for(60, func(): return _said(_first_line("ch4_loops_cracking")) or DialogueManager._active_id == "ch4_loops_cracking")
	_check(_said(_first_line("ch4_loops_cracking")) or DialogueManager._active_id == "ch4_loops_cracking", "Ren: 'The floor's cracking...'")
	area.loop_time_left = 0.3
	await _wait_for(60, func(): return player._asleep)
	_check(player._asleep, "time's up: the floor falls away (Ren falls asleep deeper)")
	await _wait_for(200, func(): return not player._asleep)
	_check(area.loop == 0 and area.loop_time_left > area.LOOP_SECONDS - 2.0, "back at the start of the loop with a full timer")
	_check(player.global_position.distance_to(area.markers[area.Floor.LOOPS].global_position) < 1.0, "at the start of the hallway")


func _test_4_1_water() -> void:
	print("\n[4-1] The Floor of Water: rising water, Ren's own memories, Fragment #7")
	GameState.fragments_collected.erase(7)
	var area := await _load_area("4-1", 3)
	var player: CharacterBody3D = area.player
	await _frames(20)
	_check(area.current_floor == area.Floor.WATER, "debug start 3: the Floor of Water")
	_check(area.water_risen, "the water has filled the landing room")
	_check(player.air.drain_rate > 3.0, "Air drains faster than in the Drowned House")
	# Swim down the drop into the corridor (real Ctrl).
	await _place(player, Vector3(300, -1.0, -4.0), 0)
	await _hold("crouch", 120, func(): return player.global_position.y < -4.0)
	_check(player.is_swimming and player.global_position.y < -4.0, "swimming down into the flooded corridor")
	# A memory bubble: Ren's own good moment.
	var bubble: Node3D = area.bubbles[0]
	await _place(player, bubble.global_position + Vector3(0, 0, 2.0), 0)
	player.air.value = 30.0
	await _hold("move_forward", 200, func(): return player.air.value > 60.0)
	_check(player.air.value > 60.0, "a Warm Memory gives breath back")
	await _wait_for(60 * 20, func(): return _said(_first_line("ch4_memories_mine")))
	_check(_said(_first_line("ch4_memories_mine")), "Ren: 'These are... mine.'")
	# Fragment #7 in the side alcove.
	var fragment: Node3D = area.get_node("Fragment7")
	await _place(player, fragment.global_position + Vector3(-2.0, 0, 0), -90)
	await _aim(player, fragment.global_position)
	await _tap("interact")
	await _frames(10)
	_check(7 in GameState.fragments_collected, "Memory Fragment #7 (Mara's voicemail) picked up")
	await _wait_for(120, func(): return DialogueManager._active_id == "ch4_voicemail")
	_check(DialogueManager._active_id == "ch4_voicemail" or _said(_first_line("ch4_voicemail")), "and it plays")
	# The way out at the bottom.
	DialogueManager.stop()
	await _place(player, Vector3(300, -5.5, -42.0), 0)
	await _hold("move_forward", 300, func(): return GameState.current_area == "4-2")
	await _frames(30)
	_check(GameState.current_area == "4-2", "the light at the end of the corridor leads to the Hall of Masks")


# --- Area 4-2: The Hall of Masks ---------------------------------------------------

func _test_4_2_opening_and_masks() -> void:
	print("\n[4-2] The Hall of Masks: the masks speak and break")
	GameState.masks_broken.clear()
	var area := await _load_area("4-2")
	var player: CharacterBody3D = area.player
	await _wait_for(120, func(): return player.is_in_cutscene())
	_check(player.is_in_cutscene(), "a short look down the hall")
	await _wait_for(400, func(): return DialogueManager._active_id == "ch4_masks_enter")
	_check(DialogueManager._active_id == "ch4_masks_enter", "'Those faces. They're all... me.'")
	await _press_through_dialogue(900, func(): return not player.is_in_cutscene())
	_check(not player.is_in_cutscene(), "the cutscene ends")
	_check(area.masks.size() == 4, "four masks line the hall")
	var mask: Node3D = area.get_node("Masks/MaskFailure")
	# Walk past it (real W): it speaks one of Ren's doubts.
	await _place(player, Vector3(0, 0.1, -4.0), 0)
	await _hold("move_forward", 200, func(): return mask.has_spoken)
	_check(mask.has_spoken, "walking past, Ren the Failure speaks")
	await _wait_for(60, func(): return DialogueManager._active_id == "ch4_mask_failure_doubt")
	_check(DialogueManager._active_id == "ch4_mask_failure_doubt" or _said(_first_line("ch4_mask_failure_doubt")), "'You'll walk in there and freeze...'")
	_check(not player.is_movement_locked(), "the doubts are ambient: Ren keeps moving")
	# Break it (aim + tap E).
	await _place(player, mask.global_position + mask.global_basis.z * 1.8 + Vector3.UP * 0.1, 0)
	await _aim(player, mask.global_position + Vector3.UP * 1.75)
	await _tap("interact")
	await _frames(10)
	_check(not mask.is_broken and mask.hits == 1 and mask._crack_material.albedo_color.a > 0.3, "tap E: cracks spread over it")
	for i in PorcelainMask.HITS_TO_BREAK - 1:
		await _tap("interact")
		await _frames(10)
	_check(mask.is_broken and "failure" in GameState.masks_broken, "the third strike shatters it")
	await _wait_for(60, func(): return DialogueManager._active_id == "ch4_mask_failure_break")
	_check(DialogueManager._active_id == "ch4_mask_failure_break", "'I'm not a failure. I just haven't finished yet.'")
	_check(area.broken_count() == 1, "1 of 4 broken")
	# The other three.
	for name in ["MaskDisappointment", "MaskCoward", "MaskSibling"]:
		var other: Node3D = area.get_node("Masks/" + name)
		await _place(player, other.global_position + other.global_basis.z * 1.8 + Vector3.UP * 0.1, 0)
		await _aim(player, other.global_position + Vector3.UP * 1.75)
		for i in PorcelainMask.HITS_TO_BREAK:
			await _tap("interact")
			await _frames(5)
		_check(other.is_broken, name + " breaks")
	_check(GameState.masks_broken.size() == 4, "all four in GameState.masks_broken (the True Ending requirement)")
	_check(GameState.has_flag("4-2:all_masks"), "flag 4-2:all_masks")
	await _wait_for(60 * 12, func(): return _said(_first_line("ch4_masks_all")) or DialogueManager._active_id == "ch4_masks_all")
	_check(_said(_first_line("ch4_masks_all")) or DialogueManager._active_id == "ch4_masks_all", "Ren: 'That's all of them.'")


func _test_4_2_doors() -> void:
	print("\n[4-2] The sleeping doors need Unlock")
	var area := await _load_area("4-2", 2)
	var player: CharacterBody3D = area.player
	await _frames(10)
	_check(player.global_position.z < -50.0, "debug start 2: at the doors")
	var doors: Node3D = area.doors
	var keyhole := doors.global_position + Vector3(0, 1.4, 0.15)
	GameState.set_ability("unlock", false)
	await _hold("move_forward", 120, func(): return _said(_first_line("ch4_doors")) or DialogueManager._active_id == "ch4_doors")
	_check(_said(_first_line("ch4_doors")) or DialogueManager._active_id == "ch4_doors", "walking up: 'Sleeping faces. Grandma's key, one more time.'")
	_check(GameState.objective.begins_with("Unlock"), "objective: unlock the doors")
	await _place(player, Vector3(0, 0.1, -58.0), 0)
	await _aim(player, keyhole)
	await _tap("interact")
	await _frames(10)
	_check(not doors.is_open, "without Unlock they stay sealed")
	GameState.set_ability("unlock", true)
	await _tap("interact")
	await _wait_for(200, func(): return doors.is_open)
	_check(doors.is_open, "with Unlock (tap E on the keyhole) the doors swing open")
	await _frames(150)
	_check(GameState.objective.begins_with("Go through"), "objective: go through the doors")
	await _hold("move_forward", 300, func(): return GameState.current_area == "4-boss")
	await _frames(30)
	_check(GameState.current_area == "4-boss", "through the doors: on to the Throne (4-boss)")


func _test_4_2_debug_starts() -> void:
	print("\n[4-2] Debug start 1: all masks broken")
	GameState.masks_broken.clear()
	var area := await _load_area("4-2", 1)
	await _frames(10)
	_check(area.broken_count() == 4 and GameState.masks_broken.size() == 4, "every mask is broken")
