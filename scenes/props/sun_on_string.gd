extends StaticBody3D
## A lens-only dream error for the Lamplighter's arena: the frozen dusk sun.
## To the naked eye it's just the sun, half-sunk on the horizon. Through the
## Dream Lens you can see the rope it hangs from, like a stage prop.
## Noticed: the rope is gone for good (see dream_error.gd).
## The closing cutscene of Ch. 1 makes this sun rise (the frozen sun moves again).

@onready var rope: MeshInstance3D = $Rope
@onready var _rope_material: StandardMaterial3D = rope.get_active_material(0)


func _ready() -> void:
	$DreamError.lens_amount_changed.connect(_show_wrongness)


## 0 = no rope (normal), 1 = the rope is fully visible.
func _show_wrongness(amount: float) -> void:
	_rope_material.albedo_color.a = amount
	rope.visible = amount > 0.0
