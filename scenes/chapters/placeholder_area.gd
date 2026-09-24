extends Control
## Stand-in for any area that hasn't been built yet (its "scene" is empty in
## data/areas.json). Shows which area you're in and which abilities are on,
## so chapter jumps from the debug menu can be tested before the levels exist.

@onready var chapter_label: Label = %ChapterLabel
@onready var area_label: Label = %AreaLabel
@onready var status_label: Label = %StatusLabel
@onready var abilities_label: Label = %AbilitiesLabel


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var area := GameState.get_area(GameState.current_area)
	if area.is_empty():
		chapter_label.text = "No area selected"
		area_label.text = ""
		status_label.text = ""
	else:
		chapter_label.text = "Chapter %d: %s" % [area["chapter"], area["chapter_title"]]
		area_label.text = "Area %s: %s" % [area["id"], area["name"]]
		status_label.text = "Not built yet (Phase %d)" % int(area["phase"])
	GameState.ability_changed.connect(_on_ability_changed)
	_refresh_abilities()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		GameState.go_to_main_menu()


func _on_ability_changed(_ability: String, _enabled: bool) -> void:
	_refresh_abilities()


func _refresh_abilities() -> void:
	var on: Array[String] = []
	for ability in GameState.ABILITIES:
		if GameState.has_ability(ability):
			on.append(ability)
	abilities_label.text = "Abilities: " + ", ".join(on)
