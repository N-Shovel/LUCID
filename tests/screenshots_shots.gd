extends Node
## The shots taken by tests/screenshots.gd: [area, file name, eye position, point to look at].

const SHOTS := [
	["1-1", "1-1_square_from_bench", Vector3(-10, 0, 8), Vector3(0, 3, 0)],
	["1-1", "1-1_clock_tower", Vector3(-4, 0, 6), Vector3(0, 22, -20)],
	["1-1", "1-1_shed_and_crates", Vector3(4, 0, 4), Vector3(14, 1.5, 8)],
	["1-2", "1-2_lantern_street", Vector3(0, 0, 2), Vector3(0, 2, -30)],
	["1-2", "1-2_plaza_rooftops", Vector3(0, 0, -44), Vector3(0, 7, -67)],
	["1-2", "1-2_dark_alley", Vector3(0, 0, -66), Vector3(0, 1.5, -90)],
	["1-3", "1-3_entry", Vector3(0, 0, 11), Vector3(-3, 3, 0)],
	["1-3", "1-3_west_walkway", Vector3(-9, 3.65, 5), Vector3(-9, 5, -8)],
	["1-3", "1-3_puzzle_landing", Vector3(8, 11.7, 9), Vector3(-6, 14, 9)],
]


func _ready() -> void:
	var folder: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://screenshots"
	DirAccess.make_dir_recursive_absolute(folder)
	GameState.debug_skip_cutscenes = true
	get_window().size = Vector2i(1280, 720)
	for shot in SHOTS:
		if GameState.current_area != shot[0]:
			GameState.go_to_area(shot[0])
			await _frames(10)
		var player: Node = get_tree().get_first_node_in_group("player")
		player.global_position = shot[2]
		player.velocity = Vector3.ZERO
		await _frames(2)
		await Cutscene.look_at(player, shot[3], 0.01)
		await _frames(30)
		var image := get_viewport().get_texture().get_image()
		image.save_png(folder.path_join(shot[1] + ".png"))
		print("saved ", shot[1])
	# The journal's Dialogue Log, with whatever Mote said during the shots.
	get_tree().get_first_node_in_group("player").get_node("Journal").open(1)
	await _frames(10)
	get_viewport().get_texture().get_image().save_png(folder.path_join("journal_log.png"))
	print("saved journal_log")
	get_tree().quit()


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
