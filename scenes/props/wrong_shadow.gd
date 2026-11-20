extends StaticBody3D
## A lens-only dream error (Ch. 1): the mailbox's shadow looks normal until you
## raise the Dream Lens. Then it swings around to point TOWARD the lamp.
## Crossfades between the two shadows as the lens rises (see dream_error.gd).
## Once noticed, DreamError sends amount 0 for good: the shadow is normal again.

@onready var normal_shadow: MeshInstance3D = $NormalShadow
@onready var wrong_shadow: MeshInstance3D = $Shadow
@onready var _normal_material: StandardMaterial3D = normal_shadow.material_override
@onready var _wrong_material: StandardMaterial3D = wrong_shadow.material_override


func _ready() -> void:
	# The long post, rounded letterbox and raised flag give the cast shadow
	# a recognizable direction on the cobbles. Both poses use the same outline.
	var outline := PackedVector2Array([
		Vector2(0, -0.12), Vector2(0.13, -0.14), Vector2(0.23, -0.065),
		Vector2(1.65, -0.08), Vector2(1.69, -0.29), Vector2(2.33, -0.30),
		Vector2(2.47, -0.24), Vector2(2.55, -0.1), Vector2(2.55, 0.13),
		Vector2(2.46, 0.22), Vector2(2.58, 0.23), Vector2(2.58, 0.39),
		Vector2(2.38, 0.4), Vector2(2.38, 0.29), Vector2(1.69, 0.29),
		Vector2(1.65, 0.08), Vector2(0.23, 0.065), Vector2(0.13, 0.14), Vector2(0, 0.12)
	])
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in Geometry2D.triangulate_polygon(outline):
		var point := outline[index]
		surface.set_normal(Vector3.UP)
		surface.add_vertex(Vector3(point.x, 0, point.y))
	normal_shadow.mesh = surface.commit()
	wrong_shadow.mesh = normal_shadow.mesh
	for part: MeshInstance3D in $Mailbox.find_children("*", "MeshInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	$DreamError.lens_amount_changed.connect(_show_wrongness)


## 0 = the normal shadow, 1 = the wrong one.
func _show_wrongness(amount: float) -> void:
	normal_shadow.visible = amount < 1.0
	wrong_shadow.visible = amount > 0.0
	_normal_material.albedo_color.a = 0.75 * (1.0 - amount)
	_wrong_material.albedo_color.a = 0.75 * amount
