extends Area3D
## Warm Memory bubble: touching it restores Air, and can play a short memory
## (an ambient conversation, so the player keeps swimming).
## PLACEHOLDER look: a glowing warm orb.

@export var air_amount := 50.0
## Optional conversation id to play when popped (e.g. Mara teaching Ren to ride a bike).
@export var memory_conversation := ""
## Seconds until it comes back. 0 = never (used once).
@export var respawn_seconds := 0.0

@onready var _base_y := position.y


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _process(_delta: float) -> void:
	position.y = _base_y + sin(Time.get_ticks_msec() / 600.0 + _base_y) * 0.15


func _on_body_entered(body: Node3D) -> void:
	if not visible or not body.has_method("refill_air"):
		return
	body.refill_air(air_amount)
	AudioManager.play_sound("bubble")
	if not memory_conversation.is_empty():
		DialogueManager.start(memory_conversation, false)
	visible = false
	# Deferred: physics settings can't change during a physics callback.
	set_deferred("monitoring", false)
	if respawn_seconds > 0.0:
		await get_tree().create_timer(respawn_seconds).timeout
		visible = true
		monitoring = true
