extends Node3D
## Area 3-3: Mote's Confession. The big reveal (Story Bible).
##
## Story flow:
##   1. Ren swims up the narrow attic stairs. Mote sounds tired.
##   2. Halfway up, Mote stops and looks at its own paper body, which is going
##      soft and dissolving in the water: "I'm not a guide. I'm you."
##   3. Gameplay change: from here on Mote is too weak to give hints. The HUD
##      elements Mote controls (hint arrow, enemy warnings) dim
##      (GameState.mote_hud_strength), and Mote stays soggy.
##   4. Ren finds the way on their own: the attic hatch at the top (-> the Tide
##      Keeper, 3-boss).
## Still water (player.calm_water), Air drains, a few Warm Memory bubbles.

const AIR_DRAIN := 3.0
## How soft Mote is at the bottom of the stairs, and after the confession.
const MOTE_SOGGY := 0.45
const MOTE_SOGGY_AFTER := 0.85
## What's left of Mote's HUD after the confession (0 = gone, 1 = full).
const HUD_AFTER := 0.15

var confessed := false

@onready var player: CharacterBody3D = $Player
@onready var stairs_hint: HintMarker = $Hints/Stairs
@onready var mote_spot: Node3D = $MoteSpot
@onready var checkpoint_landing: Node3D = $CheckpointLanding


func _ready() -> void:
	player.calm_water = true
	player.air.drain_rate = AIR_DRAIN
	player.mote.set_soggy(MOTE_SOGGY)
	GameState.mote_hud_strength = 1.0
	$Triggers/Confession.triggered.connect(func(_p): _confession())
	var start := GameState.debug_boss_start
	GameState.debug_boss_start = 0
	await get_tree().physics_frame
	if start >= 1:
		# Debug: start after the confession, on the landing, with the HUD dimmed.
		player.global_position = checkpoint_landing.global_position
		player.rotation.y = checkpoint_landing.global_rotation.y
		GameState.set_checkpoint(checkpoint_landing.global_position, checkpoint_landing.global_rotation.y)
		_after_confession(true)
		return
	stairs_hint.active = true
	GameState.set_objective("Swim up the attic stairs")
	DialogueManager.start("ch3_attic_stairs", false)


func _confession() -> void:
	if confessed:
		return
	confessed = true
	stairs_hint.active = false
	if not GameState.debug_skip_cutscenes:
		await Cutscene.wait_until_safe(player)
		Cutscene.begin(player)
		# Mote stops. Ren turns to look at it: its paper is going soft.
		await Cutscene.look_at(player, mote_spot.global_position, 1.4)
		AudioManager.play_sound("soak")
		player.mote.set_soggy(MOTE_SOGGY_AFTER, 5.0)
		await Cutscene.wait(self, 1.2)
		await Cutscene.say("ch3_confession")
		# Mote's lights go out one by one: the arrow and the warnings fade.
		var tween := create_tween()
		tween.tween_property(GameState, "mote_hud_strength", HUD_AFTER, 2.0)
		await Cutscene.look_level(player, 1.0)
		await tween.finished
		Cutscene.end(player)
	_after_confession(GameState.debug_skip_cutscenes)


## `instantly` = no fades (debug start or skipped cutscene).
func _after_confession(instantly: bool) -> void:
	confessed = true
	GameState.set_flag("3-3:confession")
	if instantly:
		player.mote.set_soggy(MOTE_SOGGY_AFTER)
		GameState.mote_hud_strength = HUD_AFTER
	GameState.set_checkpoint(checkpoint_landing.global_position, checkpoint_landing.global_rotation.y)
	GameState.set_objective("Find the way into the attic")
	DialogueManager.start("ch3_after_confession", false)
