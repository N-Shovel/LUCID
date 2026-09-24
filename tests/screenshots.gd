extends SceneTree
## Renders a few screenshots of the Chapter 1 areas (needs a window, not --headless):
##   Godot_v4.7.2-stable_win64_console.exe --path . -s res://tests/screenshots.gd -- <output folder>
## Handy for checking layouts after editing a level.


func _init() -> void:
	process_frame.connect(func(): root.add_child(load("res://tests/screenshots_shots.gd").new()), CONNECT_ONE_SHOT)
