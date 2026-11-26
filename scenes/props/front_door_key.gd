extends StaticBody3D
## Anchor 3: the FRONT DOOR KEY Grandma gave Ren, glowing on the attic floor where
## the Tide Keeper lay. Hidden until appear(); tap E to take it (the area script
## listens to `taken` and calls GameState.collect_anchor(3)).
## PLACEHOLDER look: a small brass key made of primitives.

signal taken

@onready var interactable: Interactable = $Interactable
@onready var model: Node3D = $Model


func _ready() -> void:
	interactable.interacted.connect(_on_interacted)
	set_shown(false)


func set_shown(on: bool) -> void:
	visible = on
	collision_layer = 8 if on else 0
	interactable.enabled = on


## Fade in with a soft chime.
func appear() -> void:
	set_shown(true)
	model.scale = Vector3.ONE * 0.01
	AudioManager.play_sound_at("chime", global_position, 0.0)
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(model, "scale", Vector3.ONE, 0.8)


func _process(delta: float) -> void:
	if visible:
		model.rotate_y(delta * 1.2)


func _on_interacted(_player: Node) -> void:
	AudioManager.play_sound("pickup")
	taken.emit()
	set_shown(false)
