extends CanvasLayer
## F1 debug menu: jump to any chapter/area (or straight to a boss phase), toggle
## abilities, skip cutscenes, show placeholder labels, reset the Drowsiness floor,
## free-fly through walls, and teleport to any checkpoint in the current area.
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
@onready var player_tools: GridContainer = %PlayerTools
@onready var invincible_check: CheckBox = %InvincibleCheck
@onready var freefly_check: CheckBox = %FreeflyCheck
@onready var skip_cutscenes_check: CheckBox = %SkipCutscenesCheck
@onready var debug_labels_check: CheckBox = %DebugLabelsCheck
@onready var checkpoint_list: GridContainer = %CheckpointList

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
	%FillLucidityButton.pressed.connect(func(): _with_player(func(p): p.lucidity.value = p.lucidity.max_value))
	%ClearDrowsinessButton.pressed.connect(func(): _with_player(func(p): p.drowsiness.value = 0.0))
	%FillDrowsinessButton.pressed.connect(func():
		close()
		_with_player(func(p): p.fall_asleep()))
	%ResetFloorButton.pressed.connect(func(): GameState.set_drowsiness_floor(0.0))
	invincible_check.toggled.connect(func(on: bool): GameState.debug_invincible = on)
	freefly_check.toggled.connect(func(on: bool): _with_player(func(p): p.set_freefly(on)))
	skip_cutscenes_check.toggled.connect(func(on: bool): GameState.debug_skip_cutscenes = on)
	debug_labels_check.toggled.connect(GameState.set_show_debug_labels)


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
	# Player tools only make sense when there's a player to act on.
	for button in player_tools.get_children():
		button.disabled = _get_player() == null
	invincible_check.set_pressed_no_signal(GameState.debug_invincible)
	# Free-fly belongs to the player (N toggles it too), so read it from there.
	var player := _get_player()
	freefly_check.set_pressed_no_signal(player != null and player.freefly)
	skip_cutscenes_check.set_pressed_no_signal(GameState.debug_skip_cutscenes)
	debug_labels_check.set_pressed_no_signal(GameState.show_debug_labels)
	_build_checkpoint_buttons()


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
			# Optional part-way starts (boss phases, closing cutscenes...).
			var starts: Array = area.get("debug_starts", [])
			for i in starts.size():
				var start_button := Button.new()
				start_button.text = "        > %s" % starts[i]
				start_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
				start_button.pressed.connect(_jump_to_area.bind(area["id"], int(chapter["number"]), i + 1))
				area_list.add_child(start_button)


func _build_ability_toggles() -> void:
	for ability in GameState.ABILITIES:
		var check := CheckBox.new()
		check.text = ability
		check.button_pressed = GameState.has_ability(ability)
		check.toggled.connect(func(on: bool): GameState.set_ability(ability, on))
		ability_list.add_child(check)
		_ability_checks[ability] = check


## One button per checkpoint in the current scene (rebuilt every time the menu opens).
func _build_checkpoint_buttons() -> void:
	for child in checkpoint_list.get_children():
		child.queue_free()
	var checkpoints := get_tree().get_nodes_in_group("checkpoint")
	checkpoints.sort_custom(func(a, b): return a.name.naturalnocasecmp_to(b.name) < 0)
	for checkpoint in checkpoints:
		var button := Button.new()
		button.text = checkpoint.name
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_teleport_to.bind(checkpoint))
		checkpoint_list.add_child(button)
	if checkpoints.is_empty():
		var none := Label.new()
		none.text = "(none in this scene)"
		checkpoint_list.add_child(none)


func _teleport_to(checkpoint: Node3D) -> void:
	close()
	_with_player(func(p):
		p.global_position = checkpoint.global_position
		p.rotation.y = checkpoint.global_rotation.y
		p.velocity = Vector3.ZERO
		GameState.set_checkpoint(checkpoint.global_position, checkpoint.global_rotation.y))


## `start` > 0 starts the area part-way through (see "debug_starts" in areas.json).
func _jump_to_area(area_id: String, chapter: int, start: int = 0) -> void:
	GameState.debug_boss_start = start
	if auto_abilities_check.button_pressed:
		# Give the abilities the player would normally have by this chapter.
		GameState.grant_abilities_for_chapter(chapter)
	# Story beats in an area use flags named "<area id>:<beat>". Clearing them
	# means jumping to an area replays its cutscenes (unless skipping is on).
	GameState.clear_flags_with_prefix(area_id + ":")
	_was_paused = false  # A fresh area should never start paused.
	close()
	GameState.go_to_area(area_id)


func _on_main_menu_pressed() -> void:
	_was_paused = false
	close()
	GameState.go_to_main_menu()


func _get_player() -> Node:
	return get_tree().get_first_node_in_group("player")


## Run `action` on the player, if there is one in the current scene.
func _with_player(action: Callable) -> void:
	var player := _get_player()
	if player:
		action.call(player)


func _on_ability_changed(ability: String, enabled: bool) -> void:
	# set_pressed_no_signal updates the box without re-triggering set_ability.
	_ability_checks[ability].set_pressed_no_signal(enabled)
