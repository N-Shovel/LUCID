extends AnimatableBody3D
## A stand-in townsperson (or any talking character) until real models exist.
## Set the name, color and conversations in the Inspector.
## - walk_radius above 0: walks in a slow circle around where it was placed
##   (the Ch. 1 townsfolk "walk in slow circles, each repeating a single line").
## - bubble_conversation: its line pops up in a speech bubble every few seconds.
## - While you talk to it, it stops and faces you.
## AnimatableBody3D = a solid body that code moves; it pushes the player aside.

@export var display_name := "NPC"
@export var color := Color(0.8, 0.5, 0.5)
## Passed to the Interactable: each talk plays the next id; the last one repeats.
@export var conversations: PackedStringArray = []
## 0 = stands still.
@export var walk_radius := 0.0
## Meters per second along the circle.
@export var walk_speed := 0.5
@export var clockwise := false
## Conversation id whose first line is shown in the speech bubble. Empty = none.
@export var bubble_conversation := ""
@export var bubble_interval := 7.0

const BUBBLE_SECONDS := 3.5

var _center: Vector3
var _angle := 0.0
var _talking := false
var _bubble_timer := 0.0

@onready var interactable: Interactable = $Interactable
@onready var label: Label3D = $Label3D
@onready var bubble: Label3D = $Bubble
@onready var body_mesh: MeshInstance3D = $Body


func _ready() -> void:
	label.text = display_name
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	body_mesh.material_override = material
	interactable.conversations = conversations
	interactable.interacted.connect(_on_interacted)
	_center = position
	# Start somewhere random on the circle so neighbours don't march in step.
	_angle = randf() * TAU
	_bubble_timer = randf() * bubble_interval
	bubble.modulate.a = 0.0
	var lines := DialogueManager.get_lines(bubble_conversation)
	bubble.text = "\"%s\"" % lines[0]["text"] if not lines.is_empty() else ""


func _physics_process(delta: float) -> void:
	if walk_radius > 0.0 and not _talking:
		var direction := -1.0 if clockwise else 1.0
		_angle += walk_speed / walk_radius * delta * direction
		var offset := Vector3(cos(_angle), 0.0, sin(_angle)) * walk_radius
		position = _center + offset
		# Face along the circle (the direction of travel).
		var tangent := Vector3(-sin(_angle), 0.0, cos(_angle)) * direction
		look_at(global_position + tangent, Vector3.UP)
	_update_bubble(delta)


func _update_bubble(delta: float) -> void:
	if bubble.text.is_empty():
		return
	_bubble_timer -= delta
	if _bubble_timer <= 0.0:
		_bubble_timer = bubble_interval
		var tween := create_tween()
		tween.tween_property(bubble, "modulate:a", 1.0, 0.3)
		tween.tween_interval(BUBBLE_SECONDS)
		tween.tween_property(bubble, "modulate:a", 0.0, 0.6)


func _on_interacted(player: Node) -> void:
	if conversations.is_empty():
		return
	_talking = true
	var to_player: Vector3 = (player as Node3D).global_position - global_position
	to_player.y = 0.0
	if to_player.length() > 0.01:
		look_at(global_position + to_player, Vector3.UP)
	await DialogueManager.dialogue_finished
	_talking = false
