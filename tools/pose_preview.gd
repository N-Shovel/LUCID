extends SceneTree
## Renders a boss in each of its code-made poses, front and side, so poses can
## be checked without playing the fight. Needs a window (not --headless):
##   Godot_v4.7.2-stable_win64_console.exe --path . -s res://tools/pose_preview.gd -- <boss> <output folder>
## <boss> is one of: somnarch, somnarch_masked, tide_keeper, examiner, ren_rest.
## All shots go into one contact sheet, <boss>_sheet.png: one tile per step (in
## the order of _steps(), left to right, top to bottom), front view on the left,
## side view on the right.

const BOSSES := {
	"somnarch": "res://scenes/bosses/somnarch.tscn",
	"somnarch_masked": "res://scenes/bosses/somnarch.tscn",
	"tide_keeper": "res://scenes/bosses/tide_keeper.tscn",
	"examiner": "res://scenes/bosses/examiner.tscn",
	"ren_rest": "res://scenes/characters/ren.tscn",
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
	var size := {"somnarch": 3.4, "somnarch_masked": 3.4, "tide_keeper": 12.0, "examiner": 11.0, "ren_rest": 2.4}[which] as float
	await process_frame
	var shots: Array[Image] = []
	for step in _steps(which, boss):
		var label: String = step[0]
		var action: Callable = step[1]
		var result = action.call()
		if result is Signal:
			await result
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
	return [["rest", func(): return wait.call(0.2)]]
