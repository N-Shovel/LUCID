extends StaticBody3D
## The Silent Classroom's chalkboard (area 2-2): "WHAT ARE YOU AFRAID OF?" in
## shaky handwriting. Each time Ren looks away, a new answer appears underneath:
## "Failing." "Being compared." "Disappointing them." "Talking to her."
## Once every answer is written and Ren has looked at all of them, `finished`
## fires (the area plays Mote's "Who's 'her,' Ren?").
## "Looking" uses SightCheck, the same test the Echoes use.

signal answer_written(count: int)
signal finished

@export var answers: PackedStringArray = ["Failing.", "Being compared.", "Disappointing them.", "Talking to her."]
## Seconds the finished board has to be looked at before `finished` fires.
@export var read_time := 0.8

var written := 0

var _was_seen := false
var _seen_time := 0.0
var _done := false

@onready var answers_label: Label3D = $Answers


func _ready() -> void:
	answers_label.text = ""


func _physics_process(delta: float) -> void:
	if _done:
		return
	var seen := SightCheck.player_sees(self, answers_label.global_position)
	if _was_seen and not seen and written < answers.size():
		written += 1
		answers_label.text = "\n".join(answers.slice(0, written))
		answer_written.emit(written)
	_was_seen = seen
	# All answers up and looked at for a moment: done.
	if seen and written == answers.size():
		_seen_time += delta
		if _seen_time >= read_time:
			_done = true
			finished.emit()
	else:
		_seen_time = 0.0
