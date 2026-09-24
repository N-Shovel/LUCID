extends Node
## DialogueManager: loads dialogue from data/dialogue/*.json and plays it line by line.
##
## Phase 0: loading and stepping through lines works, but nothing is drawn yet.
## The dialogue box (Phase 1) will listen to these signals and show the text.
##
## JSON format (one file per chapter, e.g. data/dialogue/ch1.json):
##   { "conversations": { "conversation_id": [ {"speaker": "MOTE", "text": "..."}, ... ] } }

signal dialogue_started(conversation_id: String)
signal line_shown(line: Dictionary)
signal dialogue_finished(conversation_id: String)

const DIALOGUE_DIR := "res://data/dialogue/"

## conversation_id -> Array of line Dictionaries, from every loaded file.
var _conversations: Dictionary = {}
var _active_id: String = ""
var _active_lines: Array = []
var _line_index: int = -1


func _ready() -> void:
	_load_all_files()


func _load_all_files() -> void:
	var dir := DirAccess.open(DIALOGUE_DIR)
	if dir == null:
		push_error("DialogueManager: missing folder %s" % DIALOGUE_DIR)
		return
	for file_name in dir.get_files():
		if file_name.ends_with(".json"):
			_load_file(DIALOGUE_DIR + file_name)


func _load_file(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.READ)
	var data = JSON.parse_string(file.get_as_text())
	if data == null or not data.has("conversations"):
		push_error("DialogueManager: %s is not valid dialogue JSON" % path)
		return
	for conversation_id in data["conversations"]:
		if _conversations.has(conversation_id):
			push_warning("DialogueManager: duplicate conversation '%s' in %s" % [conversation_id, path])
		_conversations[conversation_id] = data["conversations"][conversation_id]


func has_conversation(conversation_id: String) -> bool:
	return _conversations.has(conversation_id)


func is_active() -> bool:
	return not _active_id.is_empty()


## Begin a conversation and show its first line.
func start(conversation_id: String) -> void:
	if not has_conversation(conversation_id):
		push_error("DialogueManager: unknown conversation '%s'" % conversation_id)
		return
	_active_id = conversation_id
	_active_lines = _conversations[conversation_id]
	_line_index = -1
	dialogue_started.emit(conversation_id)
	advance()


## Show the next line, or finish the conversation if there are no more.
func advance() -> void:
	if not is_active():
		return
	_line_index += 1
	if _line_index >= _active_lines.size():
		var finished_id := _active_id
		_active_id = ""
		_active_lines = []
		dialogue_finished.emit(finished_id)
		return
	line_shown.emit(_active_lines[_line_index])
