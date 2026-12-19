extends Node
## The Phase 4a checks. Started by tests/phase4a_test.gd (see there for how to run).
## Areas 3-1 (the Living Room), 3-2 (the Hallway of Doors) and 3-3 (Mote's
## Confession): the calm-water cutscene rule, Air, Warm Memories, comfort zones,
## the stairwell Bend, the memory rooms with Echo Call, the confession and the
## debug starts. Ren moves with real held keys (swimming) and real E / F presses.

var _failures := 0
var _mouse_noted := false


func _ready() -> void:
	GameState.debug_invincible = false
	GameState.grant_abilities_for_chapter(3)
	GameState.set_ability("echo_call", true)
	var only: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else ""
	if only.is_empty() or only == "3-1":
		await _test_3_1_opening()
		GameState.debug_skip_cutscenes = true
		await _test_3_1_inside()
		await _test_3_1_comfort_zone()
		await _test_3_1_jam_and_exit()
		await _test_3_1_debug_starts()
	if only.is_empty() or only == "3-2":
		GameState.debug_skip_cutscenes = false
		await _test_3_2_mara_room()
		GameState.debug_skip_cutscenes = true
		await _test_3_2_kitchen_and_porch()
		await _test_3_2_debug_starts()
	if only.is_empty() or only == "3-3":
		GameState.debug_skip_cutscenes = false
		await _test_3_3_confession()
		GameState.debug_skip_cutscenes = true
		await _test_3_3_exit_and_debug_start()
	print("\nphase4a_test: %s (%d failures)" % ["PASSED" if _failures == 0 else "FAILED", _failures])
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


# --- Area 3-1: The Living Room ---------------------------------------------------

func _test_3_1_opening() -> void:
	print("\n[3-1] The opening: floating above Grandma's house")
	GameState.debug_skip_cutscenes = false
	var area := await _load_area("3-1")
	var player: CharacterBody3D = area.player
	await _wait_for(120, func(): return player.is_in_cutscene())
	_check(player.is_swimming, "Ren floats in the water above the house")
	_check(player.is_in_cutscene(), "calm water counts as safe: the opening cutscene starts while swimming")
	await _wait_for(400, func(): return DialogueManager._active_id == "ch3_opening")
	_check(DialogueManager._active_id == "ch3_opening", "'This is Grandma's house...'")
	await _press_through_dialogue(1200, func(): return not player.is_in_cutscene())
	_check(not player.is_in_cutscene(), "the cutscene ends, Ren can swim")
	_check(GameState.objective.begins_with("Swim down to the blue door"), "objective: swim down to the blue door")
	var air_before: float = player.air.value
	await _frames(120)
	_check(player.air.value >= air_before, "out here Ren can breathe, for now (no Air loss)")
	# Swim down to the door: it opens by itself.
	await _place(player, Vector3(0, 2.0, 10.5), 0)
	await _wait_for(120, func(): return area.front_door.is_open)
	_check(area.front_door.is_open, "the blue door opens by itself")


func _test_3_1_inside() -> void:
	print("\n[3-1] Inside: Air drains, Warm Memories give it back")
	var area := await _load_area("3-1")
	var player: CharacterBody3D = area.player
	await _frames(10)
	await _place(player, Vector3(0, 0.2, 9.0), 0)
	await _wait_for(120, func(): return area.front_door.is_open)
	await _frames(100)
	await _hold("move_forward", 400, func(): return area.inside)
	_check(area.inside, "swimming in through the front door (real W)")
	_check(_said(_first_line("ch3_inside")) or DialogueManager._active_id == "ch3_inside", "Mote: 'Ren... your breath. The water's heavier in here.'")
	var air_before: float = player.air.value
	await _frames(120)
	_check(player.air.value < air_before - 4.0, "Air drains inside (%.0f -> %.0f in 2 s)" % [air_before, player.air.value])
	_check(player.is_on_safe_ground(), "still water: floating in the room counts as safe ground")
	# A Warm Memory bubble (the bike memory).
	var bike: Node3D = area.get_node("Bubbles/Bike")
	await _place(player, bike.global_position + Vector3(0, -0.6, 2.0), 0)
	player.air.value = 30.0
	await _hold("move_forward", 200, func(): return player.air.value > 60.0)
	_check(player.air.value > 60.0, "swimming through a Warm Memory gives breath back")
	await _wait_for(200, func(): return _said(_first_line("ch3_memory_bike")))
	_check(_said(_first_line("ch3_memory_bike")), "and plays a memory (Mara and the bike)")
	# Low Air warning (once).
	player.air.value = player.air.max_value * 0.2
	await _wait_for(60, func(): return _said(_first_line("ch3_air_low")))
	_check(_said(_first_line("ch3_air_low")), "Mote warns when Air is low")
	# Fragment #5: the family photo.
	DialogueManager.stop()
	await _place(player, Vector3(0.7, 0.6, -7.0), 0)
	await _aim(player, Vector3(0.7, 0.45, -8.95))
	await _tap("interact")
	await _frames(5)
	_check(5 in GameState.fragments_collected, "Memory Fragment #5 (the family photo) can be picked up")


