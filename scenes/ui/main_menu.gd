extends Control
## Main menu. New Game starts Chapter 1; Settings opens the settings screen;
## Continue arrives in Phase 6.

@onready var new_game_button: Button = %NewGameButton
@onready var continue_button: Button = %ContinueButton
@onready var settings_button: Button = %SettingsButton
@onready var quit_button: Button = %QuitButton
@onready var footer_label: Label = %FooterLabel
@onready var settings_menu: Control = %SettingsMenu


func _ready() -> void:
	# Menus need a visible mouse cursor (gameplay will capture it in Phase 1).
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	new_game_button.pressed.connect(GameState.new_game)
	quit_button.pressed.connect(get_tree().quit)

	continue_button.disabled = not SaveManager.has_save()
	continue_button.tooltip_text = "Coming soon."
	settings_button.pressed.connect(settings_menu.open)
	settings_menu.closed.connect(settings_button.grab_focus)

	footer_label.visible = OS.is_debug_build()

	# Lets the menu be driven with arrow keys + Enter as well as the mouse.
	new_game_button.grab_focus()
	GameState.preload_area("1-1")
