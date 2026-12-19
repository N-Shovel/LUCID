extends Node3D
## A dream error whose "normal version" is a different set of parts: noticing it
## (DreamError calls restore_normal at the peak of the green flash) hides the
## `wrong` parts and shows the `normal` ones. Used in Ch. 3: the fishbowl that's
## dry inside a flooded house, the candle that burns underwater.

@export var wrong: Array[Node3D] = []
@export var normal: Array[Node3D] = []


func _ready() -> void:
	for node in normal:
		node.visible = false


func restore_normal() -> void:
	for node in wrong:
		node.visible = false
	for node in normal:
		node.visible = true
