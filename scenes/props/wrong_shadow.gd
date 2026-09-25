extends StaticBody3D
## A lens-only dream error (Ch. 1): the mailbox's shadow looks normal until you
## raise the Dream Lens. Then it swings around to point TOWARD the lamp.
## Crossfades between the two shadows as the lens rises (see dream_error.gd).
## Once noticed, DreamError sends amount 0 for good: the shadow is normal again.

@onready var normal_shadow: MeshInstance3D = $NormalShadow
@onready var wrong_shadow: MeshInstance3D = $Shadow
@onready var _normal_material: StandardMaterial3D = normal_shadow.get_active_material(0)
@onready var _wrong_material: StandardMaterial3D = wrong_shadow.get_active_material(0)


func _ready() -> void:
	$DreamError.lens_amount_changed.connect(_show_wrongness)


## 0 = the normal shadow, 1 = the wrong one.
func _show_wrongness(amount: float) -> void:
	_normal_material.albedo_color.a = 0.75 * (1.0 - amount)
	_wrong_material.albedo_color.a = 0.75 * amount
