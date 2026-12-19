extends Node3D
## Area 4-2: The Hall of Masks. A quiet, eerie walk before the end (Story Bible).
##
## Story flow:
##   0. Ren arrives (the water floor of 4-1 drained out here). A short look down
##      the hall: "Those faces. They're all... me."
##   1. Four porcelain masks line the hall (Ren the Failure, the Disappointment,
##      the Coward, the Lesser Sibling). Walking past one, it speaks one of
##      Ren's doubts. TAP E to break it: Ren answers it. Breaking masks is
##      OPTIONAL, but breaking all four is what unlocks the "Hold it" choice at
##      the end of the game (GameState.masks_broken, read by 4-boss).
##   2. The sleeping double doors at the end. Unlock (Anchor 3) opens them; the
##      passage beyond leads to the Throne (4-boss).
## Mote is gone: no hints. A small counter message shows how many masks are broken.

const MASK_COUNT := 4

var _all_said := false

@onready var player: CharacterBody3D = $Player
@onready var masks: Array[Node] = $Masks.get_children()
@onready var doors: Node3D = $Doors


func _ready() -> void:
	player.mote.hide_instantly()
	GameState.mote_hud_strength = 0.0
	player.air.drain_rate = 0.0
	for mask in masks:
		mask.broken.connect(_on_mask_broken)
	$Triggers/DoorsNear.triggered.connect(func(_p): _on_doors_near())
	# Also updates the objective: the doors can be unlocked before DoorsNear fires.
	doors.unlocked.connect(func():
		GameState.set_flag("4-2:doors_open")
		_update_objective())
	var start := GameState.debug_boss_start
	GameState.debug_boss_start = 0
	await get_tree().physics_frame
	match start:
		1:
			# Debug: every mask already broken (the True Ending requirement met).
			GameState.set_flag("4-2:opening")
			for mask in masks:
				mask.break_mask(true)
			_all_said = true
			_after_opening()
		2:
			# Debug: standing at the sleeping doors (masks as they are).
			GameState.set_flag("4-2:opening")
			player.global_position = $Markers/Doors.global_position
			GameState.set_checkpoint($Markers/Doors.global_position)
			_after_opening()
		_:
			if GameState.has_flag("4-2:opening") or GameState.debug_skip_cutscenes:
				GameState.set_flag("4-2:opening")
				_after_opening()
			else:
				_opening()


func _opening() -> void:
	await Cutscene.wait_until_safe(player)
	Cutscene.begin(player)
	await Cutscene.wait(self, 0.6)
	# Down the hall: the first mask glows on the left, the doors far away.
	await Cutscene.look_at(player, $Masks/MaskFailure.global_position + Vector3.UP * 1.75, 1.6)
	await Cutscene.wait(self, 0.6)
	await Cutscene.look_at(player, doors.global_position + Vector3.UP * 3.0, 1.6)
	await Cutscene.say("ch4_masks_enter")
	await Cutscene.look_level(player, 0.5)
	Cutscene.end(player)
	GameState.set_flag("4-2:opening")
	_after_opening()


func _after_opening() -> void:
	_update_objective()


func broken_count() -> int:
	var count := 0
	for mask in masks:
		if mask.is_broken:
			count += 1
	return count


func _update_objective() -> void:
	if GameState.has_flag("4-2:doors_open"):
		GameState.set_objective("Go through the doors.")
	else:
		GameState.set_objective("Walk the Hall of Masks to the sleeping doors.")


func _on_mask_broken(_mask: Node) -> void:
	var count := broken_count()
	GameState.show_message("Masks broken: %d / %d" % [count, MASK_COUNT])
	if count >= MASK_COUNT and not _all_said:
		_all_said = true
		GameState.set_flag("4-2:all_masks")
		# Let Ren's answer to the last mask finish first.
		while DialogueManager.is_active():
			await DialogueManager.dialogue_finished
		DialogueManager.start("ch4_masks_all", false)


func _on_doors_near() -> void:
	if doors.is_open:
		return
	while DialogueManager.is_active():
		await DialogueManager.dialogue_finished
	DialogueManager.start("ch4_doors", false)
	GameState.set_objective("Unlock the sleeping doors (tap E on the keyhole).")
	await doors.unlocked
	_update_objective()
