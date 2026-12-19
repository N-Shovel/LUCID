extends SceneTree
## Headless play-through of Phase 4a (Chapter 3 areas 3-1 to 3-3). Run from the
## project folder:
##   Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path . -s res://tests/phase4a_test.gd
## Add `-- 3-1`, `-- 3-2` or `-- 3-3` to run one area only. The checks themselves
## are in phase4a_checks.gd (see phase2a_test.gd for why they're started one frame late).


func _init() -> void:
	process_frame.connect(func(): root.add_child(load("res://tests/phase4a_checks.gd").new()), CONNECT_ONE_SHOT)
