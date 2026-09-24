extends StaticBody3D
## A stand-in townsperson (or any talking character) until real models exist.
## Set the name, color and conversations in the Inspector.

@export var display_name := "NPC"
@export var color := Color(0.8, 0.5, 0.5)
## Passed to the Interactable: each talk plays the next id; the last one repeats.
@export var conversations: PackedStringArray = []

@onready var interactable: Interactable = $Interactable
@onready var label: Label3D = $Label3D
@onready var body_mesh: MeshInstance3D = $Body


func _ready() -> void:
	label.text = display_name
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	body_mesh.material_override = material
	interactable.conversations = conversations
