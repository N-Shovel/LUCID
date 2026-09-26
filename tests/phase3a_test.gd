extends SceneTree
## Headless play-through of Phase 3a (Chapter 2 areas 2-1 to 2-3). Run from the
## project folder:
##   Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path . -s res://tests/phase3a_test.gd
## The checks themselves are in phase3a_checks.gd (see phase2a_test.gd for why
## they're started one frame late).


func _init() -> void:
	process_frame.connect(func(): root.add_child(load("res://tests/phase3a_checks.gd").new()), CONNECT_ONE_SHOT)
