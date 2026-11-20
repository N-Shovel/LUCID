extends StaticBody3D
## A lens-only dream error for the Lamplighter's arena: the frozen dusk sun.
## A brass eyelet and a slight pendulum motion betray the stage prop. Through the
## Dream Lens you can see the rope it hangs from, like a stage prop.
## Noticed: the disc settles and its hardware disappears (see dream_error.gd).
## The closing cutscene of Ch. 1 makes this sun rise (the frozen sun moves again).

@onready var rope: MeshInstance3D = $Rope
@onready var _rope_material: StandardMaterial3D = rope.get_active_material(0)


func _ready() -> void:
	$DreamError.lens_amount_changed.connect(_show_wrongness)


## 0 = no rope (normal), 1 = the rope is fully visible.
func _show_wrongness(amount: float) -> void:
	_rope_material.albedo_color.a = amount
	rope.visible = amount > 0.0


func _process(_delta: float) -> void:
	# The suspension point stays fixed as the disc swings below it.
	var sway := sin(Time.get_ticks_msec() * 0.0023) * 0.65
	$Disc.position.z = sway
	$SuspensionEye.position.z = sway * 0.4


func restore_normal() -> void:
	set_process(false)
	$Disc.position.z = 0.0
	$SuspensionEye.hide()
