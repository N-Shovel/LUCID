extends SceneTree
## Headless play-through of Phase 5a (Chapter 4 areas 4-1 and 4-2). Run from the
## project folder:
##   Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path . -s res://tests/phase5a_test.gd
## Add `-- 4-1` or `-- 4-2` to run one area only. The checks themselves are in
## phase5a_checks.gd (see phase2a_test.gd for why they're started one frame late).


func _init() -> void:
	process_frame.connect(func(): root.add_child(load("res://tests/phase5a_checks.gd").new()), CONNECT_ONE_SHOT)
