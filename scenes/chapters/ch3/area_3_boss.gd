extends Node3D
## Area 3-boss: the flooded attic. The Tide Keeper (non-violent), the closing
## cutscene, Anchor 3 (the Front Door Key, which grants Unlock) and the way out
## to Chapter 4. The fight's GAMEPLAY is in scenes/bosses/tide_keeper_fight.gd;
## this script owns the story around it (same split as the other bosses).
##
## Story flow:
##   1. Intro: the attic, an air pocket at the top, the Tide Keeper filling the
##      water below. "Little one. You came home. Stay."
##   2. Phase 1 (The Warm Current): Bend the bathtub and kitchen sink drains open
##      while comfort currents pull Ren toward the cozy spots.
##   3. Phase 2 (The Pleading): memory illusions of Grandma and Mara; the grate
##      and the gutter, each with an illusion copy (Echo Call shows them up).
##   4. Phase 3 (Letting Go): the water is nearly gone and the Keeper lies on
##      the floor. Ren kneels beside it ("It's so quiet here..."), then "Say
##      goodbye.": it closes its eyes and becomes rain that falls upward.
##   5. Closing: the house is dry. The front door key glows where it lay:
##      ANCHOR 3 + Unlock. Mote says goodbye and dissolves into paper scraps.
##      Ren uses the key on the glowing keyhole in the attic's end wall: a door
##      appears, opening onto a starry void with an upside-down tower (-> 4-1).
## Debug: GameState.debug_boss_start (F1 menu): 1 = phase 1, 2 = phase 2,
## 3 = drained (phase 3), 4 = the closing (the key on the floor).

## Where Ren enters (the hatch in the attic floor) and every checkpoint is.
const ENTRY := Vector3(0, 0.3, 7.0)
const AIR_DRAIN := 3.0
const ANCHOR_PAUSE := 4.0
## How close Ren must come to the lying Keeper for the last conversation.
const KNEEL_RANGE := 5.5
const LULLABY_EVERY := 14.0

@onready var player: CharacterBody3D = $Player
@onready var fight: TideKeeperFight = $Fight
@onready var keeper: Node3D = $TideKeeper
@onready var water: Area3D = $Water
@onready var key: Node3D = $FrontDoorKey
@onready var exit_door: SealedDoor = $ExitDoor
@onready var lie_spot: Node3D = $LieSpot
@onready var keeper_hint: HintMarker = $Hints/Keeper

var _lullaby_left := 2.0
var _lullaby_on := true


func _ready() -> void:
	player.calm_water = true
	player.air.drain_rate = AIR_DRAIN
	player.mote.set_soggy(0.85)
	# Mote is too weak to give hints since the confession (3-3).
	GameState.mote_hud_strength = 0.15
	keeper.goodbye.connect(_on_goodbye)
	key.taken.connect(_on_key_taken)
	exit_door.unlocked.connect(func(): GameState.set_flag("3-boss:unlocked"))
	_show_exit(false)
	GameState.set_objective("")
	var start := GameState.debug_boss_start
	GameState.debug_boss_start = 0
	await get_tree().physics_frame
	GameState.set_checkpoint(ENTRY, 0.0)
	match start:
		1, 2:
			GameState.set_flag("3-boss:intro")
			_show_bar()
			if start == 2:
				fight.set_progress(TideKeeperFight.PHASE_1_DRAINS)
			_run_fight(start)
		3:
			GameState.set_flag("3-boss:intro")
			_show_bar()
			fight.set_progress(fight.drains.size())
			keeper.set_sadness(1.0, 0.0)
			await keeper.lie_down(lie_spot.global_position, 0.0)
			_letting_go()
		4:
			GameState.set_flag("3-boss:intro")
			_setup_defeated()
			_closing()
		_:
			_intro()


func _process(delta: float) -> void:
	if not _lullaby_on:
		return
	# The lullaby turns into a minor key as the water drops.
	_lullaby_left -= delta
	if _lullaby_left <= 0.0:
		_lullaby_left = LULLABY_EVERY
		var sad: bool = keeper.sadness >= 0.45
		AudioManager.play_sound_at("lullaby_minor" if sad else "lullaby", keeper.get_face_position(), -3.0)


# --- Intro and the fight --------------------------------------------------------

func _intro() -> void:
	if GameState.has_flag("3-boss:intro") or GameState.debug_skip_cutscenes:
		GameState.set_flag("3-boss:intro")
		_show_bar()
		_run_fight(1)
		return
	await Cutscene.wait_until_safe(player)
	Cutscene.begin(player)
	await Cutscene.look_at(player, keeper.get_face_position(), 2.0)
	AudioManager.play_sound_at("whale", keeper.get_face_position(), 4.0)
	await Cutscene.wait(self, 1.0)
	await Cutscene.say("ch3_boss_intro")
	await Cutscene.look_level(player, 0.6)
	Cutscene.end(player)
	GameState.set_flag("3-boss:intro")
	_show_bar()
	_run_fight(1)


func _show_bar() -> void:
	player.hud.show_boss_bar("THE TIDE KEEPER", 1.0 - float(fight.open_count) / fight.drains.size(), Color(0.45, 0.75, 0.95))


func _run_fight(from_phase: int) -> void:
	for phase in range(from_phase, 3):
		GameState.set_checkpoint(ENTRY, 0.0)
		if phase == 1:
			GameState.set_objective("Find the drains and Bend them open (hold E)")
			fight.start_phase(1)
			DialogueManager.start("ch3_boss_phase1", false)
		else:
			GameState.set_objective("Open the last two drains. Don't go to the memories. (Echo Call [F] shows what's real)")
			fight.start_phase(2)
		await fight.phase_won
		fight.stop()
		if phase == 1:
			await _pleading()
	_letting_go()


