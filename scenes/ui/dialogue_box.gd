extends CanvasLayer
## The dialogue box at the bottom of the screen. Created by DialogueManager.
## Text types out letter by letter. In blocking dialogue, E / Click / Space
## first finishes the typing, then goes to the next line.
## Ambient lines (Mote's comments) advance on their own.

const CHARACTERS_PER_SECOND := 45.0
## Ambient lines stay up this long, plus a little per character.
const AMBIENT_BASE_SECONDS := 1.6
const AMBIENT_SECONDS_PER_CHARACTER := 0.045
## Ignore advance presses this soon after a line appears (stops the key that
## started the conversation from skipping the first line).
const INPUT_GRACE_SECONDS := 0.15

const SPEAKER_COLORS := {
	"MOTE": Color(0.98, 0.93, 0.78),
	"REN": Color(0.6, 0.82, 1.0),
	"MARA": Color(1.0, 0.72, 0.62),
	"SOMNARCH": Color(0.85, 0.85, 0.95),
	"LAMPLIGHTER": Color(1.0, 0.7, 0.35),
	"EXAMINER": Color(1.0, 0.4, 0.4),
	"TIDE KEEPER": Color(0.5, 0.85, 0.9),
}

@onready var panel: PanelContainer = %Panel
@onready var speaker_label: Label = %SpeakerLabel
@onready var text_label: Label = %TextLabel
@onready var continue_hint: Label = %ContinueHint

var _blocking := false
var _typing := false
var _time_on_line := 0.0
var _ambient_duration := 0.0


func _ready() -> void:
	panel.visible = false
	DialogueManager.dialogue_started.connect(_on_dialogue_started)
	DialogueManager.line_shown.connect(_on_line_shown)
	DialogueManager.dialogue_finished.connect(_on_dialogue_finished)


func _on_dialogue_started(_id: String, blocking: bool) -> void:
	_blocking = blocking
	panel.visible = true


func _on_line_shown(line: Dictionary) -> void:
	var speaker: String = line.get("speaker", "")
	speaker_label.text = speaker + (" (V.O.)" if line.get("vo", false) else "")
	speaker_label.add_theme_color_override("font_color", SPEAKER_COLORS.get(speaker, Color.WHITE))
	text_label.text = line.get("text", "")
	text_label.visible_characters = 0
	_typing = true
	_time_on_line = 0.0
	_ambient_duration = AMBIENT_BASE_SECONDS + text_label.text.length() * AMBIENT_SECONDS_PER_CHARACTER
	continue_hint.visible = false


func _on_dialogue_finished(_id: String) -> void:
	panel.visible = false


func _process(delta: float) -> void:
	if not panel.visible:
		return
	_time_on_line += delta
	if _typing:
		text_label.visible_characters = int(_time_on_line * CHARACTERS_PER_SECOND)
		if text_label.visible_characters >= text_label.text.length():
			_finish_typing()
	elif not _blocking and _time_on_line >= _ambient_duration:
		DialogueManager.advance()


func _unhandled_input(event: InputEvent) -> void:
	if not panel.visible or not _blocking or _time_on_line < INPUT_GRACE_SECONDS:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("pulse") or event.is_action_pressed("jump"):
		get_viewport().set_input_as_handled()
		if _typing:
			_finish_typing()
		else:
			DialogueManager.advance()


func _finish_typing() -> void:
	_typing = false
	text_label.visible_characters = -1  # -1 = show everything
	continue_hint.visible = _blocking
