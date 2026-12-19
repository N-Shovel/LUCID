extends SceneTree
## Renders a boss in each of its code-made poses, front and side, so poses can
## be checked without playing the fight. Needs a window (not --headless):
##   Godot_v4.7.2-stable_win64_console.exe --path . -s res://tools/pose_preview.gd -- <boss> <output folder>
## <boss> is one of: somnarch, somnarch_masked, tide_keeper, examiner, ren_rest, lamplighter,
## lamplighter_keys (each attack key pose of the Lamplighter, snapped to exactly),
## lamplighter_idle (his idle animation, a frame every 1.2 s, then each fidget).
## All shots go into one contact sheet, <boss>_sheet.png: one tile per step (in
## the order of _steps(), left to right, top to bottom), front view on the left,
## side view on the right.

const BOSSES := {
	"somnarch": "res://scenes/bosses/somnarch.tscn",
	"somnarch_masked": "res://scenes/bosses/somnarch.tscn",
	"tide_keeper": "res://scenes/bosses/tide_keeper.tscn",
	"examiner": "res://scenes/bosses/examiner.tscn",
	"ren_rest": "res://scenes/characters/ren.tscn",
	"lamplighter": "res://scenes/bosses/lamplighter.tscn",
	"lamplighter_keys": "res://scenes/bosses/lamplighter.tscn",
	"lamplighter_idle": "res://scenes/bosses/lamplighter.tscn",
}


func _init() -> void:
	process_frame.connect(_run, CONNECT_ONE_SHOT)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var which: String = args[0] if args.size() > 0 else "somnarch"
	var out: String = args[1] if args.size() > 1 else OS.get_user_data_dir()
	DirAccess.make_dir_recursive_absolute(out)
	var world := Node3D.new()
	root.add_child(world)
	# Sounds are played into the current scene.
	current_scene = world
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color(0.25, 0.27, 0.32)
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color(0.6, 0.6, 0.65)
	world.add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	world.add_child(sun)
	var boss: Node3D = load(BOSSES[which]).instantiate()
	world.add_child(boss)
	var camera := Camera3D.new()
	world.add_child(camera)
	camera.current = true
	var size := {"somnarch": 3.4, "somnarch_masked": 3.4, "tide_keeper": 12.0, "examiner": 11.0, "ren_rest": 2.4, "lamplighter": 3.6, "lamplighter_keys": 3.6, "lamplighter_idle": 3.6}[which] as float
	await process_frame
	var shots: Array[Image] = []
	for step in _steps(which, boss):
		var label: String = step[0]
		var action: Callable = step[1]
		var result = action.call()
		if result is Signal:
			await result
		# Freeze time while this step is shot, so the next step's wait starts
		# exactly where this one ended.
		Engine.time_scale = 0.0
		# One more frame so the poser applies the pose.
		await process_frame
		for view in ["front", "side"]:
			var target := Vector3(0, size * 0.45, 0)
			var direction := Vector3(0, 0.15, -1) if view == "front" else Vector3(1, 0.15, 0)
			camera.look_at_from_position(target + direction.normalized() * size * 0.95, target)
			await process_frame
			await process_frame
			var image := root.get_texture().get_image()
			image.resize(image.get_width() / 2, image.get_height() / 2)
			shots.append(image)
		Engine.time_scale = 1.0
		print("step ", shots.size() / 2, ": ", label)
	# Contact sheet: 3 steps (6 images) per row.
	var w := shots[0].get_width()
	var h := shots[0].get_height()
	var per_row := 6
	var sheet := Image.create(w * per_row, h * ceili(shots.size() / float(per_row)), false, shots[0].get_format())
	for i in shots.size():
		sheet.blit_rect(shots[i], Rect2i(0, 0, w, h), Vector2i((i % per_row) * w, (i / per_row) * h))
	var path := out.path_join("%s_sheet.png" % which)
	sheet.save_png(path)
	print("saved ", path)
	quit()


