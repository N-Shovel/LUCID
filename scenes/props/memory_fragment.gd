extends StaticBody3D
## A Memory Fragment pickup. Tap E to collect. The text shown comes from
## data/fragments.json, so only `fragment_id` needs setting per copy.
## PLACEHOLDER look: a glowing yellow note on a small stand.

@export_range(1, 7) var fragment_id := 1
## Off = just the note, no stand (e.g. stuck on a lamppost). Place the node
## so the note (1.05 m above the origin) sits where you want it.
@export var show_stand := true
## A fragment with a physical form, such as the broken alarm in the alley.
@export var pickup_model: PackedScene
## Optional: a conversation that plays when it's picked up, without stopping the
## player (Fragment #2, the broken alarm clock, plays Ren's voice).
@export var pickup_conversation := ""

@onready var interactable: Interactable = $Interactable
@onready var label: Label3D = $Label3D


func _ready() -> void:
	# Already collected (e.g. after loading a save): don't show it again.
	if fragment_id in GameState.fragments_collected:
		queue_free()
		return
	$Stand.visible = show_stand
	if pickup_model:
		$Note.hide()
		var model := pickup_model.instantiate() as Node3D
		add_child(model)
		model.position.y = 1.16
	var fragment := GameState.get_fragment(fragment_id)
	label.text = "Memory Fragment #%d\n%s" % [fragment_id, fragment.get("title", "?")]
	interactable.interacted.connect(_on_interacted)


func _on_interacted(_player: Node) -> void:
	GameState.collect_fragment(fragment_id)
	AudioManager.play_sound("pickup")
	if not pickup_conversation.is_empty():
		DialogueManager.start(pickup_conversation, false)
	queue_free()
