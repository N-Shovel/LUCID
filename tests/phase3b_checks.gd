extends Node
## The Phase 3b checks. Started by tests/phase3b_test.gd (see there for how to run).
## Echo Call, then the whole Examiner fight in order (intro, the three phases,
## defeat, the phone, the flood), then the debug starts and falling asleep.

var _failures := 0


func _ready() -> void:
	GameState.debug_skip_cutscenes = true
	await _test_echo_call()
	await _test_intro_and_phase_1()
	await _test_phase_2()
	await _test_phase_3()
	await _test_closing_and_anchor()
	await _test_debug_starts()
	await _test_falling_asleep_keeps_progress()
	print("\nphase3b_test: %s (%d failures)" % ["PASSED" if _failures == 0 else "FAILED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


# --- Helpers (same as phase2b_checks.gd) ---------------------------------------------

func _check(condition: bool, description: String) -> void:
	if condition:
		print("  ok    ", description)
	else:
		_failures += 1
		printerr("  FAIL  ", description)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _load_area(area_id: String) -> Node:
	GameState.go_to_area(area_id)
	await _frames(3)
	return get_tree().current_scene


func _pump_dialogue(max_frames: int, done: Callable) -> void:
	for i in max_frames:
		if done.call():
			return
		if DialogueManager.is_active():
			DialogueManager.advance()
		await get_tree().physics_frame


func _wait_for(max_frames: int, done: Callable) -> void:
	for i in max_frames:
		if done.call():
			return
		await get_tree().physics_frame


func _place(player: Node3D, position: Vector3, yaw_degrees: float) -> void:
	await _pump_dialogue(600, func(): return not DialogueManager.is_active() or not DialogueManager._blocking)
	while player._asleep:
		await get_tree().physics_frame
	await _frames(20)
	OS.delay_msec(300)
	player.global_position = position
	player._fall_start_y = position.y
	player.rotation.y = deg_to_rad(yaw_degrees)
	player.head.rotation.x = 0.0
	player.velocity = Vector3.ZERO


## A real key press of an action (through _unhandled_input, like the keyboard).
func _press(action: String) -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().process_frame
	await _frames(2)


## A REAL Pulse at `point` (only the cooldown is skipped).
func _real_pulse(player: Node3D, point: Vector3) -> void:
	await Cutscene.look_at(player, point, 0.02)
	player.pulse._cooldown_left = 0.0
	await _press("pulse")


# --- Echo Call ------------------------------------------------------------------------

func _test_echo_call() -> void:
	print("\n[Echo Call] F: call out, hidden platforms answer")
	GameState.grant_abilities_for_chapter(2)
	var area := await _load_area("0-test")
	var player: CharacterBody3D = area.get_node("Player")
	await _frames(5)
	# (The test room switches every ability on; start without Echo Call.)
	GameState.set_ability("echo_call", false)
	await _frames(2)
	var platform: Node3D = area.get_node("HiddenPlatforms/Step1")
	_check(not platform.mesh.visible, "a hidden platform can't be seen")
	_check(not player.hud.echo_call_row.visible, "no Echo Call bar before Anchor 2")
	await _press("echo_call")
	await _frames(60)
	_check(not platform.revealed, "without the ability, F does nothing")
	GameState.set_ability("echo_call", true)
	await _frames(2)
	_check(player.hud.echo_call_row.visible, "with it, the HUD shows the Echo Call bar")
	var rings_before := area.get_children().filter(func(n): return n is MeshInstance3D and n.mesh is TorusMesh).size()
	await _press("echo_call")
	_check(player.echo_call.readiness() < 0.1, "F calls out (then it has to recharge)")
	var rings := area.get_children().filter(func(n): return n is MeshInstance3D and n.mesh is TorusMesh).size()
	_check(rings > rings_before, "a ripple spreads out from Ren")
	await _frames(90)
	_check(platform.revealed and platform.mesh.visible, "the call reaches the hidden platform: it shows itself")
	_check(platform.get_node("CollisionShape3D").shape is BoxShape3D, "and it's solid (always was)")
	await _frames(int(platform.reveal_seconds * 60) + 120)
	_check(not platform.revealed, "it fades again after %d s" % int(platform.reveal_seconds))


# --- The Examiner ------------------------------------------------------------------

func _test_intro_and_phase_1() -> void:
	print("\n[2-boss] Intro and phase 1: the pop quiz")
	GameState.debug_skip_cutscenes = false
	GameState.debug_invincible = false
	GameState.clear_flags_with_prefix("2-boss:")
	GameState.grant_abilities_for_chapter(2)
	GameState.set_drowsiness_floor(0.0)
	var area := await _load_area("2-boss")
	var player: CharacterBody3D = area.player
	var fight: ExaminerFight = area.fight
	var examiner: Node3D = area.examiner
	await _wait_for(60, func(): return player.is_in_cutscene())
	_check(player.is_in_cutscene(), "the intro cutscene starts on arrival")
	_check(examiner.collapsed, "it starts as a heap of desks")
	# It rises out of the heap (about 4 s) before it speaks.
	await _wait_for(480, func(): return DialogueManager.is_active())
	_check(not examiner.collapsed, "the Examiner rises out of the heap")
	_check(DialogueManager._active_id == "ch2_boss_intro", "the Examiner: 'REN ALVAREZ. You are late...'")
	await _pump_dialogue(1200, func(): return fight.is_active())
	OS.delay_msec(300)
	_check(GameState.has_flag("2-boss:intro") and fight.phase == 1, "after the intro, phase 1 starts")
	_check(GameState.objective.begins_with("Pulse the answer sheets into its face (0/4)"), "objective: the answer sheets (got '%s')" % GameState.objective)
	_check(player.hud.boss_bar.visible and player.hud.boss_name.text == "The Examiner", "boss bar shows 'The Examiner'")
	_check(fight.sheets().all(func(s): return s.is_orbiting()), "four answer sheets orbit it")
	GameState.debug_skip_cutscenes = true

	# Question marks and red ink arrive.
	await _frames(420)
	var questions := fight.hazards().filter(func(n): return n.has_method("launch_toward"))
	var inks := fight.hazards().filter(func(n): return n.has_method("contains"))
	_check(questions.size() > 0, "it throws question marks (%d)" % questions.size())
	_check(inks.size() > 0, "it slams red-ink Xs (%d)" % inks.size())
	if not questions.is_empty():
		var q: Node3D = questions[0]
		var flat := Vector3(q.velocity.x, 0.0, q.velocity.z)
		_check(flat.length() < 5.0, "question marks are slow (%.1f m/s)" % flat.length())
	# A question mark hit.
	fight.clear_summons()
	await _frames(30)
	player.drowsiness.value = 0.0
	var question: Node3D = load("res://scenes/bosses/question_mark.tscn").instantiate()
	question.position = player.global_position + Vector3(0, 1.0, -2.0)
	area.get_node("Summons").add_child(question)
	question.launch_toward(player.global_position)
	await _frames(40)
	_check(player.drowsiness.value > 8.0, "a question mark hit adds Drowsiness (%.0f)" % player.drowsiness.value)
	# Bouncing off the wall.
	var bouncer: Node3D = load("res://scenes/bosses/question_mark.tscn").instantiate()
	bouncer.position = Vector3(12.5, 1.2, 0)
	area.get_node("Summons").add_child(bouncer)
	bouncer.launch_toward(Vector3(20, 1.2, 0))
	await _frames(30)
	_check(is_instance_valid(bouncer) and bouncer.velocity.x < 0.0, "question marks bounce off the wall")
	# Red ink: a faint X first, then wet ink that fills Drowsiness.
	player.drowsiness.value = 0.0
	var ink: Node3D = load("res://scenes/bosses/ink_mark.tscn").instantiate()
	ink.position = Vector3(player.global_position.x, 0, player.global_position.z)
	area.get_node("Summons").add_child(ink)
	await _frames(20)
	_check(not ink.is_wet and is_zero_approx(player.drowsiness.value), "the X shows before the ink lands (no harm yet)")
	await _frames(80)
	_check(ink.is_wet and player.drowsiness.value > 3.0, "standing in the wet ink fills Drowsiness (%.0f)" % player.drowsiness.value)
	fight.clear_summons()
	player.drowsiness.value = 0.0
	GameState.debug_invincible = true

	# Pulsing the Examiner itself does nothing.
	await _place(player, examiner.global_position + Vector3(0, 0, 4.0), 0)
	await _real_pulse(player, examiner.get_pulse_point())
	_check(fight.hits == 0, "a real Pulse at the Examiner itself does nothing")
	_check(fight._tips_given.has("ch2_boss_pulse_tip"), "(it did reach it: Mote says to hit the sheets)")

	# Real Pulses at the answer sheets.
	for i in ExaminerFight.SHEET_HITS:
		# (Lambdas capture variables by value, so look the sheet up afterwards.)
		await _wait_for(400, func(): return fight.sheets().any(func(s): return s.is_orbiting()))
		var orbiting := fight.sheets().filter(func(s): return s.is_orbiting())
		var sheet: Node3D = orbiting[0] if not orbiting.is_empty() else null
		if sheet == null:
			_check(false, "an answer sheet is orbiting")
			return
		var out: Vector3 = sheet.global_position - examiner.global_position
		out.y = 0.0
		var spot: Vector3 = sheet.global_position + out.normalized() * 2.5
		player.global_position = Vector3(spot.x, 0.0, spot.z)
		player.velocity = Vector3.ZERO
		await _frames(1)
		await _real_pulse(player, sheet.global_position)
		if i == 0:
			_check(sheet.state == sheet.State.FLYING, "a pulsed sheet flies at the Examiner's face by itself")
		await _wait_for(90, func(): return fight.hits > i or fight.phase != 1)
		if i == 0:
			_check(fight.hits == 1, "it hits the face: 1 hit")
			var fracture = examiner.face.get_instance_shader_parameter("fracture")
			_check(fracture is float and is_equal_approx(fracture, 0.2), "the first hit starts a fracture in the grade circle")
			_check(player.hud.boss_progress.value < 1.0, "the boss bar goes down")
	await _wait_for(120, func(): return fight.phase == 2)
	_check(fight.phase == 2, "four hits end phase 1")
	_check(is_equal_approx(fight.health, 0.4), "the bar is at 40%% (%.2f)" % fight.health)


func _test_phase_2() -> void:
	print("\n[2-boss] Phase 2: comparison (the Mara-Echo)")
	var area := get_tree().current_scene
	var player: CharacterBody3D = area.player
	var fight: ExaminerFight = area.fight
	var mara: CharacterBody3D = area.mara_echo
	await _wait_for(240, func(): return fight.is_active() and fight.phase == 2)
	_check(mara.visible and mara.state == mara.State.MIRROR, "the Mara-Echo appears")
	_check(fight.sheets().all(func(s): return not s.visible), "the answer sheets are gone")
	await _frames(60)
	_check(fight.hazards().is_empty(), "the Examiner only watches (no hazards)")
	await _place(player, Vector3(0, 0, 9), 180)
	mara.global_position = Vector3(0, 0, 12)
	player.drowsiness.value = 0.0
	GameState.debug_invincible = false
	await _frames(2)
	# Pulse passes right through it, and it pulses back, bigger.
	await _real_pulse(player, mara.get_pulse_point())
	_check(fight.mara_attacks == 1, "Ren's Pulse reaches it...")
	_check(mara.visible and mara.state == mara.State.MIRROR, "...and passes right through it")
	await _frames(25)
	var pushed := Vector2(player.velocity.x, player.velocity.z).length()
	_check(pushed > 3.0, "it pulses back and shoves Ren (%.1f m/s)" % pushed)
	_check(is_zero_approx(player.drowsiness.value), "but it doesn't hurt (no Drowsiness)")
	# Moving: it keeps its distance (faster than Ren).
	await _frames(60)
	Input.action_press("move_forward")
	await _frames(60)
	Input.action_release("move_forward")
	var distance := mara.global_position.distance_to(player.global_position)
	_check(distance > 3.5, "walking at it, it backs off and keeps its distance (%.1f m)" % distance)
	# Standing still: it approaches, stops, does nothing, and fades.
	await _wait_for(600, func(): return mara.state == mara.State.CALM)
	_check(mara.state == mara.State.CALM, "Ren stands still: it walks up to Ren and stops")
	_check(mara.global_position.distance_to(player.global_position) < 2.5, "right next to Ren (%.1f m)" % mara.global_position.distance_to(player.global_position))
	_check(is_zero_approx(player.drowsiness.value), "and does nothing")
	await _wait_for(400, func(): return fight.phase == 3 or not fight.is_active())
	_check(not mara.visible, "it fades away")
	_check(fight._tips_given.has("ch2_boss_mara_hint") or fight.phase_time < 30.0, "(Mote's hint only comes after ~30 s)")


func _test_phase_3() -> void:
	print("\n[2-boss] Phase 3: the final question")
	var area := get_tree().current_scene
	var player: CharacterBody3D = area.player
	var fight: ExaminerFight = area.fight
	var examiner: Node3D = area.examiner
	var question: Node3D = examiner.question
	await _wait_for(240, func(): return fight.is_active() and fight.phase == 3)
	_check(fight.phase == 3, "phase 3 starts")
	_check(not examiner.grade.visible and examiner.face.get_instance_shader_parameter("fracture") == 1.0,
		"its face is fully cracked and the grade is gone")
	_check(examiner.scale.x > 1.2, "it towers over Ren (scale %.2f)" % examiner.scale.x)
	_check(question.is_asking() and question.label.text == "ARE YOU GOOD ENOUGH?", "'ARE YOU GOOD ENOUGH?' floats in front of it")
	_check(area.get_node("YesPanel").visible and area.get_node("NoPanel").visible, "the YES and NO panels light up")
	GameState.debug_invincible = true
	await _frames(400)
	var kinds := {}
	for node in fight.hazards():
		kinds[node.get_script().resource_path.get_file()] = true
	_check(kinds.has("question_mark.gd") and kinds.has("ink_mark.gd") and kinds.has("thrown_desk.gd"), "the storm: question marks, red ink and thrown desks (%s)" % ", ".join(kinds.keys()))
	# A thrown desk lands on Ren.
	GameState.debug_invincible = false
	fight.clear_summons()
	await _place(player, Vector3(0, 0, 8), 180)
	player.drowsiness.value = 0.0
	var desk: Node3D = load("res://scenes/bosses/thrown_desk.tscn").instantiate()
	area.get_node("Summons").add_child(desk)
	desk.throw(examiner.global_position + Vector3.UP * 7.0, Vector3(0, 0, 8))
	await _frames(120)
	_check(player.drowsiness.value > 10.0, "a thrown desk landing on Ren adds Drowsiness (%.0f)" % player.drowsiness.value)
	GameState.debug_invincible = true

	# The YES panel: a trap.
	var yes: Node3D = area.get_node("YesPanel")
	await _place(player, Vector3(-2, 0, 8), 0)
	await Cutscene.look_at(player, yes.global_position, 0.02)
	await _frames(3)
	_check(player.aim.target.get("interactable") == yes.interactable, "aim at YES: [E] Answer \"YES\" (from %.0f m)" % player.global_position.distance_to(yes.global_position))
	var health_before := fight.health
	var level_before := fight.storm_level
	yes.interactable.interact(player)
	await _frames(5)
	_check(fight.health > health_before + 0.15, "answering YES heals it (%.2f -> %.2f)" % [health_before, fight.health])
	_check(fight.storm_level == level_before + 1, "and makes the storm stronger (level %d)" % fight.storm_level)

	# Notice the question through the lens: Lucidity fills.
	player.lucidity.value = 0.0
	await Cutscene.look_at(player, question.global_position, 0.02)
	await _frames(2)
	_check(not player.aim.target.has("dream_error"), "without the lens, the question isn't noticeable")
	Input.action_press("lens")
	await _frames(30)
	_check(player.aim.target.get("dream_error") == question.dream_error, "through the lens, the question is a dream error")
	await _wait_for(90, func(): return question.dream_error.is_noticed)
	Input.action_release("lens")
	_check(question.dream_error.is_noticed and player.lucidity.is_full(), "noticing it fills Lucidity completely")
	await _frames(40)
	_check(not question.label.visible, "the question dissolves")
	_check(GameState.objective.begins_with("Walk through the storm"), "objective: get to its base (got '%s')" % GameState.objective)

	# A full-power Dawnbreak from far away does nothing; at its base it hits.
	await _place(player, Vector3(0, 0, 11), 0)
	player.lucidity.value = player.lucidity.max_value
	player.dawnbreak._cooldown_left = 0.0
	health_before = fight.health
	await _press("dawnbreak")
	_check(is_equal_approx(fight.health, health_before), "from the doorway it doesn't reach (%.2f)" % fight.health)
	await _place(player, examiner.global_position + Vector3(0, 0, 4.5), 0)
	player.lucidity.value = 50.0
	player.dawnbreak._cooldown_left = 0.0
	await _press("dawnbreak")
	_check(is_equal_approx(fight.health, health_before), "at its base, a normal Dawnbreak isn't enough")
	_check(fight._tips_given.has("ch2_boss_not_full"), "(Mote: fill your Lucidity first)")
	player.lucidity.value = player.lucidity.max_value
	player.dawnbreak._cooldown_left = 0.0
	await _press("dawnbreak")
	_check(fight.health < health_before - 0.3, "a full-power Dawnbreak at its base hits hard (%.2f -> %.2f)" % [health_before, fight.health])
	_check(fight.is_active() and question.is_asking(), "healed by the YES, it survives and asks again")
	# Notice again (through the lens) and finish it.
	await Cutscene.look_at(player, question.global_position, 0.02)
	Input.action_press("lens")
	await _wait_for(120, func(): return question.dream_error.is_noticed)
	Input.action_release("lens")
	await _frames(30)
	_check(player.lucidity.is_full(), "noticing it again refills Lucidity")
	player.dawnbreak._cooldown_left = 0.0
	await _press("dawnbreak")
	await _wait_for(60, func(): return not fight.is_active())
	_check(fight.health <= 0.001 and not fight.is_active(), "the second full-power Dawnbreak defeats it")
	_check(fight.hazards().is_empty() or fight.hazards().all(func(n): return n.is_queued_for_deletion() or n.has_method("burn_out")), "the storm stops")


func _test_closing_and_anchor() -> void:
	print("\n[2-boss] Closing, Anchor 2 and the flood")
	var area := get_tree().current_scene
	var player: CharacterBody3D = area.player
	var phone: Node3D = area.phone
	await _wait_for(240, func(): return phone.interactable.enabled)
	_check(area.examiner.get_node("BlankPaper").visible and area.examiner.body_shape.disabled, "it collapsed into desks and blank paper")
	_check(not area.examiner.ink.visible or area.examiner.ink.scale.y < 0.5, "the red ink drains away")
	_check(phone.visible and phone.interactable.enabled, "a phone buzzes in the rubble")
	_check(not player.hud.boss_bar.visible, "the boss bar is gone")
	GameState.set_drowsiness_floor(20.0)
	GameState.set_ability("echo_call", false)
	await _place(player, area.get_node("Markers/PhoneSpot").global_position, 0)
	await Cutscene.look_at(player, phone.global_position + Vector3.UP * 0.3, 0.02)
	await _frames(3)
	_check(player.aim.target.get("interactable") == phone.interactable, "aim at it: [E] Dig out the phone")
	player.aim.target["interactable"].interact(player)
	await _frames(10)
	_check(GameState.has_ability("echo_call") and 2 in GameState.anchors_collected, "ANCHOR 2 acquired: Echo Call unlocked")
	_check(is_zero_approx(GameState.drowsiness_floor), "the Anchor resets the Drowsiness floor")
	_check(player.hud.anchor_banner.modulate.a > 0.2 and "THE PHONE" in player.hud.get_node("%AnchorTitle").text, "the Anchor banner shows THE PHONE")
	await _wait_for(120, func(): return GameState.objective == "Try Echo Call [F]")
	_check(GameState.objective == "Try Echo Call [F]", "Mote has Ren try Echo Call")
	await _frames(10)
	await _press("echo_call")
	await _frames(60)
	_check(area.water_seep.visible, "the echo comes back from the doors: water seeps in")
	await _wait_for(300, func(): return GameState.current_area == "3-1")
	_check(GameState.current_area == "3-1" and GameState.has_flag("2-boss:done"), "the water rises: on to Chapter 3")
	await _frames(5)


func _test_debug_starts() -> void:
	print("\n[2-boss] Debug starts, and the cutscenes played in full")
	var labels: Array = DebugMenu.area_list.get_children().map(func(n): return n.text if n is Button else "")
	var starts := []
	var boss_index := labels.find(labels.filter(func(t): return t.begins_with("2-boss"))[0])
	for i in range(boss_index + 1, labels.size()):
		if not labels[i].begins_with("        >"):
			break
		starts.append(labels[i])
	_check(starts.size() == 4, "the debug menu lists 4 Examiner starts (%d)" % starts.size())
	_check(not "(placeholder)" in labels[boss_index], "2-boss is no longer a placeholder")
	# Phase 3 directly.
	GameState.debug_skip_cutscenes = false
	GameState.debug_boss_start = 3
	var area := await _load_area("2-boss")
	await _frames(10)
	_check(area.fight.phase == 3 and area.fight.hits == 4 and is_equal_approx(area.fight.health, 0.4), "'Phase 3' start: phase 3, 4 hits done, 40% left")
	_check(area.examiner.question.is_asking(), "and the question is asked")
	# Phase 2 -> 3 cutscene in full (not skipped).
	GameState.debug_boss_start = 2
	area = await _load_area("2-boss")
	await _frames(10)
	_check(area.fight.phase == 2 and area.mara_echo.visible, "'Phase 2' start: the Mara-Echo is there")
	area.fight._win(2)
	await _wait_for(60, func(): return area.player.is_in_cutscene())
	_check(area.player.is_in_cutscene(), "the phase 3 cutscene plays")
	await _pump_dialogue(1500, func(): return area.fight.is_active())
	_check(area.fight.phase == 3 and area.examiner.scale.x > 1.2, "after it, phase 3 starts (it towers: %.2f)" % area.examiner.scale.x)
	# Phase 1 -> 2 cutscene in full.
	GameState.debug_boss_start = 1
	area = await _load_area("2-boss")
	await _frames(10)
	area.fight.hits = 3
	area.fight._win(1)
	await _wait_for(60, func(): return area.player.is_in_cutscene())
	_check(area.player.is_in_cutscene(), "the phase 2 cutscene plays")
	await _pump_dialogue(1500, func(): return area.fight.is_active())
	_check(area.fight.phase == 2 and area.mara_echo.visible, "after it, phase 2 starts with the Mara-Echo")
	# Defeated: straight to the phone.
	GameState.debug_skip_cutscenes = true
	GameState.debug_boss_start = 4
	area = await _load_area("2-boss")
	await _frames(120)
	_check(area.phone.interactable.enabled and area.examiner.get_node("BlankPaper").visible, "'Defeated' start: the heap, and the phone buzzing")


func _test_falling_asleep_keeps_progress() -> void:
	print("\n[2-boss] Falling asleep mid-fight")
	GameState.debug_skip_cutscenes = true
	GameState.debug_invincible = false
	GameState.debug_boss_start = 1
	var area := await _load_area("2-boss")
	await _frames(10)
	var player: CharacterBody3D = area.player
	area.fight.hits = 2
	area.fight.health = 0.7
	await _frames(200)
	player.fall_asleep()
	await _wait_for(200, func(): return not player._asleep)
	await _frames(10)
	_check(area.fight.is_active() and area.fight.phase == 1, "after waking up, phase 1 starts over")
	_check(area.fight.hits == 2 and is_equal_approx(area.fight.health, 0.7), "with the hits already made")
	_check(player.global_position.distance_to(area.ENTRY) < 1.0, "back at the doors")
	GameState.set_drowsiness_floor(0.0)
