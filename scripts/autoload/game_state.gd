extends Node
## GameState: the single source of truth for "where is the player in the story".
##
## This is an autoload (singleton), so any script can reach it as `GameState`.
## Scenes should talk to each other through GameState and its signals instead of
## holding direct references to one another.

signal area_changed(area_id: String)
signal ability_changed(ability: String, enabled: bool)
signal fragment_collected(fragment_id: int)
signal checkpoint_set(area_id: String, position: Vector3)

const AREAS_PATH := "res://data/areas.json"
const MAIN_MENU_SCENE := "res://scenes/ui/main_menu.tscn"
## Used for any area whose "scene" is still empty in areas.json.
const PLACEHOLDER_AREA_SCENE := "res://scenes/chapters/placeholder_area.tscn"

## Every ability in the game. Pulse and Bend are available from the start;
## the others are granted by the Anchor at the end of a chapter.
const ABILITIES := ["pulse", "bend", "dawnbreak", "echo_call", "unlock"]
## Which ability each chapter's Anchor unlocks (chapter number -> ability).
const ANCHOR_ABILITY := {1: "dawnbreak", 2: "echo_call", 3: "unlock"}

## ability name -> enabled?
var abilities: Dictionary = {}
var current_chapter: int = 0
var current_area: String = ""
var fragments_collected: Array[int] = []
## Hall of Masks (Ch. 4). All masks broken unlocks the "Hold it" ending choice.
var masks_broken: Array[String] = []
## Where the player respawns after "falling asleep deeper".
var checkpoint_area: String = ""
var checkpoint_position: Vector3 = Vector3.ZERO

## Loaded from areas.json: an Array of chapter Dictionaries.
var chapters: Array = []


func _ready() -> void:
	_load_areas()
	reset()


## Put everything back to a fresh game.
func reset() -> void:
	for ability in ABILITIES:
		abilities[ability] = false
	grant_abilities_for_chapter(1)
	current_chapter = 0
	current_area = ""
	fragments_collected.clear()
	masks_broken.clear()
	checkpoint_area = ""
	checkpoint_position = Vector3.ZERO


func new_game() -> void:
	reset()
	go_to_area("1-1")


# --- Areas ---------------------------------------------------------------

func _load_areas() -> void:
	var file := FileAccess.open(AREAS_PATH, FileAccess.READ)
	if file == null:
		push_error("GameState: could not open %s" % AREAS_PATH)
		return
	var data = JSON.parse_string(file.get_as_text())
	if data == null or not data.has("chapters"):
		push_error("GameState: %s is not valid JSON" % AREAS_PATH)
		return
	chapters = data["chapters"]


## Returns the area Dictionary for an id like "1-2" (plus its chapter number),
## or an empty Dictionary if the id doesn't exist.
func get_area(area_id: String) -> Dictionary:
	for chapter in chapters:
		for area in chapter["areas"]:
			if area["id"] == area_id:
				var result: Dictionary = area.duplicate()
				result["chapter"] = int(chapter["number"])
				result["chapter_title"] = chapter["title"]
				return result
	return {}


## Load an area's scene. Unbuilt areas load the placeholder scene instead.
func go_to_area(area_id: String) -> void:
	var area := get_area(area_id)
	if area.is_empty():
		push_error("GameState: unknown area '%s'" % area_id)
		return
	current_area = area_id
	current_chapter = area["chapter"]
	var scene_path: String = area["scene"]
	if scene_path.is_empty():
		scene_path = PLACEHOLDER_AREA_SCENE
	get_tree().change_scene_to_file(scene_path)
	area_changed.emit(area_id)


func go_to_main_menu() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


# --- Abilities -----------------------------------------------------------

func has_ability(ability: String) -> bool:
	return abilities.get(ability, false)


func set_ability(ability: String, enabled: bool) -> void:
	if not ability in ABILITIES:
		push_error("GameState: unknown ability '%s'" % ability)
		return
	if abilities[ability] == enabled:
		return
	abilities[ability] = enabled
	ability_changed.emit(ability, enabled)


## Turn on everything the player would have when STARTING this chapter:
## the base abilities plus every Anchor ability from earlier chapters.
## Used by new games and by the debug menu's chapter jumps.
func grant_abilities_for_chapter(chapter: int) -> void:
	set_ability("pulse", true)
	set_ability("bend", true)
	for anchor_chapter in ANCHOR_ABILITY:
		set_ability(ANCHOR_ABILITY[anchor_chapter], anchor_chapter < chapter)


# --- Collectibles and checkpoints ---------------------------------------

func collect_fragment(fragment_id: int) -> void:
	if fragment_id in fragments_collected:
		return
	fragments_collected.append(fragment_id)
	fragment_collected.emit(fragment_id)


func set_checkpoint(position: Vector3) -> void:
	checkpoint_area = current_area
	checkpoint_position = position
	checkpoint_set.emit(checkpoint_area, position)
