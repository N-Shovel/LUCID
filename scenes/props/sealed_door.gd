class_name SealedDoor
extends Node3D
## A "sealed" dream door (Anchor 3's UNLOCK ability, Ch. 3 onward). A glowing
## seal sits over it. TAP E with Unlock: the seal breaks and the door swings
## open. Without Unlock it won't move ("It's sealed shut...").
##
## `appears_on_unlock`: there's no door yet, only a glowing keyhole in the wall
## (a patch fills the wall opening). Unlocking makes the door appear there and
## open ("reveal a door out of any room"). That's how Ren leaves the attic.
##
## Local layout (like classroom_door): Ren's side is +Z, the door is in a wall
## whose Ren-side surface is at z = 0, the wall opening is 1.2 x 2.3 m and up to
## 0.4 m thick. Behind it (-Z) is a small space: a starry void when `show_void`.
## Walking in fires `entered`; with `next_area` set, it leaves for that area.
## PLACEHOLDER look: a pale door, a gold ring seal, a dark starry box behind.

signal unlocked
signal entered

@export var sealed := true
@export var appears_on_unlock := false
@export var show_void := true
@export var next_area := ""
@export var patch_material: Material

var is_open := false
var _told := false

@onready var hinge: Node3D = $Hinge
@onready var frame: Node3D = $Frame
@onready var seal: Node3D = $Seal
@onready var keyhole: StaticBody3D = $Keyhole
@onready var interactable: Interactable = $Keyhole/Interactable
@onready var patch: StaticBody3D = $WallPatch
@onready var void_room: Node3D = $Void
@onready var trigger: Area3D = $Trigger


func _ready() -> void:
	if not next_area.is_empty():
		GameState.preload_area(next_area)
	if patch_material:
		$WallPatch/Mesh.material_override = patch_material
	void_room.visible = false
	_set_door_shown(not appears_on_unlock)
	patch.visible = appears_on_unlock
	patch.collision_layer = 1 if appears_on_unlock else 0
	seal.visible = sealed
	interactable.enabled = sealed
	interactable.interacted.connect(_on_interacted)
	trigger.body_entered.connect(_on_trigger_body_entered)


func _set_door_shown(on: bool) -> void:
	frame.visible = on
	hinge.visible = on
	$Hinge/Panel.collision_layer = 1 if on else 0


func _on_interacted(_player: Node) -> void:
	if not sealed:
		return
	if not GameState.has_ability("unlock"):
		AudioManager.play_sound_at("locked", global_position + Vector3.UP * 1.2)
		if not _told:
			_told = true
			DialogueManager.start("unlock_sealed", false)
		else:
			GameState.show_message("It's sealed.")
		return
	unlock()


## Break the seal and open the door (`seconds` 0 = at once).
func unlock(seconds: float = 1.0) -> void:
	if not sealed:
		return
	sealed = false
	interactable.enabled = false
	keyhole.collision_layer = 0
	AudioManager.play_sound_at("unlock", global_position + Vector3.UP * 1.2, 2.0)
	if seconds > 0.0:
		var tween := create_tween().set_parallel()
		tween.tween_property(seal, "scale", Vector3.ONE * 1.8, 0.5)
		tween.tween_property(seal, "rotation:z", PI, 0.5)
		await tween.finished
	seal.hide()
	if appears_on_unlock:
		# The door draws itself into the wall.
		patch.hide()
		patch.collision_layer = 0
		_set_door_shown(true)
		if seconds > 0.0:
			frame.scale = Vector3(1, 0.01, 1)
			hinge.scale = Vector3(1, 0.01, 1)
			var grow := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			grow.tween_property(frame, "scale", Vector3.ONE, 0.8)
			grow.tween_property(hinge, "scale", Vector3.ONE, 0.8)
			await grow.finished
	open(seconds)
	unlocked.emit()


func open(seconds: float = 1.0) -> void:
	is_open = true
	void_room.visible = show_void
	$Hinge/Panel.collision_layer = 0
	AudioManager.play_sound_at("door_creak", global_position + Vector3.UP * 1.2)
	if seconds <= 0.0:
		hinge.rotation_degrees.y = 95.0
		return
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(hinge, "rotation_degrees:y", 95.0, seconds)


func _on_trigger_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player") or not is_open:
		return
	entered.emit()
	if not next_area.is_empty():
		body.set_cutscene_mode(true)
		await body.hud.fade_to(1.0, 0.8).finished
		GameState.go_to_area(next_area)
