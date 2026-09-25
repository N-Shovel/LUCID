extends Node3D
## Phase 1 test room: one station per core system. Not part of the story.


func _ready() -> void:
	# A debug room: every ability is on here (Dawnbreak, Echo Call... as they get built).
	for ability in GameState.ABILITIES:
		GameState.set_ability(ability, true)
	# Give the player a moment to look around before Mote speaks.
	await get_tree().create_timer(1.2).timeout
	DialogueManager.start("test_mote_welcome", false)
