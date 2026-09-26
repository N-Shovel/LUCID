extends StaticBody3D
## A small story item you pick up with a tap of E (the Silent Classroom's key).
## Emits `taken` and disappears. The area script decides what having it means.

signal taken

@onready var interactable: Interactable = $Interactable


func _ready() -> void:
	interactable.interacted.connect(_on_interacted)


func _process(_delta: float) -> void:
	# A slow turn so it catches the eye.
	$Visual.rotation.y = Time.get_ticks_msec() / 900.0


func _on_interacted(_player: Node) -> void:
	AudioManager.play_sound("pickup")
	taken.emit()
	queue_free()
