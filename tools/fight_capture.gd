extends SceneTree
## Records a boss fight in action, as the player sees it: loads a boss area at a
## debug start (cutscenes skipped, Ren invincible), keeps Ren standing a few
## meters away looking at the boss, and lets the fight run. Needs a window.
##   Godot_v4.7.2-stable_win64_console.exe --path . --resolution 960x540 --fixed-fps 30
##       -s res://tools/fight_capture.gd -- <clip> <folder>
## <clip> is one of the keys of CLIPS. It writes <folder>/<clip>.rgb (raw 480x270
## RGB frames at 10 per second; tools/frames_to_gif.py turns them into a GIF)
## and <folder>/<clip>_sheet.png (8 frames, for a quick look).
## Add --write-movie <folder>/<clip>.avi for a full-size video as well.

## clip: [area, debug start, boss property on the area script, distance (m),
##        seconds, [[time, action], ...] (actions: "dawnbreak", "pulse"),
##        optional: Ren's height relative to the boss (null = where Ren is),
##        optional: degrees to walk around the boss from where Ren came in].
const CLIPS := {
	"lamplighter": ["1-boss", 2, "lamplighter", 6.0, 12.0, []],
	"examiner": ["2-boss", 3, "examiner", 11.0, 12.0, []],
	"tide_keeper": ["3-boss", 1, "keeper", 8.0, 10.0, [], 0.5, 35.0],
	"tide_keeper_end": ["3-boss", 3, "keeper", 9.0, 8.0, [], 0.5, 70.0],
	"somnarch": ["4-boss", 1, "somnarch", 7.0, 12.0, [[4.0, "dawnbreak"], [5.0, "pulse"], [6.0, "pulse"]]],
	"somnarch_copies": ["4-boss", 2, "somnarch", 9.0, 12.0, []],
	"somnarch_flood": ["4-boss", 3, "somnarch", 4.5, 8.0, [], -1.2],
	# Story clips (debug start 0 = the intro cutscene plays; dialogue auto-advances).
	# Distance -1: Ren stays where the area put them.
	"somnarch_choice": ["4-boss", 4, "somnarch", -1.0, 4.0, []],
	"examiner_intro": ["2-boss", 0, "examiner", 0.0, 12.0, []],
	"somnarch_intro": ["4-boss", 0, "somnarch", 0.0, 22.0, []],
}


func _init() -> void:
	process_frame.connect(_run, CONNECT_ONE_SHOT)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var clip: String = args[0] if args.size() > 0 else "examiner"
	var out: String = args[1] if args.size() > 1 else OS.get_user_data_dir()
	var setup: Array = CLIPS[clip]
	# Autoloads aren't known by name in a SceneTree script: fetch it.
	var gs = root.get_node("GameState")
	# A story clip (distance 0) plays the intro cutscene instead of a fight phase.
	var story: bool = setup[3] == 0.0
	gs.debug_skip_cutscenes = not story
	gs.debug_invincible = true
	gs.grant_abilities_for_chapter(int(setup[0].left(1)))
	gs.debug_boss_start = setup[1]
	gs.go_to_area(setup[0])
	# The area loads over a few frames.
	for i in 300:
		await process_frame
		if current_scene and current_scene.get("player") and i > 20:
			break
	var area := current_scene
	var player: CharacterBody3D = area.player
	var boss: Node3D = area.get(setup[2])
	# Stand where Ren came in, `distance` meters from the boss.
	var away := player.global_position - boss.global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.5 else Vector3.BACK
	if setup.size() > 7:
		away = away.rotated(Vector3.UP, deg_to_rad(setup[7]))
	var height: float = player.global_position.y
	if setup.size() > 6 and setup[6] != null:
		height = boss.global_position.y + setup[6]
	var spot: Vector3 = Vector3(boss.global_position.x, height, boss.global_position.z) + away * setup[3]
	if setup[3] < 0.0:
		spot = player.global_position
	var actions: Array = setup[5].duplicate()
	var frames: Array[Image] = []
	var time := 0.0
	var next_shot := 0.5
	# A new output folder (e.g. C:\new_clips) must exist before the file opens, or `raw` is null.
	DirAccess.make_dir_recursive_absolute(out)
	var raw := FileAccess.open(out.path_join(clip + ".rgb"), FileAccess.WRITE)
	var tick := 0
	while time < setup[4]:
		await physics_frame
		time += 1.0 / Engine.physics_ticks_per_second
		if not is_instance_valid(player):
			break
		if story:
			# The cutscene moves the camera; just click through the lines.
			var dialogue = root.get_node("DialogueManager")
			if dialogue.is_active() and tick % 75 == 74:
				dialogue.advance()
			tick += 1
			_grab(raw, tick)
			continue
		if setup[3] >= 0.0:
			player.global_position = spot
			player.velocity = Vector3.ZERO
		player.drowsiness.value = 0.0
		_look(player, _target(boss))
		if not actions.is_empty() and time >= actions[0][0]:
			var action: String = actions.pop_front()[1]
			if action == "dawnbreak":
				player.dawnbreak._cooldown_left = 0.0
			else:
				player.pulse._cooldown_left = 0.0
			Input.action_press(action)
			await process_frame
			await process_frame
			Input.action_release(action)
		tick += 1
		_grab(raw, tick)
		if time >= next_shot and frames.size() < 8:
			next_shot += setup[4] / 8.0
			var image := root.get_texture().get_image()
			image.resize(image.get_width() / 2, image.get_height() / 2)
			frames.append(image)
	raw.close()
	_save_sheet(frames, out.path_join(clip + "_sheet.png"))
	quit()


## Every third physics tick (10 frames a second at --fixed-fps 30): one raw frame.
func _grab(raw: FileAccess, tick: int) -> void:
	if tick % (Engine.physics_ticks_per_second / 10) != 0:
		return
	var frame := root.get_texture().get_image()
	frame.resize(480, 270)
	frame.convert(Image.FORMAT_RGB8)
	raw.store_buffer(frame.get_data())


func _target(boss: Node3D) -> Vector3:
	if boss.has_method("get_face_position") and not boss.has_method("get_standing_face_position"):
		return boss.global_position.lerp(boss.get_face_position(), 0.7)
	return boss.global_position + Vector3.UP * 3.5 * boss.scale.y


## Turn Ren's body (yaw) and head (pitch) toward a point.
func _look(player: CharacterBody3D, point: Vector3) -> void:
	var eye: Vector3 = player.camera.global_position
	var to := point - eye
	player.rotation.y = atan2(-to.x, -to.z)
	player.head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())


func _save_sheet(frames: Array[Image], path: String) -> void:
	if frames.is_empty():
		return
	var w := frames[0].get_width()
	var h := frames[0].get_height()
	var sheet := Image.create(w * 4, h * 2, false, frames[0].get_format())
	for i in frames.size():
		sheet.blit_rect(frames[i], Rect2i(0, 0, w, h), Vector2i((i % 4) * w, (i / 4) * h))
	sheet.save_png(path)
	print("saved ", path)
