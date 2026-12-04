extends Node3D
## A rigged townsfolk model (npc_*.tscn). The Tripo models come in a T-pose and
## the NPC clips only move the whole Rig, so this lowers the arms once at load.

## Degrees: (pitch, roll) per arm. Roll lowers a T-pose arm (- for the right).
@export var left_arm := Vector2(8, 72)
@export var right_arm := Vector2(8, -72)
@export var fore_arm_bend := 12.0

var poser := BonePoser.new()


func _ready() -> void:
	var skeleton: Skeleton3D = find_children("*", "Skeleton3D", true, false)[0]
	poser.name = "Poser"
	add_child(poser)
	poser.setup(skeleton, self, BonePoser.mixamo_names(
			["LeftArm", "RightArm", "LeftForeArm", "RightForeArm"]))
	poser.pose_to({"LeftArm": left_arm, "RightArm": right_arm,
			"LeftForeArm": Vector2(fore_arm_bend, 0), "RightForeArm": Vector2(fore_arm_bend, 0)}, 0.0)
