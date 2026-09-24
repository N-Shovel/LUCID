extends CanvasLayer
## F1 debug menu: jump to any chapter/area and toggle abilities.
##
## Autoloaded, so it exists on top of every scene. It deletes itself in
## release exports (OS.is_debug_build() is false there), so players never see it.
## The area list comes from data/areas.json, so new areas appear here
## automatically once they're registered there.

@onready var panel: PanelContainer = %Panel
@onready var area_list: VBoxContainer = %AreaList
@onready var ability_list: GridContainer = %AbilityList
@onready var auto_abilities_check: CheckBox = %AutoAbilitiesCheck
@onready var main_menu_button: Button = %MainMenuButton
@onready var close_button: Button = %CloseButton

## ability name -> its CheckBox, so we can keep them in sync with GameState.
var _ability_checks: Dictionary = {}
var _was_paused := false
var _previous_mouse_mode := Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	panel.visible = false
	_build_area_buttons()
	_build_ability_toggles()
	GameState.ability_changed.connect(_on_ability_changed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)
	close_button.pressed.connect(close)


# _input (not _unhandled_input) so F1 works even while a button has focus.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_menu"):
		if panel.visible:
			close()
		else:
			open()
		get_viewport().set_input_as_handled()
	elif panel.visible and event.is_action_pressed("pause"):
		close()
		get_viewport().set_input_as_handled()


func open() -> void:
	# Remember the game's state so closing the menu puts it back exactly.
	_was_paused = get_tree().paused
	_previous_mouse_mode = Input.mouse_mode
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	panel.visible = true


func close() -> void:
	panel.visible = false
	get_tree().paused = _was_paused
	Input.mouse_mode = _previous_mouse_mode


func _build_area_buttons() -> void:
	for chapter in GameState.chapters:
		var header := Label.new()
		header.text = "Chapter %d: %s" % [int(chapter["number"]), chapter["title"]]
		header.add_theme_color_override("font_color", Color(0.949, 0.651, 0.353))
		area_list.add_child(header)
		for area in chapter["areas"]:
			var button := Button.new()
			var suffix := "" if not String(area["scene"]).is_empty() else "   (placeholder)"
			button.text = "%s  %s%s" % [area["id"], area["name"], suffix]
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.pressed.connect(_jump_to_area.bind(area["id"], int(chapter["number"])))
			area_list.add_child(button)


func _build_ability_toggles() -> void:
	for ability in GameState.ABILITIES:
		var check := CheckBox.new()
		check.text = ability
		check.button_pressed = GameState.has_ability(ability)
		check.toggled.connect(func(on: bool): GameState.set_ability(ability, on))
		ability_list.add_child(check)
		_ability_checks[ability] = check


func _jump_to_area(area_id: String, chapter: int) -> void:
	if auto_abilities_check.button_pressed:
		# Give the abilities the player would normally have by this chapter.
		GameState.grant_abilities_for_chapter(chapter)
	_was_paused = false  # A fresh area should never start paused.
	close()
	GameState.go_to_area(area_id)


func _on_main_menu_pressed() -> void:
	_was_paused = false
	close()
	GameState.go_to_main_menu()


func _on_ability_changed(ability: String, enabled: bool) -> void:
	# set_pressed_no_signal updates the box without re-triggering set_ability.
	_ability_checks[ability].set_pressed_no_signal(enabled)
