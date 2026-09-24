extends CanvasLayer
## Esc during gameplay: pauses the game and frees the mouse.
## Part of the player scene, so it only exists while playing.
## (process_mode is "Always" so it still works while the game is paused.)

@onready var root: Control = %Root
@onready var resume_button: Button = %ResumeButton
@onready var main_menu_button: Button = %MainMenuButton
@onready var quit_button: Button = %QuitButton


func _ready() -> void:
	root.visible = false
	resume_button.pressed.connect(close)
	main_menu_button.pressed.connect(func():
		close()
		GameState.go_to_main_menu())
	quit_button.pressed.connect(get_tree().quit)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if root.visible:
			close()
		else:
			open()


func open() -> void:
	root.visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	resume_button.grab_focus()


func close() -> void:
	root.visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
