extends StaticBody3D
## A signpost whose words scramble whenever you look away (a Ch. 1 dream error).
## "Look away" = the sign leaves the screen, detected by VisibleOnScreenNotifier3D.
## Once noticed (through the Dream Lens) it goes back to normal: correct words, no
## more scrambling.

@export var text := "TOWN SQUARE"

@onready var label: Label3D = $Board/Label3D
@onready var notifier: VisibleOnScreenNotifier3D = $VisibleOnScreenNotifier3D


func _ready() -> void:
	label.text = text
	notifier.screen_exited.connect(_scramble)


## Called by DreamError when it's noticed.
func restore_normal() -> void:
	notifier.screen_exited.disconnect(_scramble)
	label.text = text


func _scramble() -> void:
	var letters := Array(text.replace(" ", "").split(""))
	var scrambled := text
	# Try a few shuffles so the result is actually different from before.
	for attempt in 5:
		letters.shuffle()
		scrambled = _fill_like(text, letters)
		if scrambled != label.text and scrambled != text:
			break
	label.text = scrambled


## Put the shuffled letters back into the same word shape (spaces stay in place).
func _fill_like(template: String, letters: Array) -> String:
	var result := ""
	var i := 0
	for character in template:
		if character == " ":
			result += " "
		else:
			result += letters[i]
			i += 1
	return result
