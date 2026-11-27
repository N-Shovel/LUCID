extends StaticBody3D
## One of the two huge glowing answer panels in Examiner Phase 3 ("YES" / "NO").
## Approved adaptation of the Bible's on-screen prompt: there's no mouse cursor,
## so the choices are panels in the world. Aim at one and tap E to answer.
## BOTH ARE TRAPS: the fight heals the Examiner and makes it stronger whichever
## one Ren picks. The real answer is to ignore them.
## Only aimable while shown (`set_shown`). Reachable from anywhere in the hall.

signal chosen(answer: String)

@export var answer := "YES"
@export var color := Color(0.4, 1.0, 0.5)

var _material: StandardMaterial3D

@onready var interactable: Interactable = $Interactable
@onready var label: Label3D = $Label
@onready var panel: MeshInstance3D = $Panel


func _ready() -> void:
	label.text = answer
	# Long answers ("DESTROY IT.") get a smaller font so they fit on the panel.
	label.font_size = mini(400, int(1300.0 / maxi(answer.length(), 1)))
	label.outline_size = 14
	label.outline_modulate = Color(1, 1, 1, 0.55)
	interactable.prompt = "Answer \"%s\"" % answer
	interactable.interacted.connect(func(_p): _on_chosen())
	_material = StandardMaterial3D.new()
	_material.albedo_color = Color(color, 0.85)
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.emission_enabled = true
	_material.emission = color
	_material.emission_energy_multiplier = 1.2
	panel.material_override = _material
	set_shown(false)


func set_shown(on: bool) -> void:
	visible = on
	interactable.enabled = on
	collision_layer = 8 if on else 0


func _process(_delta: float) -> void:
	if visible:
		# A slow, inviting pulse of light.
		_material.emission_energy_multiplier = 1.0 + 0.5 * sin(Time.get_ticks_msec() / 400.0)


func _on_chosen() -> void:
	AudioManager.play_sound_at("examiner", global_position, 4.0)
	var tween := create_tween()
	tween.tween_property(_material, "emission_energy_multiplier", 6.0, 0.08)
	tween.tween_property(_material, "emission_energy_multiplier", 1.0, 0.6)
	chosen.emit(answer)
