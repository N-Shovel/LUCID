extends Node3D
## Area 4-boss: the Throne Room. The Somnarch, the final choice and the way out
## of the dream. The fight's GAMEPLAY is in scenes/bosses/somnarch_fight.gd;
## this script owns the story around it (same split as the other bosses).
##
## Story flow:
##   1. Intro: a vast round platform floating in space, a throne of pillows,
##      blankets and stars in the middle. The Somnarch sits on it. "Hello, Ren."
##      It takes off its mask: under it is Ren's own face. "Then I'll make you stay."
##   2. Phase 1 (The Endless Dusk), Phase 2 (The Endless Test), Phase 3 (The
##      Endless Sleep): see somnarch_fight.gd. Between 1 and 2 the lights come
##      back and it splits into three; after 2, Ren: "Maybe I'll fail..."
##   3. The final choice: the water freezes, Ren and the Somnarch float face to
##      face; it's crying. Two glowing panels: "DESTROY IT." and, only if every
##      mask in the Hall of Masks was broken, "HOLD IT." (aim + tap E).
##   4. Destroy: it shatters. Hold: Ren's words, it softens into light and sinks
##      into Ren's chest; Mote comes back whole ("Told you we'd make it.").
##   5. ANCHOR 4: THE HEARTBEAT. The dream shatters into white light -> 4-end
##      (GameState.ending = "normal" or "true").
## Debug: GameState.debug_boss_start (F1 menu): 1..3 = that phase, 4 = the final
## choice with every mask broken, 5 = the final choice with a mask unbroken.

const ENTRY := Vector3(0, 0.1, 12.0)
const MASK_IDS := ["failure", "disappointment", "coward", "sibling"]
const ANCHOR_PAUSE := 4.5
## Where Ren floats for the final choice (in front of it, face to face).
const CHOICE_OFFSET := Vector3(0, -0.6, 3.2)

@onready var player: CharacterBody3D = $Player
@onready var fight: SomnarchFight = $Fight
@onready var somnarch: Somnarch = $Somnarch
@onready var navigation: NavigationRegion3D = $NavigationRegion3D
@onready var destroy_panel: Node3D = $Choice/Destroy
@onready var hold_panel: Node3D = $Choice/Hold
@onready var white_out: ColorRect = $Overlay/WhiteOut


func _ready() -> void:
	NavBaker.bake(navigation)
	_build_whirlpool()
	# The fight needs Dawnbreak, Echo Call and Unlock: by the throne Ren has
	# every earlier Anchor's ability, even if areas were skipped to get here.
	for chapter in GameState.ANCHOR_ABILITY:
		if chapter < 4:
			GameState.set_ability(GameState.ANCHOR_ABILITY[chapter], true)
	player.mote.hide_instantly()
	GameState.mote_hud_strength = 0.0
	player.air.drain_rate = 0.0
	destroy_panel.chosen.connect(func(_a): _on_destroy())
	hold_panel.chosen.connect(func(_a): _on_hold())
	destroy_panel.interactable.prompt = "Destroy it."
	hold_panel.interactable.prompt = "Hold it."
	GameState.set_objective("")
	var start := GameState.debug_boss_start
	GameState.debug_boss_start = 0
	await get_tree().physics_frame
	GameState.set_checkpoint(ENTRY, 0.0)
	match start:
		1, 2, 3:
			GameState.set_flag("4-boss:intro")
			# Phase 1 is fought in the mask; it comes off when Phase 2 begins.
			somnarch.set_unmasked(start >= 2)
			fight.set_progress(start)
			if start >= 2:
				somnarch.visible = false
			_show_bar()
			_run_fight(start)
		4, 5:
			GameState.set_flag("4-boss:intro")
			GameState.masks_broken.clear()
			if start == 4:
				GameState.masks_broken.assign(MASK_IDS)
			somnarch.set_unmasked(true)
			fight.set_progress(3)
			fight.phase = 3
			somnarch.global_position = SomnarchFight.FLOAT_POINT
			fight.set_flooded(true, 0.0)
			player.global_position = somnarch.global_position + CHOICE_OFFSET
			_show_bar()
			player.hud.set_boss_bar(0.0)
			_final_choice()
		_:
			_intro()


## The whirlpool: the same see-through vortex as the Tide Keeper's current
## (vortex.gdshader), here as two open funnels narrowing down onto the pillows. Only thin
## additive streaks are drawn, so Ren can always see the Somnarch through it. The fight
## spins the whole node.
const VORTEX_SHADER := preload("res://scenes/props/materials/vortex.gdshader")

