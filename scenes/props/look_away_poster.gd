extends StaticBody3D
## A wall poster whose words change every time you look away (a Ch. 2 dream
## error): "YOU HAVE ONE CHANCE." ... look away, look back ... "YOU ALREADY
## MISSED IT." Once noticed through the Dream Lens it turns into an ordinary
## school poster and stops changing (restore_normal, see dream_error.gd).
## "Looking at it" uses SightCheck, the same test the Echoes use.

## Emitted each time the words change (area 2-1's opening waits for it).
signal changed(text: String)

## The texts it cycles through, one step per look-away.
@export var texts: PackedStringArray = ["YOU HAVE ONE CHANCE.", "YOU ALREADY MISSED IT."]
## What it says once it's back to normal.
@export var normal_text := "NO RUNNING\nIN THE HALLS"

var _index := 0
var _was_seen := false
var _normal := false

@onready var label: Label3D = $Label3D


func _ready() -> void:
	label.text = texts[0]


func _physics_process(_delta: float) -> void:
	if _normal:
		return
	var seen := SightCheck.player_sees(self, label.global_position)
	if _was_seen and not seen:
		_index = (_index + 1) % texts.size()
		label.text = texts[_index]
		changed.emit(label.text)
	_was_seen = seen


func current_text() -> String:
	return label.text


## Called by DreamError when it's noticed.
func restore_normal() -> void:
	_normal = true
	label.text = normal_text
