extends Node
## The shots taken by tests/screenshots.gd:
## [area, file name, eye position, point to look at, (optional) true = Dream Lens up].

const SHOTS := [
	["1-1", "1-1_square_from_bench", Vector3(-10, 0, 8), Vector3(0, 3, 0)],
	["1-1", "1-1_clock_tower", Vector3(-4, 0, 6), Vector3(0, 22, -20)],
	["1-1", "1-1_shed_and_crates", Vector3(4, 0, 4), Vector3(14, 1.5, 8)],
	["1-2", "1-2_lantern_street", Vector3(0, 0, 2), Vector3(0, 2, -30)],
	["1-2", "1-2_plaza_rooftops", Vector3(0, 0, -44), Vector3(0, 7, -67)],
	["1-2", "1-2_dark_alley", Vector3(0, 0, -66), Vector3(0, 1.5, -90)],
	["1-2", "1-2_house_close", Vector3(-2, 0, -1), Vector3(-5, 0.8, -5)],
	["1-2", "1-2_house_gable", Vector3(3, 0, -9), Vector3(8, 6.5, -16.5)],
	["1-3", "1-3_entry", Vector3(0, 0, 11), Vector3(-3, 3, 0)],
	["1-3", "1-3_west_walkway", Vector3(-9, 3.65, 5), Vector3(-9, 5, -8)],
	["1-3", "1-3_puzzle_landing", Vector3(8, 11.7, 9), Vector3(-6, 14, 9)],
	["1-3", "1-3_ramp_close", Vector3(-9, 3.65, 5), Vector3(-9, 3.65, 1)],
	["1-1", "lens_1-1_clock", Vector3(-4, 0, 6), Vector3(0, 22, -20), true],
	["1-2", "lens_1-2_shadow_off", Vector3(4.5, 0, -15.5), Vector3(3.2, 0.3, -19)],
	["1-2", "lens_1-2_shadow_on", Vector3(4.5, 0, -15.5), Vector3(3.2, 0.3, -19), true],
	["1-boss", "1-boss_arena_from_trapdoor", Vector3(0, 0, 10.5), Vector3(0, 2, -5)],
	["1-boss", "1-boss_sun_west", Vector3(0, 0, 6), Vector3(-50, 3, 12)],
	["1-boss", "lens_1-boss_sun", Vector3(0, 0, 6), Vector3(-50, 3, 12), true],
	["1-boss", "lens_1-boss_candle", Vector3(11, 0, 3), Vector3(14.2, 1.6, 3), true],
	["1-boss", "lens_1-boss_statue", Vector3(-5.5, 0, -9.5), Vector3(-10, 1.9, -10), true],
	["1-boss", "1-boss_lookout_town", Vector3(0, 0, 13.3), Vector3(0, -20, 34)],
	["2-1", "2-1_hallway_north", Vector3(0, 0, 11), Vector3(0, 1.5, -20)],
	["2-1", "2-1_hallway_south", Vector3(0, 0, -11), Vector3(0, 1.5, 20)],
	["2-1", "2-1_poster_and_2A", Vector3(0.9, 0, 11), Vector3(-2, 1.4, 5)],
	["2-1", "2-1_trophies_clock", Vector3(-1.2, 0, -1), Vector3(2, 1.9, -4)],
	["2-1", "lens_2-1_trophies", Vector3(-1.0, 0, -2.2), Vector3(1.5, 0.6, -4), true],
	["2-1", "2-1_locker", Vector3(-0.8, 0, 7.5), Vector3(1.6, 1.1, 5.25)],
	["2-2", "2-2_classroom_from_door", Vector3(-7, 0, 0.6), Vector3(0, 1.0, -12)],
	["2-2", "2-2_front_chalkboard", Vector3(-2, 0, -13.5), Vector3(0, 1.7, -22)],
	["2-2", "2-2_desk_pile", Vector3(-6.5, 0, -2.5), Vector3(0, 0.8, 1.2)],
	["2-3", "2-3_stairs_from_bottom", Vector3(0, 0, 2.5), Vector3(0, 3.5, -12)],
	["2-3", "2-3_flight2_from_landing", Vector3(0, 4.95, -12.5), Vector3(0, 7.5, -26)],
	["2-3", "2-3_final_exam_doors", Vector3(0, 9.9, -27.8), Vector3(0, 12, -32)],
	["2-1", "2-1_floor_close", Vector3(0, 0, 2), Vector3(0.3, 0, 0.8)],
	["2-boss", "2-boss_hall_from_doors", Vector3(0, 0, 12.5), Vector3(0, 2.5, -12)],
	["2-boss", "2-boss_tiers_close", Vector3(-9, 0, 4), Vector3(-14.5, 1.2, 6)],
	["1-boss", "1-boss_parapet_close", Vector3(0, 0, 10), Vector3(5, 0.5, 12.8)],
	["4-1", "4-1_loops_hallway", Vector3(200, 0, -2), Vector3(200, 1.5, -30)],
	["3-1", "3-1_house_outside", Vector3(0, 11, 18), Vector3(0, 3, 0)],
	["3-1", "3-1_living_room", Vector3(4, 0, 4), Vector3(-4, 1.5, -6)],
	["3-1", "3-1_fireplace", Vector3(0, 0, -3), Vector3(0, 1.5, -9.5)],
	["3-1", "3-1_lake_bed_close", Vector3(0, 4, 14), Vector3(3, 0, 10)],
	["3-2", "3-2_hallway", Vector3(0, 0, 1), Vector3(0, 1.5, -20)],
	["3-2", "3-2_mara_room", Vector3(-3, 0, -3.5), Vector3(-7, 1.2, -8)],
	["3-2", "3-2_kitchen", Vector3(3, 0, -9.5), Vector3(7, 0.8, -14.5)],
	["3-2", "3-2_porch", Vector3(-3, 0, -15.5), Vector3(-7, 1, -20.5)],
	["3-3", "3-3_stairs_from_bottom", Vector3(0, 0, 1), Vector3(0, 4, -10)],
	["3-3", "3-3_landing", Vector3(0, 6, -10), Vector3(0, 7.5, -14)],
	["3-boss", "3-boss_attic_from_hatch", Vector3(0, 0.5, 7), Vector3(0, 4, -8)],
	["3-boss", "3-boss_attic_roof", Vector3(-6, 1, 6), Vector3(-9.5, 5, -3)],
]


