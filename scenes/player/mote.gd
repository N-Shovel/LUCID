extends Node3D
## Mote, the paper fox, floating in the lower-right of the view.
## Placeholder origami fox built from simple shapes (see assets/NEEDED.md).
## - Bobs gently.
## - Fades out while you're aiming at something bendable or noticeable, and
##   hides completely while the Dream Lens is up.
## - Hops when it speaks in dialogue.
## - Can be hidden, then appear() unfolds it (the Ch. 1 opening, where Ren meets Mote).
##
## Mote sits only 0.3 m in front of the camera (scaled down to look the same size).
## That's inside the player's collision capsule, so it can't poke into walls.

@export var aim: RayCast3D
## Mote hides while the Dream Lens is up.
@export var lens: DreamLens
## How see-through Mote gets while you aim at something (0 = invisible).
@export var faded_alpha := 0.15

var _alpha := 1.0
var _target_alpha := 1.0
var _hop := 0.0
var _materials: Array[StandardMaterial3D] = []
@onready var _base_position := position
@onready var _base_scale := scale
@onready var _base_yaw := rotation.y


func _ready() -> void:
	for child in find_children("*", "MeshInstance3D"):
		var material := (child as MeshInstance3D).get_active_material(0)
		# Each material plus its next_pass (the outline), so both fade together.
		while material is StandardMaterial3D:
			if not material in _materials:
				_materials.append(material)
			material = material.next_pass
	if aim:
		aim.target_changed.connect(_on_aim_target_changed)
	DialogueManager.line_shown.connect(_on_line_shown)


func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	_hop = move_toward(_hop, 0.0, delta * 2.5)
	var hop_height := sin(_hop * PI) * 0.025
	position = _base_position + Vector3(0.0, sin(t * 2.0) * 0.006 + hop_height, 0.0)
	rotation.z = sin(t * 1.3) * 0.06

	_alpha = move_toward(_alpha, _target_alpha, delta * 4.0)
	var shown := _alpha * (1.0 - lens.amount if lens else 1.0)
	for material in _materials:
		material.albedo_color.a = shown


## Hide Mote instantly (before the Ch. 1 opening introduces it).
func hide_instantly() -> void:
	visible = false


## Unfold from a crumpled speck into the fox: grows and spins into place.
func appear() -> void:
	visible = true
	scale = _base_scale * 0.05
	rotation.y = _base_yaw - PI
	AudioManager.play_sound("unfold")
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", _base_scale, 0.9)
	tween.tween_property(self, "rotation:y", _base_yaw, 0.9)
	await tween.finished


func _on_aim_target_changed(target: Dictionary) -> void:
	var aiming_at_something := target.has("bendable") or target.has("dream_error")
	_target_alpha = faded_alpha if aiming_at_something else 1.0


func _on_line_shown(line: Dictionary) -> void:
	if line.get("speaker", "") == "MOTE":
		_hop = 1.0
