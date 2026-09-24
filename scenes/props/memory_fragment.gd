extends StaticBody3D
## A Memory Fragment pickup. Tap E to collect. The text shown comes from
## data/fragments.json, so only `fragment_id` needs setting per copy.
## PLACEHOLDER look: a glowing yellow note on a small stand.

@export_range(1, 7) var fragment_id := 1

@onready var interactable: Interactable = $Interactable
@onready var label: Label3D = $Label3D


func _ready() -> void:
	# Already collected (e.g. after loading a save): don't show it again.
	if fragment_id in GameState.fragments_collected:
		queue_free()
		return
	var fragment := GameState.get_fragment(fragment_id)
	label.text = "Memory Fragment #%d\n%s" % [fragment_id, fragment.get("title", "?")]
	interactable.interacted.connect(_on_interacted)


func _on_interacted(_player: Node) -> void:
	GameState.collect_fragment(fragment_id)
	AudioManager.play_sound("pickup")
	queue_free()
