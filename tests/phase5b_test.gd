extends SceneTree
## Headless play-through of Phase 5b (the Somnarch in 4-boss, the final choice and
## both endings in 4-end). Run from the project folder:
##   Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path . -s res://tests/phase5b_test.gd
## Add `-- fight` or `-- endings` to run one half. The checks themselves are in
## phase5b_checks.gd (see phase2a_test.gd for why they're started one frame late).


func _init() -> void:
	process_frame.connect(func(): root.add_child(load("res://tests/phase5b_checks.gd").new()), CONNECT_ONE_SHOT)