## A held prop for the Examiner's throw preview (a chair).
func _prop() -> Node3D:
	var prop: Node3D = load("res://scenes/bosses/thrown_desk.tscn").instantiate()
	prop.chair = true
	current_scene.add_child(prop)
	return prop


## [label, callable] pairs. A callable may return a Signal to wait on.
func _steps(which: String, boss: Node3D) -> Array:
	var wait := func(seconds: float): return create_timer(seconds).timeout
	match which:
		"somnarch":
			boss.set_unmasked(true)
			return [
				["idle", func(): return wait.call(1.0)],
				["throw", func(): boss.throw_gesture(); return wait.call(0.35)],
				["stun", func(): boss.stun(5.0); return wait.call(0.8)],
				["hit", func(): boss.end_stun(); boss.flash_hit(); return wait.call(0.25)],
				["summon", func(): boss.summon_gesture(); return wait.call(0.5)],
				["hold_dark", func(): boss.hold_up_the_dark(true); return wait.call(1.0)],
				["ask", func(): boss.hold_up_the_dark(false); boss.ask_gesture(); return wait.call(0.6)],
				["float", func(): boss.set_floating(true); return wait.call(1.5)],
				["plead", func(): boss.plead_gesture(); return wait.call(0.8)],
				["cry", func(): boss.cry(); return wait.call(1.2)],
				["walk", func(): boss.set_floating(false); boss.set_walking(true); return wait.call(0.55)],
				["straighten", func(): boss.set_walking(false); boss.slump(0.0); boss.straighten(0.6); return wait.call(0.8)],
				["hug", func(): boss.open_arms(); return wait.call(1.0)],
			]
		"somnarch_masked":
			return [
				["idle", func(): return wait.call(1.0)],
				["throw", func(): boss.throw_gesture(); return wait.call(0.35)],
				["stun", func(): boss.stun(5.0); return wait.call(0.8)],
				["walk", func(): boss.end_stun(); boss.set_walking(true); return wait.call(0.55)],
				["hold_dark", func(): boss.set_walking(false); boss.hold_up_the_dark(true); return wait.call(1.0)],
				["unmask_hand", func(): boss.hold_up_the_dark(false); boss.unmask(2.0); return wait.call(0.6)],
			]
		"tide_keeper":
			return [
				["swim", func(): return wait.call(1.0)],
				["swim_later", func(): return wait.call(0.7)],
				["exhale", func(): boss.exhale(); return wait.call(0.8)],
				["call_out", func(): boss.call_out(); return wait.call(1.0)],
				["sad", func(): boss.set_sadness(1.0, 0.0); return wait.call(1.0)],
				["lying", func(): boss.lie_down(Vector3(0, 1.5, 0), 0.0); return wait.call(1.2)],
				["eyes_closed", func(): boss.close_eyes(2.0); return wait.call(2.2)],
			]
		"examiner":
			return [
				["idle", func(): return wait.call(1.0)],
				["throw", func(): boss.throw_pose(0.8); return wait.call(0.45)],
				["slam", func(): boss.slam_pose(1.2); return wait.call(1.0)],
				["grab", func(): boss.throw_object(_prop()); return wait.call(0.6)],
				["wind_up", func(): return wait.call(0.5)],
				["fling", func(): return wait.call(0.2)],
				["recoil", func(): boss.flash_hit(); return wait.call(0.12)],
				["boom", func(): boss.boom(); return wait.call(0.15)],
				["collapse_mid", func(): boss.collapse(2.5); return wait.call(1.2)],
				["collapsed", func(): return wait.call(3.0)],
				["risen", func(): boss.rise(2.0); return wait.call(2.2)],
			]
		"lamplighter":
			# Attack steps add up to the key times in lamplighter.gd, so each
			# tile is one key pose (time is frozen while a tile is shot).
			return [
				["idle", func(): return wait.call(1.0)],
				["walk", func(): boss.position = Vector3(0, 0, 1.6); boss.glide_to(Vector3(0, 0, -1.6), 1.6); return wait.call(0.75)],
				["walk_left_turning", func(): boss.stop_moving(); boss.position = Vector3(1.6, 0, 0); boss.rotation.y = 0.0; boss.glide_to(Vector3(-1.6, 0, 0), 1.6); return wait.call(0.25)],
				["walk_left", func(): return wait.call(0.55)],
				["turn_back", func(): boss.stop_moving(); boss.position = Vector3.ZERO; boss.face(Vector3(0, 0, -10), 0.3); return wait.call(0.3)],
				["windup_ready", func(): boss.stop_moving(); boss.position = Vector3.ZERO; boss.rotation.y = 0.0; boss.show_swing_arc(4.5, 70.0, 1.0); return wait.call(0.3)],
				["windup_coil", func(): return wait.call(0.5)],
				["windup_tense", func(): return wait.call(0.2)],
				["swing_drive", func(): boss.swing(70.0, 0.5); return wait.call(0.06)],
				["swing_strike", func(): return wait.call(0.13)],
				["swing_follow", func(): return wait.call(0.12)],
				["swing_recover", func(): return wait.call(0.19)],
				["pant", func(): boss.set_panting(true); return wait.call(0.8)],
				["hit_recoil", func(): boss.set_panting(false); boss.stagger(Vector3(0, 0, 0.01), 0.5); return wait.call(0.15)],
				["throw_draw", func(): boss.throw_ember(0.4); return wait.call(0.19)],
				["throw_cock", func(): return wait.call(0.13)],
				["throw_fling", func(): return wait.call(0.08)],
				["throw_follow", func(): return wait.call(0.245)],
				["summon_raise", func(): boss.summon_gesture(0.45); return wait.call(0.26)],
				["summon_slam", func(): return wait.call(0.19)],
				["summon_hold", func(): return wait.call(0.3)],
				["vanish_flare", func(): boss.rest_pose(0.0); boss.vanish(0.8); return wait.call(0.3)],
				["vanish_puff", func(): return wait.call(0.55)],
				["appear", func(): boss.appear(0.35); return wait.call(0.15)],
				["arrived", func(): return wait.call(0.6)],
			]
		"lamplighter_keys":
			var steps := [["rest", func(): return wait.call(0.3)]]
			for list_name in ["SWING_WINDUP_KEYS", "SWING_KEYS", "THROW_KEYS", "SUMMON_KEYS"]:
				var keys: Array = boss.get(list_name)
				for i in keys.size():
					var key: Dictionary = keys[i]
					steps.append(["%s %d" % [list_name.trim_suffix("_KEYS").to_lower(), i + 1], func():
						if i == 0 and list_name != "SWING_KEYS":  # the swing carries on from the wind-up
							boss.rest_pose(0.0)
							boss.rotation.y = 0.0
						boss.pose_to(key["pose"], 0.0)
						boss._crouch = key.get("crouch", boss._crouch)
						if key.has("yaw"):
							boss.rotation.y = deg_to_rad(key["yaw"])
						boss._last_yaw = boss.rotation.y  # no turning sway in a still
						return wait.call(0.05)])
			return steps
		"lamplighter_idle":
			var steps := [["idle 0.0s", func(): return wait.call(2.0)]]
			for i in range(1, 7):
				steps.append(["idle %.1fs" % (i * 1.2), func(): return wait.call(1.2)])
			for pick in 4:
				steps.append(["fidget %d" % pick, func():
					boss._fidget_in = 100.0  # no random fidget in between
					boss._play_fidget(pick)
					return wait.call(1.1)])
				steps.append(["after fidget %d" % pick, func(): return wait.call(2.5)])
			return steps
	return [["rest", func(): return wait.call(0.2)]]