func _test_3_1_comfort_zone() -> void:
	print("\n[3-1] Comfort zones: full Air, but Drowsiness creeps up")
	var area := await _load_area("3-1", 1)
	var player: CharacterBody3D = area.player
	await _frames(10)
	var couch: Node3D = area.get_node("ComfortZones/Couch")
	await _place(player, Vector3(-5.5, 0.5, 0.8), 0)
	player.drowsiness.value = 0.0
	player.air.value = 20.0
	var start_x := player.global_position.x
	await _frames(240)
	_check(couch.is_player_inside(), "Ren is in the comfort zone")
	_check(player.global_position.x < start_x - 0.3, "a soft current draws Ren toward the couch")
	_check(not player.is_on_safe_ground(), "a current pulling at Ren is not safe ground (no cutscenes start)")
	await _frames(120)
	_check(player.air.value > 80.0, "resting refills Air (%.0f)" % player.air.value)
	_check(player.drowsiness.value > 5.0, "but Drowsiness rises (%.0f)" % player.drowsiness.value)
	_check(_said(_first_line("ch3_comfort_first")), "Mote: 'Mmm. It's so warm here...'")
	await _wait_for(900, func(): return _said(_first_line("ch3_comfort_drowsy")))
	_check(_said(_first_line("ch3_comfort_drowsy")), "Mote: 'Ren. Ren! Don't get comfortable. Up!'")
	await _hold("move_right", 240, func(): return not couch.is_player_inside())
	_check(not couch.is_player_inside(), "Ren can swim out of it (real D)")


func _test_3_1_jam_and_exit() -> void:
	print("\n[3-1] The jammed stairwell (Bend) and the way up")
	var area := await _load_area("3-1", 2)
	var player: CharacterBody3D = area.player
	await _frames(10)
	_check(GameState.objective.begins_with("Bend the furniture"), "debug start 2: at the jammed stairs")
	await _place(player, Vector3(-4.8, 0.3, -8.4), 0)
	await _aim(player, area.get_node("StairJam/Bookshelf").global_position)
	await _hold("interact", 240, func(): return area.jam_cleared)
	_check(area.jam_cleared, "holding E Bends the furniture out of the way")
	await _frames(90)
	var shelf: Node3D = area.get_node("StairJam/Bookshelf")
	_check(shelf.global_position.distance_to(area.get_node("StairJam/Targets/Target1").global_position) < 0.3, "the pieces settle against the wall")
	await _place(player, Vector3(-5.5, 3.6, -8.0), 0)
	await _hold("jump", 300, func(): return GameState.current_area == "3-2")
	await _frames(30)
	_check(GameState.current_area == "3-2", "swimming up the stairwell leads to 3-2")


func _test_3_1_debug_starts() -> void:
	print("\n[3-1] Debug starts")
	var area := await _load_area("3-1", 1)
	await _frames(10)
	_check(area.inside and area.front_door.is_open, "start 1: inside the house")
	_check(area.player.air.drain_rate > 0.0, "with Air draining")


# --- Area 3-2: The Hallway of Doors ------------------------------------------------

func _door_panel(door: Node3D) -> Vector3:
	return door.get_node("Hinge/Panel").global_position


