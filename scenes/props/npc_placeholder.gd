extends AnimatableBody3D
## A talking character with an optional model and a capsule fallback.
## Set the name, color and conversations in the Inspector.
## - walk_radius above 0: walks in a slow circle around where it was placed
##   (the Ch. 1 townsfolk "walk in slow circles, each repeating a single line").
## - Only its name tag floats above it; its lines appear in the dialogue box
##   when you talk to it.
## - While you talk to it, it stops and faces you.
## - Animations (keyframed in the AnimationPlayer, see npc_placeholder.tscn):
##   "walk" while it walks, "idle" while it stands or talks. They move the Rig
##   node, which holds the capsule or the model.
## AnimatableBody3D = a solid body that code moves; it pushes the player aside.

@export var appearance: PackedScene
@export var display_name := "NPC"
@export var color := Color(0.8, 0.5, 0.5)
## Passed to the Interactable: each talk plays the next id; the last one repeats.
@export var conversations: PackedStringArray = []
## 0 = stands still.
@export var walk_radius := 0.0
## Meters per second along the circle.
@export var walk_speed := 0.5
@export var clockwise := false

## The walk clip's steps match this speed (m/s); faster walkers step faster.
const WALK_CLIP_SPEED := 0.5
## Seconds to blend from one clip into the other (no snapping).
const CLIP_BLEND := 0.3

var _center: Vector3
var _angle := 0.0
var _talking := false

@onready var interactable: Interactable = $Interactable
@onready var label: Label3D = $Label3D
@onready var body_mesh: MeshInstance3D = $Rig/Body
@onready var anim: AnimationPlayer = $AnimationPlayer


func _ready() -> void:
	label.text = display_name
	if appearance:
		body_mesh.hide()
		$Rig/Nose.hide()
		$Rig.add_child(appearance.instantiate())
	else:
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		body_mesh.material_override = material
	interactable.conversations = conversations
	interactable.interacted.connect(_on_interacted)
	_center = position
	# Start somewhere random on the circle so neighbours don't march in step.
	_angle = randf() * TAU
	# Same for the animation: start the first clip at a random moment.
	_play_clip()
	anim.seek(randf() * anim.current_animation_length, true)


func _physics_process(delta: float) -> void:
	if walk_radius > 0.0 and not _talking:
		var direction := -1.0 if clockwise else 1.0
		_angle += walk_speed / walk_radius * delta * direction
		var offset := Vector3(cos(_angle), 0.0, sin(_angle)) * walk_radius
		position = _center + offset
		# Face along the circle (the direction of travel).
		var tangent := Vector3(-sin(_angle), 0.0, cos(_angle)) * direction
		look_at(global_position + tangent, Vector3.UP)
	_play_clip()


## Plays "walk" while walking, "idle" otherwise (talking, standing still, or the
## 1-boss townsfolk after walk_radius is set to 0). Only switches when it changes.
func _play_clip() -> void:
	var walking := walk_radius > 0.0 and not _talking
	var clip := "walk" if walking else "idle"
	if anim.current_animation != clip:
		anim.play(clip, CLIP_BLEND, walk_speed / WALK_CLIP_SPEED if walking else 1.0)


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
