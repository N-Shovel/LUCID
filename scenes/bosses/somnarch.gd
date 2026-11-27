class_name Somnarch
extends Node3D
## The Somnarch (Ch. 4 final boss): a tall figure robed in blankets, wearing a
## smooth white porcelain mask. Under the mask is Ren's own face, exhausted.
## This node is only the LOOK and the hit-reactions; somnarch_fight.gd decides
## what a hit means (same split as the other bosses).
##
## The same scene is used for the three copies of Phase 2 (`is_copy`): only one
## is `is_real`, and only Echo Call can tell (its voice echoes back, with a gold
## ripple; a fake answers flat and grey). The Dream Lens can't tell them apart.
##
## PLACEHOLDER look: the cloaked figure model with a porcelain mask (masked), or
## the Ren model scaled up inside a blanket robe (unmasked). See assets/NEEDED.md.
## Faces -Z. 2.4 m tall.

## Pulse hit it (the fight decides if that counts: only while stunned, or the real copy).
signal pulsed(impulse: Vector3)
## A Dawnbreak reached it.
signal dawnbroken(full_power: bool)
## An Echo Call ring reached it.
signal echo_called

## A Phase 2 copy (the real one or a fake).
@export var is_copy := false
@export var is_real := true

const EYE_HEIGHT := 2.18
const STUN_COLOR := Color(1.0, 0.85, 0.5)
const EYE_COLOR := Color(0.75, 0.8, 1.0)

var stunned := false
var masked := true
## Phase 1: the arena is dark and only its eyes glow (its body shows while stunned).
var dark := false

var _stun_left := 0.0
var _eye_material := StandardMaterial3D.new()
var _mask_material := StandardMaterial3D.new()
var _robe_material := StandardMaterial3D.new()

@onready var masked_model: Node3D = $Masked
@onready var unmasked_model: Node3D = $Unmasked
@onready var mask: MeshInstance3D = $Mask
@onready var eyes: Node3D = $Eyes
@onready var eye_light: OmniLight3D = $Eyes/Light
@onready var glow: OmniLight3D = $Glow


func _ready() -> void:
	add_to_group("pulse_target")
	add_to_group("dawnbreak_target")
	if is_copy:
		add_to_group("echo_call_target")
	_build()
	set_unmasked(false)


func _process(delta: float) -> void:
	if stunned:
		_stun_left -= delta
		if _stun_left <= 0.0:
			end_stun()
	# A slow breathing bob, like something half asleep.
	var bob := sin(Time.get_ticks_msec() / 900.0 + position.x) * 0.04
	masked_model.position.y = bob
	unmasked_model.position.y = bob


# --- Look ---------------------------------------------------------------------

## The mask, the glowing eyes and the blanket robe (built here so the scene stays small).
func _build() -> void:
	_mask_material.albedo_color = Color(0.95, 0.94, 0.92)
	_mask_material.roughness = 0.15
	_mask_material.metallic_specular = 0.8
	_mask_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mask_mesh := SphereMesh.new()
	mask_mesh.radius = 0.16
	mask_mesh.height = 0.36
	mask_mesh.is_hemisphere = false
	mask.mesh = mask_mesh
	mask.material_override = _mask_material
	_eye_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_eye_material.albedo_color = EYE_COLOR
	for x in [-0.055, 0.055]:
		var eye := MeshInstance3D.new()
		var eye_mesh := SphereMesh.new()
		eye_mesh.radius = 0.025
		eye_mesh.height = 0.05
		eye.mesh = eye_mesh
		eye.material_override = _eye_material
		eye.position = Vector3(x, 0.0, 0.0)
		eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		eyes.add_child(eye)
	# The blanket robe around the unmasked Ren model: layered quilts, shoulders down.
	_robe_material.albedo_color = Color(0.32, 0.3, 0.46)
	_robe_material.roughness = 0.9
	for i in 3:
		var layer := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 0.3 + i * 0.05
		cylinder.bottom_radius = 0.55 + i * 0.08
		cylinder.height = 1.8 - i * 0.45
		layer.mesh = cylinder
		layer.material_override = _robe_material
		layer.position.y = (1.8 - i * 0.45) * 0.5 + i * 0.06
		unmasked_model.add_child(layer)


## Masked (the porcelain face) or unmasked (Ren's own tired face), instantly.
func set_unmasked(on: bool) -> void:
	masked = not on
	masked_model.visible = not on and _body_shown()
	unmasked_model.visible = on and _body_shown()
	mask.visible = not on and _body_shown()
	_mask_material.albedo_color.a = 1.0
	mask.position = Vector3(0.0, EYE_HEIGHT, -0.2)


