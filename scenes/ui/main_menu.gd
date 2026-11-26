extends Control
## Main menu. New Game starts Chapter 1; Continue and Settings arrive in Phase 6.

@onready var new_game_button: Button = %NewGameButton
@onready var continue_button: Button = %ContinueButton
@onready var settings_button: Button = %SettingsButton
@onready var quit_button: Button = %QuitButton
@onready var footer_label: Label = %FooterLabel


func _ready() -> void:
	# Menus need a visible mouse cursor (gameplay will capture it in Phase 1).
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	new_game_button.pressed.connect(GameState.new_game)
	quit_button.pressed.connect(get_tree().quit)

	continue_button.disabled = not SaveManager.has_save()
	continue_button.tooltip_text = "Save/load arrives in Phase 6."
	settings_button.disabled = true
	settings_button.tooltip_text = "Settings arrive in Phase 6."

	footer_label.visible = OS.is_debug_build()

	# Lets the menu be driven with arrow keys + Enter as well as the mouse.
	new_game_button.grab_focus()
	GameState.preload_area("1-1")
