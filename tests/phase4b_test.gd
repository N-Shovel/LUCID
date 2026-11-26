extends SceneTree
## Headless play-through of Phase 4b (the Tide Keeper in 3-boss, the closing,
## Anchor 3 and Unlock). Run from the project folder:
##   Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path . -s res://tests/phase4b_test.gd
## The checks themselves are in phase4b_checks.gd.


func _init() -> void:
	process_frame.connect(func(): root.add_child(load("res://tests/phase4b_checks.gd").new()), CONNECT_ONE_SHOT)
