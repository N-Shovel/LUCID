extends Node
## DialogueManager: loads dialogue from data/dialogue/*.json and plays it line by line.
##
## It creates the dialogue box (scenes/ui/dialogue_box.tscn) itself, so every scene
## can show dialogue without adding anything.
##
## Two kinds of conversation:
## - BLOCKING (default): the player stops moving and presses E / Click / Space to go on.
##   Used for talking to NPCs and cutscenes.
## - AMBIENT (blocking = false): lines advance on their own while the player keeps
##   playing. Used for Mote's comments.
##
## JSON format (one file per chapter, e.g. data/dialogue/ch1.json):
##   { "conversations": { "conversation_id": [ {"speaker": "MOTE", "text": "..."}, ... ] } }
## Optional line keys: "vo": true (voice-over), "note" (stage direction, never shown).

signal dialogue_started(conversation_id: String, blocking: bool)
signal line_shown(line: Dictionary)
signal dialogue_finished(conversation_id: String)

const DIALOGUE_DIR := "res://data/dialogue/"
const DIALOGUE_BOX_SCENE := preload("res://scenes/ui/dialogue_box.tscn")
## After a blocking conversation ends, player actions stay locked this long, so the
## key press that closed the dialogue doesn't also re-open it.
const UNLOCK_DELAY_MS := 250

## conversation_id -> Array of line Dictionaries, from every loaded file.
var _conversations: Dictionary = {}
var _active_id: String = ""
var _active_lines: Array = []
var _line_index: int = -1
var _blocking := false
var _finished_at_ms := -100000


func _ready() -> void:
	_load_all_files()
	add_child(DIALOGUE_BOX_SCENE.instantiate())


func _load_all_files() -> void:
	var dir := DirAccess.open(DIALOGUE_DIR)
	if dir == null:
		push_error("DialogueManager: missing folder %s" % DIALOGUE_DIR)
		return
	for file_name in dir.get_files():
		if file_name.ends_with(".json"):
			_load_file(DIALOGUE_DIR + file_name)


func _load_file(path: String) -> void:
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data == null or not data.has("conversations"):
		push_error("DialogueManager: %s is not valid dialogue JSON" % path)
		return
	for conversation_id in data["conversations"]:
		if _conversations.has(conversation_id):
			push_warning("DialogueManager: duplicate conversation '%s' in %s" % [conversation_id, path])
		_conversations[conversation_id] = data["conversations"][conversation_id]


func has_conversation(conversation_id: String) -> bool:
	return _conversations.has(conversation_id)


## The raw lines of a conversation (e.g. for an NPC's speech bubble). Empty if unknown.
func get_lines(conversation_id: String) -> Array:
	return _conversations.get(conversation_id, [])


func is_active() -> bool:
	return not _active_id.is_empty()


## True while a blocking conversation is on screen (and for a moment after).
## The player checks this before moving or acting.
func is_blocking() -> bool:
	if is_active() and _blocking:
		return true
	return Time.get_ticks_msec() - _finished_at_ms < UNLOCK_DELAY_MS


## Begin a conversation and show its first line.
func start(conversation_id: String, blocking: bool = true) -> void:
	if not has_conversation(conversation_id):
		push_error("DialogueManager: unknown conversation '%s'" % conversation_id)
		return
	# An ambient comment never interrupts a blocking conversation.
	if is_active() and _blocking and not blocking:
		return
	_active_id = conversation_id
	_active_lines = _conversations[conversation_id]
	_line_index = -1
	_blocking = blocking
	dialogue_started.emit(conversation_id, blocking)
	advance()


## End the current conversation right away (e.g. when the area changes).
func stop() -> void:
	if is_active():
		_line_index = _active_lines.size()
		advance()


## Show the next line, or finish the conversation if there are no more.
func advance() -> void:
	if not is_active():
		return
	_line_index += 1
	if _line_index >= _active_lines.size():
		var finished_id := _active_id
		if _blocking:
			_finished_at_ms = Time.get_ticks_msec()
		_active_id = ""
		_active_lines = []
		_blocking = false
		dialogue_finished.emit(finished_id)
		return
	line_shown.emit(_active_lines[_line_index])