func _test_3_2_mara_room() -> void:
	print("\n[3-2] The hallway, the doors in order, Mara's room")
	var area := await _load_area("3-2")
	var player: CharacterBody3D = area.player
	await _wait_for(200, func(): return DialogueManager._active_id == "ch3_hallway_enter")
	_check(DialogueManager._active_id == "ch3_hallway_enter", "'So many doors...'")
	await _settle()
	_check(not player.is_in_cutscene(), "the intro ends")
	# Try the kitchen door first: not yet.
	await _place(player, Vector3(0.2, 0.4, -12), -90)
	await _aim(player, _door_panel(area.doors["kitchen"]))
	await _tap("interact")
	await _frames(5)
	_check(not area.doors["kitchen"].is_open(), "the kitchen door won't open yet")
	_check(DialogueManager._active_id == "ch3_door_not_yet", "Mote: 'the house wants us to go in order'")
	# Mara's door.
	DialogueManager.stop()
	await _place(player, Vector3(-0.4, 0.4, -6), 90)
	await _aim(player, _door_panel(area.doors["mara"]))
	await _tap("interact")
	await _frames(60)
	_check(area.doors["mara"].is_open(), "Mara's door opens (tap E)")
	await _aim(player, Vector3(-4, 1.0, -6))
	await _hold("move_forward", 300, func(): return player.is_in_cutscene())
	_check(player.is_in_cutscene(), "swimming in starts the memory")
	await _wait_for(400, func(): return DialogueManager._active_id == "ch3_memory_mara_room")
	var figures: Array = area.rooms["mara"].get_node("Memory").get_children()
	_check(figures.all(func(f): return f.shown > 0.5), "Mara (16) and Ren (10) appear as glowing figures")
	await _press_through_dialogue(1500, func(): return not player.is_in_cutscene())
	_check(_said("You're the best, Ren."), "'You're the best, Ren.'")
	var echo: EchoMemory = area.rooms["mara"].get_node("Echo")
	_check(echo.listening, "then the room waits for an Echo Call")
	_check(GameState.objective.contains("Echo Call"), "objective: call out with Echo Call [F]")
	player.air.value = player.air.max_value
	await _frames(10)
	OS.delay_msec(400)
	await _tap("echo_call")
	await _wait_for(200, func(): return echo.was_heard)
	_check(echo.was_heard, "F: the call reaches the memory")
	await _wait_for(60, func(): return area.rooms["mara"].get_node("After").get_child(0).shown > 0.3)
	_check(area.rooms["mara"].get_node("After").get_child(0).shown > 0.3, "Mara, after Ren left, appears in pale blue")
	await _wait_for(900, func(): return area.done.has("mara"))
	_check(_said(_first_line("ch3_echo_mara_room")), "'...Okay. One more chapter. For Ren.'")
	await _frames(120)
	_check(not area.doors["kitchen"].locked and area.doors["kitchen"].is_open(), "the kitchen door opens next")


func _do_room(area: Node, player: CharacterBody3D, key: String, door_x: float, door_z: float, inside: Vector3) -> void:
	await _place(player, Vector3(0, 0.4, door_z), 90 if door_x < 0 else -90)
	await _aim(player, inside)
	var echo: EchoMemory = area.rooms[key].get_node("Echo")
	await _hold("move_forward", 300, func(): return echo.listening)
	_check(echo.listening, "%s: swimming in plays the memory" % key)


