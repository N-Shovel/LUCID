class_name PorcelainMask
extends StaticBody3D
## A porcelain mask on a pedestal in the Hall of Masks (Ch. 4, area 4-2). Each
## shows a version of Ren ("Ren the Failure"...). Walking past, it speaks one of
## Ren's inner doubts (once). TAP E to break it: it shatters and Ren answers it.
## The area script counts broken masks (GameState.masks_broken): breaking all of
## them unlocks the "Hold it" choice at the end of the game.
## Everything but the settings is built in code.
## PLACEHOLDER look: a white egg-shaped face with dark eye slits on a stone
## pedestal (see assets/NEEDED.md).

signal approached(mask: PorcelainMask)
signal broken(mask: PorcelainMask)

## Saved in GameState.masks_broken ("failure", "disappointment", ...).
@export var mask_id := "failure"
## The name carved on the pedestal.
@export var title := "REN THE FAILURE"
## Ambient line(s) it says when Ren walks past.
@export var doubt_conversation := ""
## Ren's answer when it breaks.
@export var break_conversation := ""
## How close Ren walks before it speaks.
@export var speak_range := 4.5
## How the face is tilted (degrees): each mask looks a little different.
@export var tilt := 0.0

const PORCELAIN := Color(0.93, 0.92, 0.9)
const MASK_HEIGHT := 1.75

var is_broken := false
var has_spoken := false
var interactable: Interactable
var _face: Node3D
var _glow: OmniLight3D


func _ready() -> void:
	collision_layer = 8  # interactable (layer 4)
	collision_mask = 0
	_build()
	interactable = Interactable.new()
	interactable.prompt = "Break the mask"
	add_child(interactable)
	interactable.interacted.connect(func(_player): break_mask())
	if mask_id in GameState.masks_broken:
		_set_broken_look()


func _physics_process(_delta: float) -> void:
	if has_spoken or is_broken:
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player and player.global_position.distance_to(global_position) < speak_range:
		has_spoken = true
		if not doubt_conversation.is_empty():
			AudioManager.play_sound_at("whisper", _face.global_position, -4.0)
			DialogueManager.start(doubt_conversation, false)
		approached.emit(self)


## Shatter it and play Ren's answer. `quiet` = no line (debug starts).
func break_mask(quiet: bool = false) -> void:
	if is_broken:
		return
	AudioManager.play_sound_at("shatter", _face.global_position)
	CollapseDebris.burst(get_parent(), _face.global_position, 14, 0.35, PORCELAIN, 1.6)
	_set_broken_look()
	if not mask_id in GameState.masks_broken:
		GameState.masks_broken.append(mask_id)
	if not quiet and not break_conversation.is_empty():
		DialogueManager.start(break_conversation, false)
	broken.emit(self)


func _set_broken_look() -> void:
	is_broken = true
	has_spoken = true
	_face.visible = false
	_glow.light_energy = 0.0
	if interactable:
		interactable.enabled = false
	# What's left: a few shards on the pedestal top.
	for i in 4:
		var shard := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.12, 0.02, 0.08)
		shard.mesh = box
		shard.material_override = _material(PORCELAIN, 0.2)
		shard.position = Vector3(-0.15 + i * 0.1, 1.11, 0.05 * (i % 2))
		shard.rotation.y = i * 0.9
		add_child(shard)


func _build() -> void:
	# Pedestal: solid stone (world layer) so Ren can't walk through it.
	var pedestal := StaticBody3D.new()
	pedestal.collision_layer = 1
	pedestal.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(0.8, 1.1, 0.8)
	shape.shape = box_shape
	shape.position.y = 0.55
	pedestal.add_child(shape)
	add_child(pedestal)
	_add_box(self, Vector3(0, 0.55, 0), Vector3(0.8, 1.1, 0.8), _material(Color(0.24, 0.23, 0.3), 0.8))
	_add_box(self, Vector3(0, 1.08, 0), Vector3(0.95, 0.06, 0.95), _material(Color(0.32, 0.3, 0.38), 0.7))
	# The aim ray needs something to hit up at face height (this body's layer).
	var face_shape := CollisionShape3D.new()
	var face_box := BoxShape3D.new()
	face_box.size = Vector3(0.6, 0.8, 0.4)
	face_shape.shape = face_box
	face_shape.position.y = MASK_HEIGHT
	add_child(face_shape)
	# The mask itself, hovering above the pedestal.
	_face = Node3D.new()
	_face.position.y = MASK_HEIGHT
	_face.rotation_degrees.z = tilt
	add_child(_face)
	var egg := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.25
	sphere.height = 0.66
	egg.mesh = sphere
	egg.scale = Vector3(1.0, 1.0, 0.45)
	var porcelain := _material(PORCELAIN, 0.15)
	porcelain.emission_enabled = true
	porcelain.emission = PORCELAIN
	porcelain.emission_energy_multiplier = 0.15
	egg.material_override = porcelain
	_face.add_child(egg)
	var dark := _material(Color(0.05, 0.05, 0.07), 0.9)
	for x in [-0.09, 0.09]:
		_add_box(_face, Vector3(x, 0.06, 0.11), Vector3(0.1, 0.025, 0.02), dark)
	# A thin, downturned mouth.
	_add_box(_face, Vector3(0, -0.14, 0.1), Vector3(0.12, 0.015, 0.02), dark)
	_glow = OmniLight3D.new()
	_glow.light_color = Color(0.8, 0.82, 1.0)
	_glow.light_energy = 0.6
	_glow.omni_range = 2.5
	_glow.position = Vector3(0, MASK_HEIGHT + 0.2, 0.6)
	add_child(_glow)
	# The carved name on the pedestal's front (a real sign, always shown).
	var plate := Label3D.new()
	plate.text = title
	plate.font_size = 40
	plate.outline_size = 6
	plate.pixel_size = 0.004
	plate.modulate = Color(0.85, 0.8, 0.7)
	plate.position = Vector3(0, 0.75, 0.42)
	add_child(plate)


func _add_box(parent: Node3D, center: Vector3, size: Vector3, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = material
	mesh.position = center
	parent.add_child(mesh)


func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material
