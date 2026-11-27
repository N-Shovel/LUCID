extends "res://tests/phase4a_checks.gd"
## The Phase 4b checks (reuses the helpers in phase4a_checks.gd). The whole Tide
## Keeper fight in order with real held keys and real E / F presses, then the
## closing, Anchor 3, Unlock, the test-room sealed door and the debug starts.


func _ready() -> void:
	GameState.debug_invincible = false
	GameState.grant_abilities_for_chapter(3)
	GameState.set_ability("echo_call", true)
	GameState.anchors_collected.erase(3)
	GameState.debug_skip_cutscenes = false
	var area := await _test_intro_and_phase_1()
	GameState.debug_skip_cutscenes = true
	await _test_phase_2(area)
	await _test_letting_go_and_closing(area)
	await _test_sealed_door_in_test_room()
	await _test_debug_starts()
	print("\nphase4b_test: %s (%d failures)" % ["PASSED" if _failures == 0 else "FAILED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _surface(area: Node) -> float:
	return area.water.get_surface_y()


func _bend_drain(area: Node, player: CharacterBody3D, drain: Node3D, from: Vector3) -> void:
	await _place(player, from, 0)
	player.drowsiness.value = 0.0
	var point: Vector3 = drain.global_position + Vector3.UP * (0.03 if drain.kind == Drain.Kind.GRATE else 0.5)
	await _aim(player, point)
	# Keep looking at it while E is held (a current may be pulling Ren around).
	await _hold("interact", 240, func():
		_look_now(player, point)
		return drain.is_open or not drain.visible)


## Turn the view to `point` this frame (what a player does with the mouse).
func _look_now(player: CharacterBody3D, point: Vector3) -> void:
	var to_point: Vector3 = point - player.camera.global_position
	player.rotation.y = atan2(-to_point.x, -to_point.z)
	player.head.rotation.x = atan2(to_point.y, Vector2(to_point.x, to_point.z).length())


func _test_intro_and_phase_1() -> Node:
	print("\n[3-boss] Intro and phase 1: the warm current")
	var area := await _load_area("3-boss")
	var player: CharacterBody3D = area.player
	var fight: TideKeeperFight = area.fight
	await _wait_for(200, func(): return player.is_in_cutscene())
	_check(player.is_in_cutscene(), "the intro starts while Ren floats in the still water")
	await _wait_for(400, func(): return DialogueManager._active_id == "ch3_boss_intro")
	_check(DialogueManager._active_id == "ch3_boss_intro", "'Little one. You came home. Stay...'")
	await _press_through_dialogue(1500, func(): return fight.is_active())
	_check(fight.is_active() and fight.phase == 1, "phase 1 starts after the intro")
	_check(player.hud.boss_bar.visible, "the boss bar shows the Keeper's hold (the water)")
	_check(absf(_surface(area) - 9.0) < 0.1, "the water is up to y 9 (an air pocket under the roof)")
	_check(not fight.drains[2].visible and not fight.drains[3].visible, "only the bathtub and sink drains so far")
	# A comfort current comes (Ren floating in the open water).
	await _place(player, Vector3(0, 3.0, 5.0), 0)
	await _wait_for(600, func(): return player._flows.has(fight))
	_check(player._flows.has(fight), "a comfort current pulls at Ren")
	_check(area.get_node("Current").visible, "and it can be seen (a warm glowing streak)")
	_check(not player.is_on_safe_ground(), "while it pulls, no cutscene can start")
	var drowsy_before: float = player.drowsiness.value
	await _frames(60)
	_check(player.drowsiness.value > drowsy_before, "it fills Drowsiness")
	# Bend the two drains.
	await _bend_drain(area, player, fight.drains[0], Vector3(-6.4, 0.3, 5.0))
	_check(fight.drains[0].is_open, "holding E opens the bathtub drain")
	await _frames(200)
	_check(_surface(area) < 7.5, "the water drops (surface %.1f)" % _surface(area))
	_check(keeper_sadness(area) > 0.1, "the Keeper grows sadder")
	await _bend_drain(area, player, fight.drains[1], Vector3(7.2, 0.3, 4.0))
	_check(fight.drains[1].is_open, "and the kitchen sink drain")
	await _press_through_dialogue(1500, func(): return fight.phase == 2 and fight.is_active())
	_check(fight.phase == 2, "two drains open: phase 2 (the pleading)")
	return area


func keeper_sadness(area: Node) -> float:
	return area.keeper.sadness


func _test_phase_2(area: Node) -> void:
	print("\n[3-boss] Phase 2: the pleading")
	var player: CharacterBody3D = area.player
	var fight: TideKeeperFight = area.fight
	await _settle()
	_check(player.speed_multiplier < 1.0, "the controls are slightly heavy")
	_check(fight.drains[2].visible and fight.drains[3].visible, "the basement grate and the rain gutter appear")
	_check(fight.fakes.all(func(f): return f.visible), "each with an illusion copy")
	_check(fight.illusions.all(func(f): return f.shown > 0.5), "Grandma and Mara appear (memory illusions)")
	# Bending an illusion drain: it just pops.
	await _bend_drain(area, player, fight.fakes[0], Vector3(6.0, 0.3, -5.6))
	await _frames(40)
	_check(not fight.fakes[0].visible and fight.open_count == 2, "Bending the fake grate only pops it")
	# Echo Call shows up the fake gutter.
	await _place(player, Vector3(7.0, 0.5, -3.0), 0)
	await _frames(10)
	OS.delay_msec(300)
	await _tap("echo_call")
	await _wait_for(120, func(): return not fight.fakes[1].visible)
	_check(not fight.fakes[1].visible, "Echo Call: the illusion gutter shimmers away")
	_check(fight.drains[3].visible, "the real one stays")
	# Walking into an illusion: a drain closes, the water rises.
	var before := fight.open_count
	var grandma: Node3D = fight.illusions[0]
	await _place(player, grandma.global_position + Vector3(0, 0.3, 2.5), 0)
	await _hold("move_forward", 200, func(): return fight.open_count < before)
	_check(fight.open_count == before - 1, "walking into Grandma's illusion closes a drain again")
	_check(fight.drains[1].bend_node.can_bend(), "(the sink can be Bent open again)")
	await _frames(150)
	_check(_surface(area) > 6.0, "and the water rises (surface %.1f)" % _surface(area))
	await _bend_drain(area, player, fight.drains[1], Vector3(7.2, 0.3, 4.0))
	_check(fight.drains[1].is_open, "reopened the sink")
	await _bend_drain(area, player, fight.drains[2], Vector3(-6.0, 0.3, -5.6))
	_check(fight.drains[2].is_open, "the basement grate")
	await _bend_drain(area, player, fight.drains[3], Vector3(-8.4, 0.3, -4.5))
	_check(fight.drains[3].is_open, "the rain gutter")
	await _wait_for(300, func(): return GameState.has_flag("3-boss:drained"))
	_check(GameState.has_flag("3-boss:drained"), "all four open: the water drains away")


func _test_letting_go_and_closing(area: Node) -> void:
	print("\n[3-boss] Phase 3, the goodbye, Anchor 3 and Unlock")
	var player: CharacterBody3D = area.player
	await _frames(240)
	_check(_surface(area) < 0.5, "the water is nearly gone (surface %.1f)" % _surface(area))
	_check(area.keeper.lying, "the Tide Keeper lies on the floor")
	_check(area.keeper._struggle > 0.0, "it heaves for breath on the floor")
	_check(player.speed_multiplier == 1.0, "the heavy controls are gone")
	await _place(player, Vector3(0, 0.1, 3.0), 0)
	await _hold("move_forward", 200, func(): return area.keeper.interactable.enabled)
	_check(area.keeper.interactable.enabled, "walking up to it: 'Say goodbye.'")
	await _aim(player, area.keeper.get_face_position())
	await _tap("interact")
	await _wait_for(120, func(): return GameState.has_flag("3-boss:defeated"))
	_check(GameState.has_flag("3-boss:defeated"), "goodbye: it becomes rain that falls upward")
	_check(not area.keeper.visible or area.keeper.collision_layer == 0, "the Keeper is gone")
	_check(_surface(area) < -20.0, "the house is dry")
	_check(area.key.visible, "the front door key glows where it lay")
	await _aim(player, area.key.global_position + Vector3.UP * 0.3)
	await _tap("interact")
	await _frames(10)
	_check(3 in GameState.anchors_collected, "ANCHOR 3: THE FRONT DOOR KEY")
	_check(GameState.has_ability("unlock"), "new ability: Unlock")
	_check(not player.mote.visible, "Mote has dissolved into paper scraps")
	_check(area.exit_door.visible and area.exit_door.sealed, "a glowing keyhole in the attic's end wall")
	await _place(player, Vector3(0, 0.1, -8.0), 0)
	await _aim(player, area.exit_door.global_position + Vector3.UP * 1.2)
	await _tap("interact")
	await _wait_for(200, func(): return area.exit_door.is_open)
	_check(area.exit_door.is_open, "Unlock (tap E): a door appears and opens onto a starry void")
	await _hold("move_forward", 300, func(): return GameState.current_area == "4-1")
	await _frames(30)
	_check(GameState.current_area == "4-1", "through it: Chapter 4")


func _test_sealed_door_in_test_room() -> void:
	print("\n[Test room] The Unlock station")
	var area := await _load_area("0-test")
	var player: CharacterBody3D = area.get_node("Player")
	var door: SealedDoor = area.get_node("SealedDoor")
	await _frames(5)
	GameState.set_ability("unlock", false)
	await _place(player, Vector3(-14, 0.1, 14.0), 0)
	await _aim(player, door.global_position + Vector3.UP * 1.2)
	await _tap("interact")
	await _frames(30)
	_check(door.sealed and not door.is_open, "without Unlock the door stays sealed")
	GameState.set_ability("unlock", true)
	DialogueManager.stop()
	await _place(player, Vector3(-14, 0.1, 14.0), 0)
	await _aim(player, door.global_position + Vector3.UP * 1.2)
	await _tap("interact")
	await _wait_for(120, func(): return door.is_open)
	_check(door.is_open, "with Unlock it opens")


func _test_debug_starts() -> void:
	print("\n[3-boss] Debug starts")
	GameState.anchors_collected.erase(3)
	var area := await _load_area("3-boss", 2)
	await _frames(10)
	_check(area.fight.phase == 2 and area.fight.open_count == 2, "start 2: phase 2, two drains open")
	area = await _load_area("3-boss", 3)
	await _frames(10)
	_check(area.keeper.lying and area.fight.open_count == 4, "start 3: drained, the Keeper lying down")
	area = await _load_area("3-boss", 4)
	await _frames(10)
	_check(area.key.visible and not area.keeper.visible, "start 4: the closing, the key on the floor")
