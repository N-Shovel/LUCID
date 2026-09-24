extends StaticBody3D
## A lantern on a pole. TAP E to look at it (plays `look_conversation`);
## HOLD E to Bend it and slide it by `bend_offset` (and back again).
## In Ch. 1, Drowsers can't enter lantern light, so moving these makes safe paths.
## The settings below are passed on to the Interactable and BendMove components,
## so each copy can be set up from the Inspector without editing its children.

@export var look_conversation := ""
@export var bend_offset := Vector3(0, 0, 4)

@onready var interactable: Interactable = $Interactable
@onready var bend: BendMove = $Bend


func _ready() -> void:
	if not look_conversation.is_empty():
		interactable.conversations = PackedStringArray([look_conversation])
	bend.offset = bend_offset
