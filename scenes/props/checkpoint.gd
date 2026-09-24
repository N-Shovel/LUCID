extends Area3D
## Walk into it to save your respawn point. After "falling asleep deeper" you wake
## up here, facing the way the checkpoint faces (its blue -Z arrow in the editor).
## PLACEHOLDER look: a candle-like pillar that glows gold when active.

const INACTIVE_COLOR := Color(0.45, 0.35, 0.6)
const ACTIVE_COLOR := Color(1.0, 0.78, 0.4)

@onready var flame: MeshInstance3D = $Flame
@onready var light: OmniLight3D = $Light

var _material := StandardMaterial3D.new()


func _ready() -> void:
	# The debug menu lists every checkpoint in the area for teleporting.
	add_to_group("checkpoint")
	_material.emission_enabled = true
	flame.material_override = _material
	body_entered.connect(_on_body_entered)
	GameState.checkpoint_set.connect(_on_checkpoint_set)
	_set_active(false)


func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player") or _is_current():
		return
	GameState.set_checkpoint(global_position, global_rotation.y)
	GameState.show_message("Checkpoint")
	AudioManager.play_sound("checkpoint")


func _is_current() -> bool:
	return GameState.checkpoint_position.is_equal_approx(global_position)


func _on_checkpoint_set(_area: String, _position: Vector3) -> void:
	_set_active(_is_current())


func _set_active(active: bool) -> void:
	var color := ACTIVE_COLOR if active else INACTIVE_COLOR
	_material.albedo_color = color
	_material.emission = color
	_material.emission_energy_multiplier = 2.0 if active else 0.4
	light.light_color = color
	light.light_energy = 1.5 if active else 0.3
