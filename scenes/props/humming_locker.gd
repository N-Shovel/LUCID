extends StaticBody3D
## A school locker that looks like all the others, until it HUMS (Loop 2 of
## area 2-1: "A locker is humming. Open it to find a hall pass with a new room
## number."). While humming it buzzes (a low sound from inside), rattles a
## little and glows at the seams, and tapping E opens it. Inside: the hall pass.

signal opened

## What the hall pass inside says.
@export var pass_text := "HALL PASS\nROOM 2-F"
## Seconds between hums.
@export var hum_interval := 1.4

var humming := false
var is_open := false

var _hum_timer := 0.0

@onready var hinge: Node3D = $Hinge
@onready var door_mesh: Node3D = $Hinge/Door
@onready var interactable: Interactable = $Hinge/Door/Interactable
@onready var seams: MeshInstance3D = $Seams
@onready var paint: ShaderMaterial = $Hinge/Door/Paint.material_override
@onready var hall_pass: Node3D = $HallPass


func _ready() -> void:
	$HallPass/Label3D.text = pass_text
	interactable.interacted.connect(_on_interacted)
	set_humming(false)


func set_humming(on: bool) -> void:
	humming = on
	seams.visible = on
	paint.set_shader_parameter("humming", 1.0 if on else 0.0)
	interactable.enabled = on and not is_open
	if not on:
		door_mesh.position.x = 0.235


## Back to an ordinary, closed locker (a new loop begins).
func reset() -> void:
	is_open = false
	hinge.rotation_degrees.y = 0.0
	hall_pass.visible = false
	set_humming(false)


func _process(delta: float) -> void:
	if not humming or is_open:
		return
	# Rattle: the door shivers a few millimeters.
	door_mesh.position.x = 0.235 + sin(Time.get_ticks_msec() * 0.09) * 0.004
	_hum_timer -= delta
	if _hum_timer <= 0.0:
		_hum_timer = hum_interval
		AudioManager.play_sound_at("hum", global_position + Vector3.UP * 1.2, -4.0)


func _on_interacted(_player: Node) -> void:
	if is_open or not humming:
		return
	is_open = true
	interactable.enabled = false
	seams.visible = false
	paint.set_shader_parameter("humming", 0.0)
	hall_pass.visible = true
	AudioManager.play_sound_at("locker", global_position + Vector3.UP * 1.2)
	var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(hinge, "rotation_degrees:y", -105.0, 0.5)
	opened.emit()
