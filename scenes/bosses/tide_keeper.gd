extends StaticBody3D
## The Tide Keeper (Ch. 3 boss): a huge, gentle, whale-like creature with soft
## glowing eyes and barnacles shaped like family photos. It never attacks: the
## fight (tide_keeper_fight.gd) sends its comfort currents and illusions. This
## script is only the creature: drifting, growing sadder, lying down, closing
## its eyes and turning into rain that falls upward.
## Faces -Z (its eyes are at the -Z end). The body is the whale model ($Model).

## Tapped E on it ("Say goodbye.") once that's allowed.
signal goodbye

const EYES_WARM := Color(1.0, 0.85, 0.55)
const EYES_SAD := Color(0.5, 0.7, 1.0)

## 0 = content, 1 = heartbroken (eyes go pale blue, it sinks and drifts slower).
var sadness := 0.0
var lying := false

var _base_position: Vector3
var _base_rotation: Vector3
var _time := 0.0

## A see-through copy of the whale's material (dissolve fades it).
var body_material: StandardMaterial3D
@onready var eye_material: StandardMaterial3D = $EyeLeft.material_override
@onready var eyes: Array[Node3D] = [$EyeLeft, $EyeRight]
@onready var rain: GPUParticles3D = $Rain
@onready var interactable: Interactable = $Interactable


func _ready() -> void:
	for mesh: MeshInstance3D in $Model.find_children("*", "MeshInstance3D", true, false):
		body_material = mesh.get_active_material(0).duplicate()
		body_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		body_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
		mesh.material_override = body_material
	_base_position = position
	_base_rotation = rotation
	interactable.enabled = false
	interactable.interacted.connect(func(_p): goodbye.emit())
	_apply_sadness()


func _process(delta: float) -> void:
	if lying:
		return
	# Slow, heavy drifting, like breathing.
	_time += delta * (1.0 - 0.5 * sadness)
	position = _base_position + Vector3(0.0, sin(_time * 0.6) * 0.35 - sadness * 0.8, 0.0)
	rotation = _base_rotation + Vector3(sin(_time * 0.4) * 0.04, sin(_time * 0.25) * 0.08, sin(_time * 0.5) * 0.05)


## Where its eyes are (cutscenes look here).
func get_face_position() -> Vector3:
	return ($EyeLeft.global_position + $EyeRight.global_position) / 2.0


func set_sadness(amount: float, seconds: float = 1.5) -> void:
	var tween := create_tween()
	tween.tween_method(func(v: float):
		sadness = v
		_apply_sadness(), sadness, clampf(amount, 0.0, 1.0), maxf(seconds, 0.01))


func _apply_sadness() -> void:
	eye_material.emission = EYES_WARM.lerp(EYES_SAD, sadness)
	eye_material.albedo_color = eye_material.emission


## A soft glow when an illusion "heals" it (Ren walked toward a memory).
func heal_pulse() -> void:
	var tween := create_tween()
	tween.tween_property(eye_material, "emission_energy_multiplier", 6.0, 0.3)
	tween.tween_property(eye_material, "emission_energy_multiplier", 2.5, 1.0)
	AudioManager.play_sound_at("whale", get_face_position(), 4.0)


## The water is gone: it sinks onto the floor at `floor_position`, rolled onto its side.
func lie_down(floor_position: Vector3, seconds: float) -> void:
	lying = true
	if seconds <= 0.0:
		position = floor_position
		rotation = _base_rotation + Vector3(0, 0, 0.35)
		return
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "position", floor_position, seconds)
	tween.tween_property(self, "rotation", _base_rotation + Vector3(0, 0, 0.35), seconds)
	await tween.finished


func allow_goodbye(on: bool) -> void:
	interactable.enabled = on


func close_eyes(seconds: float) -> void:
	var tween := create_tween().set_parallel()
	for eye in eyes:
		tween.tween_property(eye, "scale:y", 0.08, maxf(seconds, 0.01))
	await tween.finished


## Its body becomes gentle rain that falls upward, and then it's gone.
func dissolve(seconds: float) -> void:
	interactable.enabled = false
	collision_layer = 0
	rain.emitting = true
	AudioManager.play_sound_at("rain_up", global_position, 4.0)
	if seconds <= 0.0:
		hide()
		rain.emitting = false
		return
	var tween := create_tween().set_parallel()
	tween.tween_property(body_material, "albedo_color:a", 0.0, seconds)
	tween.tween_property(eye_material, "albedo_color:a", 0.0, seconds * 0.6)
	tween.tween_property(eye_material, "emission_energy_multiplier", 0.0, seconds * 0.6)
	await tween.finished
	$Model.hide()
	for child in get_children():
		if child is MeshInstance3D:
			child.hide()
	await get_tree().create_timer(2.5).timeout
	rain.emitting = false