## Phase 1 -> 2: the Keeper conjures the memory illusions.
func _pleading() -> void:
	if GameState.debug_skip_cutscenes:
		return
	await Cutscene.wait_until_safe(player)
	Cutscene.begin(player)
	await Cutscene.look_at(player, keeper.get_face_position(), 1.2)
	AudioManager.play_sound_at("whale", keeper.get_face_position(), 4.0)
	keeper.call_out()
	for illusion in fight.illusions:
		illusion.fade_to(0.85, 1.5)
	await Cutscene.wait(self, 0.6)
	await Cutscene.look_at(player, fight.illusions[0].global_position + Vector3.UP * 1.5, 1.2)
	await Cutscene.say("ch3_boss_pleading")
	await Cutscene.look_level(player, 0.6)
	Cutscene.end(player)


# --- Phase 3: Letting Go ------------------------------------------------------------

func _letting_go() -> void:
	GameState.set_flag("3-boss:drained")
	fight.stop()
	for illusion in fight.illusions:
		illusion.fade_to(0.0, 1.5)
	player.hud.set_boss_bar(0.0)
	DialogueManager.start("ch3_boss_drained", false)
	# The water is nearly gone. It sinks to the floor, struggling to breathe.
	if not keeper.lying:
		keeper.lie_down(lie_spot.global_position, 0.0 if GameState.debug_skip_cutscenes else 3.0)
	GameState.set_objective("Go to the Tide Keeper")
	keeper_hint.active = true
	# Wait until Ren comes close (walking now: the water is only ankle-deep).
	while _flat_distance(player.global_position, lie_spot.global_position) > KNEEL_RANGE:
		await get_tree().physics_frame
		if not is_inside_tree():
			return  # the area was left (debug menu)
	keeper_hint.active = false
	if not GameState.debug_skip_cutscenes:
		await Cutscene.wait_until_safe(player)
		Cutscene.begin(player)
		await Cutscene.look_at(player, keeper.get_face_position(), 1.2)
		# Ren kneels beside it.
		await Cutscene.set_eye_height(player, -0.8, 1.0)
		await Cutscene.say("tide_keeper_letting_go")
		await Cutscene.wait(self, 0.8)
		await Cutscene.set_eye_height(player, 0.0, 0.8)
		Cutscene.end(player)
	keeper.allow_goodbye(true)
	GameState.set_objective("Say goodbye (tap E on the Tide Keeper)")
	DialogueManager.start("ch3_say_goodbye", false)


func _on_goodbye() -> void:
	keeper.allow_goodbye(false)
	GameState.set_objective("")
	_lullaby_on = false
	if GameState.debug_skip_cutscenes:
		keeper.dissolve(0.0)
	else:
		await Cutscene.wait_until_safe(player)
		Cutscene.begin(player)
		# Ren places a hand on it. It closes its eyes...
		await Cutscene.set_eye_height(player, -0.8, 0.8)
		await Cutscene.look_at(player, keeper.get_face_position(), 0.8)
		await Cutscene.wait(self, 1.0)
		await keeper.close_eyes(2.0)
		await Cutscene.wait(self, 0.8)
		# ...and its body becomes gentle rain that falls upward into the sky.
		keeper.dissolve(4.0)
		await Cutscene.set_eye_height(player, 0.0, 1.0)
		await Cutscene.look_at(player, keeper.global_position + Vector3.UP * 9.0, 3.0)
		await Cutscene.wait(self, 2.5)
		await Cutscene.look_level(player, 1.0)
		Cutscene.end(player)
	_closing()


# --- Closing, Anchor 3, Unlock ----------------------------------------------------

func _closing() -> void:
	GameState.set_flag("3-boss:defeated")
	player.hud.hide_boss_bar()
	# The house is dry and quiet.
	water.global_position.y = -60.0
	player.air.drain_rate = 0.0
	key.appear()
	GameState.set_objective("Something glows where it lay")
	DialogueManager.start("ch3_closing_key", false)


func _on_key_taken() -> void:
	GameState.set_objective("")
	GameState.collect_anchor(3)
	GameState.set_flag("3-boss:anchor")
	if not GameState.debug_skip_cutscenes:
		await Cutscene.wait_until_safe(player)
		Cutscene.begin(player)
		await Cutscene.look_level(player, 0.4)
		await Cutscene.wait(self, ANCHOR_PAUSE)
		await Cutscene.say("ch3_closing")
		# Mote dissolves into paper scraps that float into Ren's pocket.
		await player.mote.dissolve(2.5)
		await Cutscene.wait(self, 1.0)
		Cutscene.end(player)
	else:
		player.mote.visible = false
	GameState.mote_hud_strength = 0.0
	GameState.set_flag("3-boss:mote_gone")
	# Ren uses the key: a keyhole glows in the attic's end wall.
	_show_exit(true)
	GameState.set_objective("Use the key: tap E on the glowing keyhole")
	DialogueManager.start("ch3_find_keyhole", false)


func _show_exit(on: bool) -> void:
	exit_door.visible = on
	exit_door.interactable.enabled = on and exit_door.sealed
	exit_door.keyhole.collision_layer = 128 if on and exit_door.sealed else 0


# --- Helpers and debug set-up ------------------------------------------------------

## As it is right after the goodbye: no water, no Keeper.
func _setup_defeated() -> void:
	_lullaby_on = false
	fight.stop()
	fight.set_progress(fight.drains.size())
	keeper.dissolve(0.0)


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
