extends Node3D
## A person inside one of Ren's memories (Ch. 3): a soft, glowing, see-through
## figure. Mara at 16, Ren at 10, Grandma, the parents...
##
## With `appearance` set (a character model like town/child.glb), the model's
## shape is used, drawn entirely in the figure's glowing material. Without it, a
## simple capsule-and-head silhouette (PLACEHOLDER, see assets/NEEDED.md).
## Faces -Z, like the NPCs.
##
## Starts invisible. The area script fades it in and out (fade_to) and can shift
## its color (set_tint): warm gold while Ren remembers, pale blue for the parts
## Ren never heard (what Echo Call brings back).

const WARM := Color(1.0, 0.78, 0.5)
const ECHO := Color(0.55, 0.78, 1.0)
const COLD := Color(0.55, 0.62, 0.75)

@export var appearance: PackedScene
@export var model_scale := 1.0
## Only used without an appearance: total height in meters.
@export var height := 1.7
## The name on the placeholder label (hidden unless F1 shows labels).
@export var display_name := "Memory"
@export var tint := WARM

## 0 = invisible, 1 = fully there. Use fade_to() to change it smoothly.
var shown := 0.0:
	set(value):
		shown = clampf(value, 0.0, 1.0)
		_apply()

var _material: StandardMaterial3D
var _fade: Tween
var _tint_tween: Tween

@onready var _body: MeshInstance3D = $Body
@onready var _head: MeshInstance3D = $Head


func _ready() -> void:
	$Label3D.text = display_name
	# The material is "local to scene", so every figure has its own copy to tint.
	_material = _body.material_override
	_head.material_override = _material
	if appearance:
		_body.hide()
		_head.hide()
		var model: Node3D = appearance.instantiate()
		model.scale = Vector3.ONE * model_scale
		add_child(model)
		for mesh in model.find_children("*", "MeshInstance3D", true, false):
			(mesh as MeshInstance3D).material_override = _material
			(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		var scale_factor := height / 1.7
		_body.scale = Vector3.ONE * scale_factor
		_body.position.y *= scale_factor
		_head.scale = Vector3.ONE * scale_factor
		_head.position.y *= scale_factor
	_apply()


## Fade to `target` (0..1) over `seconds`.
func fade_to(target: float, seconds: float) -> Tween:
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(self, "shown", target, maxf(seconds, 0.01))
	return _fade


## Shift the glow color (WARM, ECHO, COLD...) over `seconds`.
func set_tint(color: Color, seconds: float = 0.0) -> void:
	if _tint_tween:
		_tint_tween.kill()
	if seconds <= 0.0:
		tint = color
		_apply()
		return
	_tint_tween = create_tween()
	_tint_tween.tween_method(func(c: Color):
		tint = c
		_apply(), tint, color, seconds)


func _apply() -> void:
	if _material == null:
		return
	visible = shown > 0.001
	_material.albedo_color = Color(tint, 0.55 * shown)
	_material.emission = tint
	_material.emission_energy_multiplier = 0.8 * shown
