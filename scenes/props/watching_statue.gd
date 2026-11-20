extends StaticBody3D
## A lens-only dream error for the Lamplighter's arena: a bronze cat on the parapet.
## To the naked eye it's a sleeping statue with its eyes shut. Through the Dream
## Lens its eyes are open, glowing, and its head turns to follow you.
## Noticed: back to a sleeping statue, for good.

@onready var head: Node3D = $Head
@onready var lids: Node3D = $Head/Lids
@onready var eyes: Node3D = $Head/Eyes

var _amount := 0.0


func _ready() -> void:
	$DreamError.lens_amount_changed.connect(_show_wrongness)


## 0 = asleep (normal), 1 = eyes open and watching.
func _show_wrongness(amount: float) -> void:
	_amount = amount
	lids.visible = amount < 0.5
	eyes.visible = amount >= 0.5
	if amount <= 0.0:
		head.rotation.y = 0.0


func _process(delta: float) -> void:
	if _amount <= 0.0:
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	# Turn the head toward the player (only around Y, on its neck pivot).
	var to_player := head.global_position.direction_to(player.global_position)
	var local := global_basis.inverse() * to_player
	var target := atan2(-local.x, -local.z)
	head.rotation.y = lerp_angle(head.rotation.y, target, 1.0 - exp(-4.0 * delta))