func _build_whirlpool() -> void:
	# [top radius, bottom radius, height, streaks, twist, speed, strength]
	for funnel in [[14.0, 1.4, 11.6, 8.0, 3.0, 0.9, 0.35], [7.0, 0.8, 8.5, 5.0, 2.2, 1.4, 0.3]]:
		var mesh := CylinderMesh.new()
		mesh.top_radius = funnel[0]
		mesh.bottom_radius = funnel[1]
		mesh.height = funnel[2]
		mesh.radial_segments = 32
		mesh.rings = 8
		mesh.cap_top = false
		mesh.cap_bottom = false
		var material := ShaderMaterial.new()
		material.shader = VORTEX_SHADER
		material.render_priority = 1
		material.set_shader_parameter("tint", Color(0.7, 0.82, 1.0))
		material.set_shader_parameter("lines", funnel[3])
		material.set_shader_parameter("twist", funnel[4])
		material.set_shader_parameter("speed", funnel[5])
		material.set_shader_parameter("strength", funnel[6])
		material.set_shader_parameter("fade_in", 0.25)
		material.set_shader_parameter("fade_out", 0.15)
		mesh.material = material
		var cone := MeshInstance3D.new()
		cone.mesh = mesh
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# The narrow end sits on the pillows (top at y 1.4).
		cone.position = Vector3(0.0, 1.4 + funnel[2] / 2.0, 0.0)
		$Whirlpool.add_child(cone)


# --- Intro and the fight ----------------------------------------------------------------

func _intro() -> void:
	if GameState.has_flag("4-boss:intro") or GameState.debug_skip_cutscenes:
		GameState.set_flag("4-boss:intro")
		_show_bar()
		_run_fight(1)
		return
	await Cutscene.wait_until_safe(player)
	Cutscene.begin(player)
	await Cutscene.look_at(player, somnarch.get_face_position(), 2.0)
	# Ren walks up to the throne.
	var walk := player.create_tween().set_trans(Tween.TRANS_SINE)
	walk.tween_property(player, "global_position", Vector3(0, ENTRY.y, 6.5), 3.0)
	await walk.finished
	await Cutscene.look_at(player, somnarch.get_face_position(), 0.6)
	await Cutscene.say("ch4_boss_hello")
	# It keeps the mask on for Phase 1 (it comes off in _to_the_test).
	await Cutscene.say("ch4_boss_unmasked")
	# "(standing slowly, voice cracking) Then I'll make you stay."
	await somnarch.straighten(1.6)
	await Cutscene.look_level(player, 0.6)
	Cutscene.end(player)
	GameState.set_flag("4-boss:intro")
	_show_bar()
	_run_fight(1)


func _show_bar() -> void:
	player.hud.show_boss_bar("THE SOMNARCH", fight.health(), Color(0.75, 0.75, 0.95))


func _run_fight(from_phase: int) -> void:
	for phase in range(from_phase, 4):
		GameState.set_checkpoint(ENTRY, 0.0)
		fight.start_phase(phase)
		if phase == 1:
			DialogueManager.start("ch4_boss_phase1", false)
		await fight.phase_won
		if not is_inside_tree():
			return
		if phase == 1:
			await _to_the_test()
		elif phase == 2:
			await _find_out()
	_final_choice()


## Phase 1 -> 2: the lights come back and it takes off the mask: under it is Ren
## ("you and I are the same"). Then the arena becomes a lecture hall and it splits
## into three copies (all Ren, since the copies follow its mask).
func _to_the_test() -> void:
	fight.set_dark(false, 1.5)
	somnarch.set_dark(false)
	if GameState.debug_skip_cutscenes:
		somnarch.set_unmasked(true)
		somnarch.visible = false
		return
	await Cutscene.wait_until_safe(player)
	Cutscene.begin(player)
	await Cutscene.look_at(player, somnarch.get_face_position(), 1.2)
	await Cutscene.say("ch4_boss_same_before")
	await somnarch.unmask(2.0)
	await Cutscene.wait(self, 0.8)
	await Cutscene.say("ch4_boss_same")
	fight.lecture_hall.visible = true
	AudioManager.play_sound_at("bell", somnarch.global_position + Vector3.UP * 2.0, 2.0)
	await Cutscene.wait(self, 0.8)
	await somnarch.vanish(0.6)
	Cutscene.end(player)
	DialogueManager.start("ch4_boss_three", false)


## Phase 2 -> 3: "Maybe I'll fail. Maybe she won't forgive me. I still have to FIND OUT."
func _find_out() -> void:
	somnarch.visible = true
	somnarch.scale = Vector3.ONE
	somnarch.global_position = Vector3(0, 1.4, 0.2)
	if GameState.debug_skip_cutscenes:
		return
	await Cutscene.wait_until_safe(player)
	Cutscene.begin(player)
	await Cutscene.look_at(player, somnarch.get_face_position(), 1.2)
	await Cutscene.say("ch4_boss_find_out")
	Cutscene.end(player)


# --- The final choice -----------------------------------------------------------------

