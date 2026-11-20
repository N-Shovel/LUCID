extends StaticBody3D
## The huge Dusk Lantern in the middle of the Lamplighter's arena (phase 3).
## The Lamplighter tries to light it; if it lights fully, the evening becomes
## permanent. The fight script sets its progress (0..1) and cracks its base.
## Pulse hits on the base are passed on through `pulsed`, so the fight decides
## whether they count (they don't while he's standing guard at it).
## The iron cage holds an ember heart that pulses as the lantern charges.

signal pulsed

const GLOW_COLOR := Color(0.85, 0.4, 0.7)

@onready var globe: Node3D = $Globe
@onready var light: OmniLight3D = $Light
@onready var cracks: Node3D = $Base/Cracks

var shattered := false

var _globe_material := StandardMaterial3D.new()
var _charge := 0.0
var _beat := 0.0


func _ready() -> void:
	add_to_group("pulse_target")
	var crystal := globe.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	_globe_material.emission_enabled = true
	_globe_material.emission = GLOW_COLOR
	_globe_material.metallic = 0.33
	_globe_material.roughness = 0.29
	crystal.material_override = _globe_material
	set_progress(0.0)
	set_cracks(0)


func _process(delta: float) -> void:
	if shattered:
		return
	_beat += delta * lerpf(2.2, 6.0, _charge)
	globe.rotate_y(delta * 0.42)
	globe.scale = Vector3.ONE * (1.0 + (0.018 + _charge * 0.07) * pow(maxf(0.0, sin(_beat)), 4.0))


## Called by Pulse.
func apply_pulse(_impulse: Vector3) -> void:
	pulsed.emit()


## Aim Pulse at the base.
func get_pulse_point() -> Vector3:
	return global_position + Vector3.UP * 0.8


## 0 = dark, 1 = fully lit (evening forever).
func set_progress(ratio: float) -> void:
	_charge = clampf(ratio, 0.0, 1.0)
	_globe_material.emission_energy_multiplier = 0.1 + 4.0 * ratio
	_globe_material.albedo_color = Color(0.25, 0.2, 0.3).lerp(GLOW_COLOR, ratio)
	light.light_energy = 6.0 * ratio
	light.omni_range = 4.0 + 16.0 * ratio


## Show the first `count` crack marks on the base.
func set_cracks(count: int) -> void:
	for i in cracks.get_child_count():
		cracks.get_child(i).visible = i < count


## Defeat: the cage and globe burst apart and the light goes out.
func shatter() -> void:
	if shattered:
		return
	shattered = true
	AudioManager.play_sound_at("shatter", global_position + Vector3.UP * 3.0, 6.0)
	set_progress(0.0)
	for part in [$Cage, globe]:
		var tween := create_tween().set_parallel()
		tween.tween_property(part, "scale", Vector3.ONE * 0.01, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tween.chain().tween_callback(part.hide)
	# The base is rubble now: low and dark, and no longer blocks the middle.
	var base_tween := create_tween()
	base_tween.tween_property($Base, "scale:y", 0.3, 0.6)
	$CollisionShape3D.set_deferred("disabled", true)


## Put it back as it was (debug jumps and respawns).
func reset() -> void:
	shattered = false
	for part in [$Cage, globe]:
		part.scale = Vector3.ONE
		part.show()
	$Base.scale = Vector3.ONE
	$CollisionShape3D.disabled = false
	set_progress(0.0)
	set_cracks(0)