func _ready() -> void:
	var folder: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://screenshots"
	DirAccess.make_dir_recursive_absolute(folder)
	GameState.debug_skip_cutscenes = true
	get_window().size = Vector2i(1280, 720)
	for shot in SHOTS:
		if GameState.current_area != shot[0]:
			GameState.go_to_area(shot[0])
			if LoadingScreen.is_busy():
				await LoadingScreen.transition_finished
			await _frames(10)
		var player: Node = get_tree().get_first_node_in_group("player")
		player.global_position = shot[2]
		player.velocity = Vector3.ZERO
		await _frames(2)
		await Cutscene.look_at(player, shot[3], 0.01)
		if shot.size() > 4 and shot[4]:
			Input.action_press("lens")
			# The lens rises over real time (0.2 s), not frames.
			await get_tree().create_timer(0.5).timeout
		await _frames(30)
		var image := get_viewport().get_texture().get_image()
		image.save_png(folder.path_join(shot[1] + ".png"))
		print("saved ", shot[1])
		Input.action_release("lens")
	# The journal's Dialogue Log, with whatever Mote said during the shots.
	get_tree().get_first_node_in_group("player").get_node("Journal").open(1)
	await _frames(10)
	get_viewport().get_texture().get_image().save_png(folder.path_join("journal_log.png"))
	print("saved journal_log")
	get_tree().quit()


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