func _test_3_2_kitchen_and_porch() -> void:
	print("\n[3-2] The kitchen (cold) and the porch (the letter, the attic)")
	var area := await _load_area("3-2", 1)
	var player: CharacterBody3D = area.player
	await _frames(10)
	_check(area.done.has("mara") and area.doors["kitchen"].is_open(), "debug start 1: Mara's room done, the kitchen open")
	var light: OmniLight3D = area.kitchen_light
	var warm: Color = light.light_color
	await _do_room(area, player, "kitchen", 1.6, -12, Vector3(4, 1.0, -12))
	_check(light.light_color.b > light.light_color.r, "the kitchen goes cold")
	await _tap("echo_call")
	await _wait_for(1200, func(): return area.done.has("kitchen"))
	_check(_said("Stop it. Ren's smarter than I ever was."), "Echo Call: 'Stop it. Ren's smarter than I ever was.'")
	await _frames(240)
	_check(light.light_color.is_equal_approx(warm), "and it warms up again")
	_check(area.doors["porch"].is_open(), "the porch door opens next")
	_check(not area.letter.visible, "the letter isn't there yet")
	await _do_room(area, player, "porch", -1.6, -18, Vector3(-4, 1.0, -18))
	await _tap("echo_call")
	await _wait_for(1500, func(): return GameState.has_flag("3-2:didnt_know"))
	_check(GameState.has_flag("3-2:didnt_know"), "'She... I didn't know.'")
	_check(area.letter.visible and area.attic_door.is_open(), "the letter appears on the steps, the attic door opens")
	await _place(player, Vector3(-5.6, 0.6, -17.0), 90)
	await _aim(player, Vector3(-7.0, 0.5, -17.0))
	await _tap("interact")
	await _frames(5)
	_check(6 in GameState.fragments_collected, "Memory Fragment #6 (the unopened letter)")
	await _place(player, Vector3(0, 0.4, -23.5), 0)
	await _hold("move_forward", 400, func(): return GameState.current_area == "3-3")
	await _frames(30)
	_check(GameState.current_area == "3-3", "through the attic door to 3-3")


func _test_3_2_debug_starts() -> void:
	print("\n[3-2] Debug starts")
	GameState.fragments_collected.erase(6)
	var area := await _load_area("3-2", 2)
	await _frames(10)
	_check(area.done.has("kitchen") and area.doors["porch"].is_open() and not area.attic_door.is_open(), "start 2: the porch is next")
	area = await _load_area("3-2", 3)
	await _frames(10)
	_check(area.done.size() == 3 and area.attic_door.is_open() and area.letter.visible, "start 3: attic open, the letter on the steps")


# --- Area 3-3: Mote's Confession ---------------------------------------------------

func _test_3_3_confession() -> void:
	print("\n[3-3] Mote's confession")
	var area := await _load_area("3-3")
	var player: CharacterBody3D = area.player
	await _wait_for(300, func(): return _said(_first_line("ch3_attic_stairs")))
	_check(_said(_first_line("ch3_attic_stairs")), "'The attic stairs. Almost there...'")
	_check(GameState.mote_hud_strength == 1.0, "Mote's HUD is still bright")
	await _place(player, Vector3(0, 2.2, -2.6), 0)
	await _aim(player, Vector3(0, 5.6, -6.0))
	await _hold("move_forward", 300, func(): return player.is_in_cutscene())
	_check(player.is_in_cutscene(), "halfway up, Mote stops (cutscene)")
	await _wait_for(400, func(): return DialogueManager._active_id == "ch3_confession")
	_check(DialogueManager._active_id == "ch3_confession", "'Ren. I need to tell you something. I'm not a guide. I'm you.'")
	await _press_through_dialogue(2000, func(): return not player.is_in_cutscene())
	_check(_said("Also you. The part that's tired. The part that thinks if you never wake up, nothing can go wrong."), "'Also you. The part that's tired...'")
	_check(GameState.mote_hud_strength < 0.2, "the hint arrow and enemy warnings dim (%.2f)" % GameState.mote_hud_strength)
	await _frames(120)
	_check(player.mote.soggy > 0.8, "Mote's paper has gone soft")
	_check(GameState.has_flag("3-3:confession"), "flag 3-3:confession")
	_check(_said(_first_line("ch3_after_confession")), "'I can't... point the way anymore.'")


func _test_3_3_exit_and_debug_start() -> void:
	print("\n[3-3] Debug start and the attic hatch")
	var area := await _load_area("3-3", 1)
	var player: CharacterBody3D = area.player
	await _frames(10)
	_check(area.confessed and GameState.mote_hud_strength < 0.2, "start 1: after the confession, HUD dimmed")
	await _place(player, Vector3(0, 7.5, -12), 0)
	await _hold("jump", 300, func(): return GameState.current_area == "3-boss")
	await _frames(30)
	_check(GameState.current_area == "3-boss", "swimming up through the hatch leads to the Tide Keeper (3-boss)")
