extends "res://tests/phase4a_checks.gd"
## The Phase 5b checks (reuses the helpers in phase4a_checks.gd). The whole
## Somnarch fight in order with real Q / F / Pulse / E presses, the final choice
## both ways, both endings, falling asleep mid-fight and the debug starts.
## Add `-- fight` or `-- endings` to run one half.


func _ready() -> void:
	GameState.debug_invincible = false
	GameState.grant_abilities_for_chapter(4)
	GameState.anchors_collected.erase(4)
	var only: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else ""
	if only.is_empty() or only == "fight":
		GameState.debug_skip_cutscenes = false
		var area := await _test_intro()
		GameState.debug_skip_cutscenes = true
		await _test_phase_1(area)
		await _test_phase_2(area)
		await _test_phase_3_and_destroy(area)
		await _test_sleep_keeps_progress()
	if only.is_empty() or only == "endings":
		GameState.debug_skip_cutscenes = true
		await _test_hold_and_true_ending()
		await _test_debug_starts()
		GameState.debug_skip_cutscenes = false
		await _test_ending_scenes_play()
	print("\nphase5b_test: %s (%d failures)" % ["PASSED" if _failures == 0 else "FAILED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


# --- Helpers -----------------------------------------------------------------------

func _press_action(action: String) -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().process_frame
	await _frames(2)


## Stand `distance` m south of `point` (on the platform), looking at it.
func _face(player: CharacterBody3D, point: Vector3, distance: float) -> void:
	var flat := Vector3(point.x, 0.0, point.z)
	var away := Vector3(flat.x, 0.0, flat.z).normalized() if flat.length() > 0.5 else Vector3.BACK
	await _place(player, flat + away * distance + Vector3.UP * 0.1, 0)
	player.drowsiness.value = 0.0
	await _aim(player, point)


func _pulse_at(player: CharacterBody3D, point: Vector3) -> void:
	await _aim(player, point)
	player.pulse._cooldown_left = 0.0
	await _press_action("pulse")


func _wait_until_ending(max_frames: int) -> Node:
	await _wait_for(max_frames, func(): return get_tree().current_scene and get_tree().current_scene.name == "Ending")
	return get_tree().current_scene


# --- The fight ------------------------------------------------------------------------

func _test_intro() -> Node:
	print("\n[4-boss] The Throne Room: the intro")
	var area := await _load_area("4-boss")
	var player: CharacterBody3D = area.player
	var fight: SomnarchFight = area.fight
	_check(area.somnarch.masked, "the Somnarch sits on the throne in its porcelain mask")
	await _wait_for(900, func(): return DialogueManager._active_id == "ch4_boss_hello")
	_check(player.is_in_cutscene(), "the intro is a cutscene")
	_check(DialogueManager._active_id == "ch4_boss_hello", "'Hello, Ren.'")
	await _press_through_dialogue(2500, func(): return fight.is_active())
	_check(area.somnarch.masked, "it keeps the mask on for Phase 1")
	_check(_said(_first_line("ch4_boss_unmasked")), "'I'm the part of you that's tired...'")
	_check(_said("Then I'll make you stay."), "'Then I'll make you stay.'")
	_check(fight.is_active() and fight.phase == 1, "phase 1 (the endless dusk) starts")
	_check(player.hud.boss_bar.visible, "the boss bar shows")
	# (Blocking dialogue keeps Ren still for 250 real ms after it ends; headless
	# frames are faster than that.)
	OS.delay_msec(300)
	await _frames(120)
	_check(fight.environment.ambient_light_energy < 0.1, "the arena goes dark")
	_check(not area.somnarch.masked_model.visible and not area.somnarch.unmasked_model.visible, "only its eyes glow")
	return area


func _test_phase_1(area: Node) -> void:
	print("\n[4-boss] Phase 1: the endless dusk")
	var player: CharacterBody3D = area.player
	var fight: SomnarchFight = area.fight
	var somnarch: Somnarch = area.somnarch
	await _wait_for(400, func(): return fight.summons_root.get_children().any(func(n): return n.scene_file_path.ends_with("dusk_orb.tscn")))
	_check(fight.summons_root.get_children().any(func(n): return n.scene_file_path.ends_with("dusk_orb.tscn")), "it throws dusk orbs")
	await _wait_for(400, func(): return fight.summons_root.get_children().any(func(n): return n.is_in_group("enemy")))
	_check(fight.summons_root.get_children().any(func(n): return n.is_in_group("enemy")), "and summons Drowsers")
	# Pulse without light: nothing.
	await _wait_for(300, func(): return somnarch.visible and somnarch.scale.x > 0.9)
	await _face(player, somnarch.get_pulse_point(), 3.0)
	await _pulse_at(player, somnarch.get_pulse_point())
	_check(fight.hits == 0, "a Pulse in the dark does nothing")
	for i in SomnarchFight.PHASE1_HITS:
		await _wait_for(300, func(): return somnarch.visible and somnarch.scale.x > 0.9 and not fight._between)
		fight.clear_summons()
		await _face(player, somnarch.get_pulse_point(), 3.0)
		player.dawnbreak._cooldown_left = 0.0
		await _press_action("dawnbreak")
		await _frames(3)
		if i == 0:
			_check(somnarch.stunned, "Dawnbreak [Q] pins it in light (stunned)")
			_check(somnarch.masked_model.visible, "its body (still masked) shows while it's lit")
			await _frames(20)
			_check(somnarch.poser.pose["LeftArm"].x > deg_to_rad(60.0), "it flinches, arms up across its face")
		await _pulse_at(player, somnarch.get_pulse_point())
		await _frames(3)
	_check(fight.hits == SomnarchFight.PHASE1_HITS, "three Pulses while it's stunned (%d)" % fight.hits)
	await _frames(60)
	_check(fight.moons.all(func(m): return m.visible and m.is_lit()), "four moon lanterns light up")
	_check(_said(_first_line("ch4_boss_moons")), "'Why fight the dark? You like the dark...'")
	for moon in fight.moons:
		fight.clear_summons()
		await _place(player, moon.global_position + (Vector3.ZERO - moon.global_position).normalized() * 2.0 + Vector3.UP * 0.1, 0)
		player.drowsiness.value = 0.0
		player.lucidity.value = player.lucidity.max_value
		var point: Vector3 = moon.global_position + Vector3.UP * 2.5
		await _aim(player, point)
		await _hold("interact", 200, func():
			_look_now(player, point)
			return not moon.is_lit())
		_check(not moon.is_lit(), "hold E Bends a moon lantern out (%s)" % moon.name)
	await _press_through_dialogue(1500, func(): return fight.phase == 2 and fight.is_active())
	_check(fight.phase == 2, "every moon out: phase 2")
	_check(not area.somnarch.masked, "it took the mask off: under it is Ren")
	# (cutscenes are skipped here, so only check that the unmasking lines exist)
	_check(_first_line("ch4_boss_same").begins_with("Even while we fight"), "ch4_boss_same: 'Even while we fight... You and I are the same.'")
	await _frames(100)
	_check(fight.environment.ambient_light_energy > 0.3, "the light comes back")


func _look_now(player: CharacterBody3D, point: Vector3) -> void:
	var to_point: Vector3 = point - player.camera.global_position
	player.rotation.y = atan2(-to_point.x, -to_point.z)
	player.head.rotation.x = atan2(to_point.y, Vector2(to_point.x, to_point.z).length())


func _test_phase_2(area: Node) -> void:
	print("\n[4-boss] Phase 2: the endless test")
	var player: CharacterBody3D = area.player
	var fight: SomnarchFight = area.fight
	await _frames(60)
	_check(fight.lecture_hall.visible, "the arena becomes a lecture hall")
	_check(fight.copies.all(func(c): return c.visible), "it splits into three copies")
	_check(fight.copies.filter(func(c): return c.is_real).size() == 1, "only one of them is real")
	_check(fight.copies.all(func(c): return not c.masked and c.unmasked_model.visible), "the copies are Ren too")
	await _wait_for(400, func(): return _said("What if you fail?"))
	_check(_said("What if you fail?"), "each asks a question ('What if you fail?')")
	# Echo Call: the real one answers.
	var real: Somnarch = fight.real_copy()
	var heard := [false, false]
	real.echo_called.connect(func(): heard[0] = true)
	var fake: Somnarch = fight.copies.filter(func(c): return not c.is_real)[0]
	fake.echo_called.connect(func(): heard[1] = true)
	await _place(player, Vector3(0, 0.1, 12), 0)
	await _press_action("echo_call")
	await _wait_for(120, func(): return heard[0] and heard[1])
	_check(heard[0] and heard[1], "Echo Call reaches every copy (the real one answers with its own voice)")
	# A wrong guess.
	fight.clear_summons()
	await _face(player, fake.get_pulse_point(), 2.5)
	await _pulse_at(player, fake.get_pulse_point())
	await _frames(30)
	_check(fight.wrong_guesses == 1 and not fake.visible, "Pulsing a fake shatters it")
	_check(fight.summons_root.get_children().any(func(n): return n.scene_file_path.ends_with("echo.tscn")), "and wakes a wave of Echoes")
	for i in SomnarchFight.PHASE2_HITS:
		await _wait_for(300, func(): return fight.real_copy() != null and fight.real_copy().visible and fight.real_copy().scale.x > 0.9 and not fight._between)
		fight.clear_summons()
		var target: Somnarch = fight.real_copy()
		await _face(player, target.get_pulse_point(), 2.5)
		await _pulse_at(player, target.get_pulse_point())
		await _frames(5)
	_check(fight.rounds_won == SomnarchFight.PHASE2_HITS, "Pulse the real one, three rounds (%d)" % fight.rounds_won)
	await _press_through_dialogue(900, func(): return fight.phase == 3 and fight.is_active())
	_check(fight.phase == 3, "phase 3 (the endless sleep)")


func _test_phase_3_and_destroy(area: Node) -> void:
	print("\n[4-boss] Phase 3: the endless sleep, and the final choice (Destroy)")
	var player: CharacterBody3D = area.player
	var fight: SomnarchFight = area.fight
	GameState.masks_broken.clear()
	await _frames(150)
	_check(absf(area.get_node("Water").get_surface_y() - SomnarchFight.FLOOD_SURFACE) < 0.5, "the arena floods")
	_check(player.is_swimming, "Ren swims")
	_check(area.somnarch.global_position.y > 8.0, "it floats high above the throne")
	_check(player._flows.has(fight), "a whirlpool pulls at Ren")
	var air_before: float = player.air.value
	await _frames(60)
	_check(player.air.value < air_before, "Air drains")
	await _wait_for(600, func(): return fight._open_bubbles() > 0)
	_check(fight._open_bubbles() > 0, "an anchor bubble appears (none at first)")
	var bubble: Node3D = fight.summons_root.get_children().filter(func(n): return n.scene_file_path.ends_with("memory_bubble.tscn") and n.visible)[0]
	var strength := fight._strength()
	player.global_position = bubble.global_position - Vector3.UP
	await _wait_for(30, func(): return fight.anchors_heard > 0)
	_check(fight.anchors_heard == 1 and fight._strength() < strength, "it refills Air and weakens the current")
	_check(_said("(The alarm clock rings.)"), "the first one: the alarm clock rings")
	# Swim up to it.
	player.global_position = area.somnarch.global_position + Vector3(0, -0.8, 2.5)
	await _wait_for(60, func(): return not fight.is_active())
	_check(not fight.is_active() and GameState.has_flag("4-boss:reached"), "reaching it ends the fight")
	await _frames(20)
	_check(player.calm_water and player.air.drain_rate == 0.0, "the water freezes in place")
	_check(area.destroy_panel.visible and not area.hold_panel.visible, "a mask unbroken: only 'DESTROY IT.'")
	await _aim(player, area.destroy_panel.global_position)
	await _tap("interact")
	await _wait_for(60, func(): return GameState.ending == "normal")
	_check(GameState.ending == "normal", "Destroy it: the Normal Ending")
	_check(4 in GameState.anchors_collected, "ANCHOR 4: THE HEARTBEAT")
	var ending := await _wait_until_ending(300)
	_check(ending != null and ending.name == "Ending" and ending.ending == "normal", "the dream shatters: 4-end (normal)")
	await _wait_for(600, func(): return not is_instance_valid(ending) or ending.finished)
	_check(not is_instance_valid(ending) or ending.finished, "the Normal Ending plays to THE END")
	_check(_said("One thing at a time."), "'One thing at a time.'")


func _test_sleep_keeps_progress() -> void:
	print("\n[4-boss] Falling asleep mid-fight")
	var area := await _load_area("4-boss", 2)
	var player: CharacterBody3D = area.player
	var fight: SomnarchFight = area.fight
	await _frames(30)
	await _wait_for(300, func(): return fight.real_copy() != null and fight.real_copy().visible and not fight._between)
	fight.clear_summons()
	var target: Somnarch = fight.real_copy()
	await _face(player, target.get_pulse_point(), 2.5)
	await _pulse_at(player, target.get_pulse_point())
	await _frames(5)
	_check(fight.rounds_won == 1, "one round won")
	await _frames(120)
	player.fall_asleep()
	await _wait_for(300, func(): return not player._asleep)
	await _frames(60)
	_check(fight.is_active() and fight.phase == 2 and fight.rounds_won == 1, "asleep: phase 2 again, the round kept")
	_check(fight.copies.all(func(c): return c.visible), "the copies come back")


# --- The other choice and the endings -----------------------------------------------------

func _test_hold_and_true_ending() -> void:
	print("\n[4-boss] The final choice: Hold it (every mask broken)")
	GameState.anchors_collected.erase(4)
	var area := await _load_area("4-boss", 4)
	var player: CharacterBody3D = area.player
	await _frames(30)
	_check(area.destroy_panel.visible and area.hold_panel.visible, "every mask broken: 'DESTROY IT.' and 'HOLD IT.'")
	await _aim(player, area.hold_panel.global_position)
	await _tap("interact")
	await _wait_for(60, func(): return GameState.ending == "true")
	_check(GameState.ending == "true", "Hold it: the True Ending")
	_check(player.mote.visible, "Mote is whole again")
	var ending := await _wait_until_ending(300)
	_check(ending != null and ending.ending == "true", "4-end (true)")
	await _wait_for(900, func(): return not is_instance_valid(ending) or ending.finished)
	_check(GameState.has_flag("4-end:post_credits"), "the True Ending plays through the post-credits scene")
	_check(_said("...Ren?"), "Mara: '...Ren?'")


func _test_debug_starts() -> void:
	print("\n[4-boss] Debug starts")
	for start in [1, 2, 3]:
		var area := await _load_area("4-boss", start)
		await _frames(20)
		_check(area.fight.is_active() and area.fight.phase == start, "start %d: phase %d" % [start, start])
	var area := await _load_area("4-boss", 5)
	await _frames(20)
	_check(area.destroy_panel.visible and not area.hold_panel.visible, "start 5: the choice without 'Hold it'")
	var ending := await _load_area("4-end", 1)
	_check(ending.ending == "normal", "4-end start 1: the Normal Ending")
	ending = await _load_area("4-end", 2)
	_check(ending.ending == "true", "4-end start 2: the True Ending")


## With cutscene timing on: both endings run to the end without errors.
func _test_ending_scenes_play() -> void:
	print("\n[4-end] The endings at full length")
	for start in [1, 2]:
		GameState.clear_flags_with_prefix("4-end:")
		var ending := await _load_area("4-end", start)
		# (Mara's call is blocking dialogue: read it like a player.)
		await _press_through_dialogue(60 * 120, func(): return not is_instance_valid(ending) or ending.finished)
		await _frames(5)
		_check(get_tree().current_scene.name != "Ending", "%s plays to the end (then the main menu)" % ("the Normal Ending" if start == 1 else "the True Ending"))
		if start == 2:
			_check(GameState.has_flag("4-end:post_credits"), "post-credits: the paper fox on the desk")
