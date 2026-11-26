extends StaticBody3D
## Anchor 2: Ren's own phone, buzzing somewhere in the Examiner's rubble, glowing,
## with 3 UNREAD MESSAGES FROM MARA. Tap E to dig it out (the area script listens
## to `taken`, hands out the Anchor through GameState.collect_anchor, and holds
## the phone up in front of Ren's eyes with hold_in_front()).
## PLACEHOLDER look: a dark slab with a glowing screen.

signal taken

@onready var interactable: Interactable = $Interactable
@onready var model: Node3D = $Model
@onready var screen_light: OmniLight3D = $Model/Light

var _buzzing := false
var _buzz_timer := 0.0
var _held := false


func _ready() -> void:
	interactable.interacted.connect(_on_interacted)
	interactable.enabled = false
	visible = false


## Starts buzzing in the rubble (the screen lights up).
func start_buzzing() -> void:
	visible = true
	_buzzing = true
	interactable.enabled = true


func _process(delta: float) -> void:
	if not _buzzing or _held:
		return
	# Vibrating: little jumps every 1.2 s, with the buzz.
	_buzz_timer -= delta
	var shaking := _buzz_timer > 0.6
	model.rotation.y = sin(Time.get_ticks_msec() / 12.0) * 0.08 if shaking else 0.0
	if _buzz_timer <= 0.0:
		_buzz_timer = 1.2
		AudioManager.play_sound_at("buzz", global_position, 0.0)


func _on_interacted(_player: Node) -> void:
	_buzzing = false
	interactable.enabled = false
	AudioManager.play_sound("pickup")
	taken.emit()


## Hold it up in front of the camera, screen toward Ren (the thumb hovers...).
func hold_in_front(camera: Camera3D) -> void:
	_held = true
	visible = true
	collision_layer = 0
	model.reparent(camera, false)
	# Rotated 90 degrees about X so the screen (its top face, +Y) faces the camera.
	model.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, -0.06, -0.42))
	model.scale = Vector3.ONE * 0.9


## Lower it again (it's in Ren's pocket now).
func put_away() -> void:
	if is_instance_valid(model):
		var tween := model.create_tween()
		tween.tween_property(model, "position:y", -0.6, 0.5)
		tween.tween_callback(model.queue_free)
	hide()
