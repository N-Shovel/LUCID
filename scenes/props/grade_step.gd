@tool
extends AnimatableBody3D
## One step of the Stairwell of Grades (area 2-3), with a big letter grade
## printed on its front. What it does when Ren lands on it:
## - D or F: it crumbles away at once (Ren falls). It comes back after a while.
## - A or B: it shoots up, far too high, carrying Ren with it, then sinks back.
## - C: nothing. It holds. ("Being okay is enough to move forward.")
##
## Local layout: the origin is the middle of the step's TOP surface. The front
## (with the letter) faces +Z, toward the bottom of the stairs.
## AnimatableBody3D: a solid body moved by code that carries whoever stands on it.
## @tool: the letter shows in the editor too.
## PLACEHOLDER look: a pale paper-colored block with a red ink letter.

signal crumbled
signal rose

const SIZE := Vector3(1.6, 0.55, 1.2)
## How high an A/B step rises, and how long it stays up.
const RISE_HEIGHT := 4.0
const RISE_SECONDS := 0.5
const HOLD_SECONDS := 2.5
const SINK_SECONDS := 1.5
## A crumbled step comes back after this long.
const RETURN_SECONDS := 4.0

@export_enum("A", "B", "C", "D", "F") var grade := "C":
	set(value):
		grade = value
		if is_node_ready():
			$Letter.text = value
			$TopLetter.text = value

var _home := Vector3.ZERO
var _busy := false
var _material: StandardMaterial3D
var _tween: Tween

@onready var mesh: MeshInstance3D = $Mesh
@onready var top_sensor: Area3D = $TopSensor


func _ready() -> void:
	$Letter.text = grade
	$TopLetter.text = grade
	if Engine.is_editor_hint():
		return
	_home = position
	# Each step gets its own material so one can fade without the others.
	_material = mesh.get_active_material(0).duplicate()
	mesh.material_override = _material
	top_sensor.body_entered.connect(_on_body_entered)


func is_stable() -> bool:
	return grade == "C"


func is_crumbling_grade() -> bool:
	return grade == "D" or grade == "F"


func is_rising_grade() -> bool:
	return grade == "A" or grade == "B"


## Back to its place right away (the area resets the stairs after a fall).
func reset() -> void:
	if _tween:
		_tween.kill()
	_busy = false
	position = _home
	rotation.z = 0.0
	collision_layer = 1
	visible = true
	_material.albedo_color.a = 1.0
	_material.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	$Letter.modulate.a = 1.0
	$TopLetter.modulate.a = 1.0


## D/F: gone the moment Ren's feet reach it (even mid-jump), so a quick
## hop can't cross it.
func _on_body_entered(body: Node3D) -> void:
	if _busy or not body.is_in_group("player") or not is_crumbling_grade():
		return
	# Only when coming down on top (not brushing past from below).
	if body.global_position.y >= global_position.y - 0.1:
		_crumble()


## A/B: rise only once Ren is really standing on it, so it carries them up
## instead of shoving them in mid-air.
func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or _busy or not is_rising_grade():
		return
	for body in top_sensor.get_overlapping_bodies():
		if body.is_in_group("player") and body.is_on_floor() and absf(body.global_position.y - global_position.y) < 0.1:
			_rise()
			return


func _crumble() -> void:
	_busy = true
	# Gone at once, so there's no hopping across a D.
	collision_layer = 0
	AudioManager.play_sound_at("crumble", global_position)
	crumbled.emit()
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tween = create_tween().set_parallel()
	var tween := _tween
	tween.tween_property(self, "position:y", _home.y - 5.0, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "rotation:z", randf_range(-0.6, 0.6), 1.0)
	tween.tween_property(_material, "albedo_color:a", 0.0, 1.0)
	tween.tween_property($Letter, "modulate:a", 0.0, 0.6)
	tween.tween_property($TopLetter, "modulate:a", 0.0, 0.6)
	tween.chain().tween_interval(RETURN_SECONDS)
	tween.chain().tween_callback(reset)


func _rise() -> void:
	_busy = true
	AudioManager.play_sound_at("rise", global_position)
	rose.emit()
	# Moved in physics frames, so it carries the player smoothly.
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var tween := _tween
	tween.tween_property(self, "position:y", _home.y + RISE_HEIGHT, RISE_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(HOLD_SECONDS)
	tween.tween_property(self, "position:y", _home.y, SINK_SECONDS).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func(): _busy = false)
