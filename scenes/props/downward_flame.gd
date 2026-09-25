extends StaticBody3D
## A lens-only dream error for the Lamplighter's arena: a candle on the parapet.
## To the naked eye its flame burns up, like any flame. Through the Dream Lens the
## flame hangs DOWN from the wick. Noticed: it burns upward again, for good.

@onready var up_flame: MeshInstance3D = $FlameUp
@onready var down_flame: MeshInstance3D = $FlameDown
@onready var _up_material: StandardMaterial3D = up_flame.get_active_material(0)
@onready var _down_material: StandardMaterial3D = down_flame.get_active_material(0)


func _ready() -> void:
	$DreamError.lens_amount_changed.connect(_show_wrongness)


## 0 = burning up (normal), 1 = burning down.
func _show_wrongness(amount: float) -> void:
	_up_material.albedo_color.a = 1.0 - amount
	_down_material.albedo_color.a = amount
	# Hide a fully faded flame, or the lens shimmer (drawn on top) would show it.
	up_flame.visible = amount < 0.99
	down_flame.visible = amount > 0.01