func _final_choice() -> void:
	GameState.set_flag("4-boss:reached")
	fight.stop()
	# The water freezes in place.
	player.clear_flow(fight)
	player.air.drain_rate = 0.0
	player.air.value = player.air.max_value
	player.calm_water = true
	fight.whirlpool.visible = false
	# The frozen water's surface (seen from below) no longer cuts across the view.
	fight.water.get_node("Surface").visible = false
	player.velocity = Vector3.ZERO
	player.hud.set_boss_bar(0.0)
	AudioManager.play_sound("cold")
	# Face to face in the frozen water, the Somnarch is crying.
	somnarch.cry(1.5)
	if not GameState.debug_skip_cutscenes:
		await Cutscene.wait_until_safe(player)
		Cutscene.begin(player)
		await Cutscene.look_at(player, somnarch.get_face_position(), 1.0)
		AudioManager.play_sound_at("sob", somnarch.get_face_position(), 0.0)
		await Cutscene.say("ch4_final_frozen")
		Cutscene.end(player)
	_place_panels()
	GameState.set_objective("Choose.")


func hold_available() -> bool:
	for id in MASK_IDS:
		if not id in GameState.masks_broken:
			return false
	return true


## The panels hang either side of the Somnarch, facing Ren.
func _place_panels() -> void:
	var face := somnarch.get_face_position()
	var to_ren: Vector3 = player.camera.global_position - face
	to_ren.y = 0.0
	to_ren = to_ren.normalized() if to_ren.length() > 0.1 else Vector3.BACK
	var side := to_ren.cross(Vector3.UP)
	# Small panels side by side just below its face, about 1.6 m in front of
	# Ren, so both fit in view with its face above them.
	var distance := Vector2(player.camera.global_position.x - face.x, player.camera.global_position.z - face.z).length()
	var middle := face + to_ren * maxf(distance - 1.6, 0.4) + Vector3.DOWN * 1.15
	var with_hold := hold_available()
	destroy_panel.global_position = middle + side * (0.72 if with_hold else 0.0)
	hold_panel.global_position = middle - side * 0.72
	for panel in [destroy_panel, hold_panel]:
		# Panels face +Z: turn them toward Ren.
		panel.global_rotation = Vector3(0, atan2(to_ren.x, to_ren.z), 0)
		panel.scale = Vector3.ONE * 0.27
	destroy_panel.set_shown(true)
	hold_panel.set_shown(with_hold)


func _hide_panels() -> void:
	destroy_panel.set_shown(false)
	hold_panel.set_shown(false)
	GameState.set_objective("")


## OPTION A: Ren attacks. The Somnarch shatters.
func _on_destroy() -> void:
	_hide_panels()
	if not GameState.debug_skip_cutscenes:
		Cutscene.begin(player)
		await Cutscene.look_at(player, somnarch.get_face_position(), 0.4)
		AudioManager.play_sound("pulse")
		await Cutscene.wait(self, 0.3)
	await somnarch.shatter()
	await _heartbeat("normal")


## OPTION B: Ren pulls it into a hug. It softens into light and sinks into Ren's
## chest; Mote's paper scraps unfold and become whole again.
func _on_hold() -> void:
	_hide_panels()
	if not GameState.debug_skip_cutscenes:
		Cutscene.begin(player)
		await Cutscene.look_at(player, somnarch.get_face_position(), 0.6)
		var close := player.create_tween().set_trans(Tween.TRANS_SINE)
		var near: Vector3 = somnarch.global_position + Vector3(0, -0.5, 1.4)
		close.tween_property(player, "global_position", near, 1.5)
		await close.finished
		await Cutscene.say("ch4_choice_hold")
		await somnarch.soften_into_light(player.camera.global_position - Vector3.UP * 0.5, 3.0)
		await Cutscene.look_level(player, 0.6)
		player.mote.set_soggy(0.0)
		await player.mote.appear()
		await Cutscene.say("ch4_mote_returns")
	else:
		somnarch.visible = false
		player.mote.set_soggy(0.0)
		player.mote.visible = true
	GameState.set_flag("4-boss:mote_back")
	await _heartbeat("true")


## ANCHOR 4: not an object but a sound filling the universe. Then white light.
func _heartbeat(ending: String) -> void:
	GameState.set_flag("4-boss:defeated")
	GameState.ending = ending
	player.hud.hide_boss_bar()
	if not player.is_in_cutscene():
		Cutscene.begin(player)
	GameState.collect_anchor(4)
	var pause := 0.2 if GameState.debug_skip_cutscenes else ANCHOR_PAUSE
	var beats := int(pause / 1.2) + 1
	for i in beats:
		AudioManager.play_sound("heartbeat")
		await Cutscene.wait(self, minf(1.2, pause))
	# The dream shatters into white light.
	var tween := create_tween()
	tween.tween_property(white_out, "color:a", 1.0, 0.2 if GameState.debug_skip_cutscenes else 2.0)
	await tween.finished
	GameState.go_to_area("4-end")