## The pre-fight conversation: it lifts the mask away. Ren sees their own face.
func unmask(seconds: float = 2.0) -> void:
	AudioManager.play_sound_at("clink", global_position + Vector3.UP * EYE_HEIGHT, 0.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(mask, "position", Vector3(0.45, EYE_HEIGHT - 0.4, -0.35), seconds * 0.5)
	tween.tween_callback(func():
		masked_model.visible = false
		unmasked_model.visible = _body_shown()
		masked = false)
	tween.tween_property(mask, "position", Vector3(0.55, 0.15, -0.3), seconds * 0.5).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(_mask_material, "albedo_color:a", 0.0, seconds * 0.5)
	await tween.finished
	mask.visible = false


## Phase 1: only its eyes glow in the dark (the body shows again while stunned).
func set_dark(on: bool) -> void:
	dark = on
	_refresh_body()
	eye_light.light_energy = 1.4 if on else 0.4


func _body_shown() -> bool:
	return not dark or stunned


func _refresh_body() -> void:
	masked_model.visible = masked and _body_shown()
	mask.visible = masked and _body_shown() and _mask_material.albedo_color.a > 0.0
	unmasked_model.visible = not masked and _body_shown()


func get_face_position() -> Vector3:
	return eyes.global_position


func face_toward(point: Vector3, delta: float) -> void:
	var to_point := point - global_position
	to_point.y = 0.0
	if to_point.length() < 0.1:
		return
	var target_yaw := atan2(-to_point.x, -to_point.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, clampf(delta * 3.0, 0.0, 1.0))


# --- Hit reactions ------------------------------------------------------------

## Pinned by dawn light: its body shows, gold, for `seconds`.
func stun(seconds: float) -> void:
	stunned = true
	_stun_left = seconds
	_refresh_body()
	glow.light_color = STUN_COLOR
	glow.light_energy = 3.0
	_eye_material.albedo_color = STUN_COLOR


func end_stun() -> void:
	stunned = false
	_stun_left = 0.0
	_refresh_body()
	glow.light_energy = 0.0
	_eye_material.albedo_color = EYE_COLOR


## A white flash and a stagger.
func flash_hit() -> void:
	var tween := create_tween()
	glow.light_color = Color(1, 1, 1)
	tween.tween_property(glow, "light_energy", 6.0, 0.05)
	tween.tween_property(glow, "light_energy", 3.0 if stunned else 0.0, 0.4)
	var lean := create_tween()
	lean.tween_property(self, "rotation:x", -0.2, 0.1)
	lean.tween_property(self, "rotation:x", 0.0, 0.5)


## Shrink away to nothing (between hits, or a fake copy shattering).
func vanish(seconds: float = 0.5) -> void:
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3.ONE * 0.02, maxf(seconds, 0.01))
	await tween.finished
	visible = false


## Appear somewhere new (grows in).
func appear_at(point: Vector3, seconds: float = 0.6) -> void:
	global_position = point
	visible = true
	scale = Vector3.ONE * 0.02
	var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector3.ONE, maxf(seconds, 0.01))
	await tween.finished


## A fake copy breaks apart like porcelain.
func shatter(color: Color = Color(0.9, 0.9, 0.95)) -> void:
	AudioManager.play_sound_at("shatter", global_position + Vector3.UP * 1.5, 4.0)
	CollapseDebris.burst(get_parent(), global_position + Vector3.UP * 1.2, 14, 1.0, color, 25.0)
	await vanish(0.15)


## The True Ending: its body softens into light that drifts into Ren's chest.
func soften_into_light(target: Vector3, seconds: float = 3.0) -> void:
	glow.light_color = Color(1.0, 0.9, 0.7)
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(glow, "light_energy", 8.0, seconds * 0.4)
	tween.tween_property(self, "global_position", target, seconds).set_delay(seconds * 0.3)
	tween.tween_property(self, "scale", Vector3.ONE * 0.02, seconds).set_delay(seconds * 0.3)
	await tween.finished
	visible = false


# --- Group callbacks ----------------------------------------------------------

func apply_pulse(impulse: Vector3) -> void:
	if visible:
		pulsed.emit(impulse)


func get_pulse_point() -> Vector3:
	return global_position + Vector3.UP * 1.4


func on_dawnbreak(full_power: bool) -> void:
	if visible:
		dawnbroken.emit(full_power)


## Echo Call: the real copy's voice comes back from where it stands (3D sound and
## a gold ripple); a fake answers flat (a small grey shimmer).
func on_echo_call(_origin: Vector3) -> void:
	if not visible or not is_copy:
		return
	echo_called.emit()
	var feet := global_position
	if is_real:
		AudioManager.play_sound_at("real_voice", get_face_position(), 4.0)
		EchoCall.spawn_ring(get_parent(), feet, 5.0, 1.4, Color(1.0, 0.82, 0.4))
		var tween := create_tween()
		glow.light_color = Color(1.0, 0.82, 0.4)
		tween.tween_property(glow, "light_energy", 4.0, 0.1)
		tween.tween_property(glow, "light_energy", 0.0, 1.6)
	else:
		AudioManager.play_sound_at("fake_voice", get_face_position(), -6.0)
		EchoCall.spawn_ring(get_parent(), feet, 1.4, 0.6, Color(0.55, 0.55, 0.6))
