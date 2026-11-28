class_name SomnarchFight
extends Node
## The GAMEPLAY of the Somnarch fight (Ch. 4 final boss). The story around it
## (the pre-fight talk, the lines between phases, the final choice) is in
## area_4_boss.gd: same split as the other bosses. Each phase uses the power of
## a boss Ren already beat.
##
## PHASE 1 - The Endless Dusk (Lamplighter's power). The arena goes dark; only
##   its eyes glow. It throws DUSK ORBS (+30 Drowsiness), summons Drowsers and
##   blinks from spot to spot. Dawnbreak [Q] pins it in light (stunned): run in
##   and Pulse it (3 hits). Then four MOON LANTERNS keep the dark going: Bend
##   them out (hold E), faster than the Lamplighter's.
## PHASE 2 - The Endless Test (Examiner's power). A lecture hall; question marks
##   and red ink. It splits into THREE COPIES, each asking a question. Only one
##   is real: Echo Call [F] makes the real one's voice echo back (gold ripple).
##   Pulse the real one (3 rounds). Pulsing a fake shatters it and wakes a wave
##   of Echoes.
## PHASE 3 - The Endless Sleep (Tide Keeper's power). The arena floods. It floats
##   high above the throne; a whirlpool pulls Ren down into the pillows (they
##   fill Drowsiness) and Air drains fast. No bubbles at first, then four anchor
##   bubbles (the alarm, Mara's "Ren?", the key, the heartbeat) refill Air and
##   weaken the current. Reaching it ends the fight (phase_won(3)).
##
## Falling asleep keeps the progress (hits, lanterns, rounds) and restarts the
## current phase from the checkpoint.

signal phase_won(phase: int)

const ORB_SCENE := preload("res://scenes/bosses/dusk_orb.tscn")
const QUESTION_SCENE := preload("res://scenes/bosses/question_mark.tscn")
const INK_SCENE := preload("res://scenes/bosses/ink_mark.tscn")
const DROWSER_SCENE := preload("res://scenes/enemies/drowser.tscn")
const ECHO_SCENE := preload("res://scenes/enemies/echo.tscn")
const BUBBLE_SCENE := preload("res://scenes/props/memory_bubble.tscn")

## The platform is a circle this big (projectiles burn out at its edge).
const ARENA_RADIUS := 15.5
## Hazards never land closer than this to the throne in the middle.
const THRONE_CLEARANCE := 3.8

# Phase 1
const PHASE1_HITS := 3
const BLINK_EVERY := 7.0
const ORB_EVERY := 3.6
const MAX_ORBS := 3
const DROWSER_EVERY := 9.0
const MAX_DROWSERS := 3
const STUN_SECONDS := 5.0
const FULL_POWER_STUN_SECONDS := 7.5
## Phase 1 spots: a ring around the throne.
const PHASE1_RING := 9.0
## Phase 1: it walks after Ren between blinks (m/s), stopping this far away (m).
const STALK_SPEED := 1.1
const STALK_STOP := 5.0

# Phase 2
const PHASE2_HITS := 3
const COPY_RING := 8.0
const QUESTION_EVERY := 3.0
const MAX_QUESTIONS := 4
const INK_EVERY := 6.5
const ASK_EVERY := 4.5
const ECHOES_PER_WRONG := 3
const MAX_ECHOES := 6
const COPY_LINES := ["ch4_copy_fail", "ch4_copy_forgive", "ch4_copy_enough"]

# Phase 3
const AIR_DRAIN := 7.0
const PULL_SPEED := 2.3
const SWIRL_SPEED := 1.5
## Each anchor bubble Ren reaches leaves this much of the current.
const BUBBLE_WEAKEN := 0.75
const FIRST_BUBBLE_AFTER := 6.0
const BUBBLE_EVERY := 5.0
## Near the pillows of the throne, Drowsiness rises this fast.
const PILLOW_RANGE := 4.5
const PILLOW_DROWSINESS := 14.0
## How close Ren must swim to it (meters from its chest).
const REACH_RANGE := 3.0
const PLEAD_EVERY := 11.0
const ANCHOR_BUBBLES := [
	{"line": "ch4_anchor_alarm", "sound": "alarm"},
	{"line": "ch4_anchor_phone", "sound": "buzz"},
	{"line": "ch4_anchor_key", "sound": "key_jingle"},
	{"line": "ch4_anchor_heart", "sound": "heartbeat"},
]
## Phase 3: where the Somnarch floats (above the throne) and the water's surface.
const FLOAT_POINT := Vector3(0, 9.5, 0)
const FLOOD_SURFACE := 30.0

@export var player: CharacterBody3D
@export var somnarch: Somnarch
## The three Phase 2 copies (somnarch.tscn with is_copy on).
@export var copies: Array[Somnarch] = []
## Phase 1's moon lanterns (boss_lantern.tscn).
@export var moons: Array[Node3D] = []
## Where orbs, Drowsers, question marks, ink, Echoes and bubbles go. Keep it at the origin.
@export var summons_root: Node3D
## The arena's environment (dimmed in Phase 1).
@export var environment: Environment
## The arena's own lamps (off in Phase 1).
@export var arena_lights: Node3D
## The lecture hall (desks and boards), shown in Phase 2.
@export var lecture_hall: Node3D
## The flood (water_volume.tscn) and the ceiling that keeps Ren under it.
@export var water: Area3D
@export var ceiling: CollisionObject3D
## The glowing whirlpool streaks (spun in Phase 3).
@export var whirlpool: Node3D
## The throne's pillows (the middle of the whirlpool).
@export var throne_point: Node3D

## 0 = not fighting, 1..3 = the current phase.
var phase := 0
var hits := 0
var moons_out := 0
var rounds_won := 0
## Phase 3: anchor bubbles reached (0..4).
var anchors_heard := 0
var wrong_guesses := 0

var _active := false
var _run_id := 0
var _blink_timer := 0.0
var _orb_timer := 0.0
var _drowser_timer := 0.0
var _question_timer := 0.0
var _ink_timer := 0.0
var _ask_timer := 0.0
var _ask_index := 0
var _bubble_timer := 0.0
var _bubbles_spawned := 0
var _plead_timer := 0.0
var _between := false
var _tips: Dictionary = {}
var _phase_time := 0.0
var _snuffed_moons: Array[Node3D] = []
## Each moon lantern's collision layers (hidden moons get none).
var _moon_layers: Dictionary = {}
var _env_tween: Tween
var _water_tween: Tween
## The arena's normal look (Phase 1 dims it, Phase 2 brightens it).
var _normal_ambient := 0.4
var _normal_background := Color(0.02, 0.015, 0.05)


func _ready() -> void:
	somnarch.pulsed.connect(_on_somnarch_pulsed)
	somnarch.dawnbroken.connect(_on_somnarch_dawnbroken)
	for copy in copies:
		copy.pulsed.connect(_on_copy_pulsed.bind(copy))
		copy.visible = false
	for moon in moons:
		moon.snuffed.connect(_on_moon_snuffed)
		_moon_layers[moon] = moon.collision_layer
		# "Just like in the Lamplighter fight but faster" (his took 2.5 s).
		moon.get_node("Bend").bend_time = 1.4
		_show_moon(moon, false)
	player.fell_asleep.connect(_on_player_fell_asleep)
	player.respawned.connect(_on_player_respawned)
	if environment:
		_normal_ambient = environment.ambient_light_energy
		_normal_background = environment.background_color
	lecture_hall.visible = false
	set_flooded(false, 0.0)
	whirlpool.visible = false


func is_active() -> bool:
	return _active


## Health for the boss bar: each phase is a third of it.
func health() -> float:
	match phase:
		1:
			return 1.0 - (float(hits) / PHASE1_HITS + float(moons_out) / moons.size()) / 6.0
		2:
			return 2.0 / 3.0 - float(rounds_won) / PHASE2_HITS / 3.0
		3:
			if _active:
				var start := 12.0
				var distance := _chest().distance_to(player.global_position + Vector3.UP)
				return clampf(distance / start, 0.0, 1.0) / 3.0
			return 0.0
	return 1.0


# --- Starting and stopping ----------------------------------------------------------

func start_phase(number: int) -> void:
	phase = number
	_active = true
	_run_id += 1
	_between = false
	_phase_time = 0.0
	match phase:
		1:
			set_dark(true, 1.5)
			somnarch.set_dark(true)
			somnarch.end_stun()
			_blink_timer = 0.5 if hits < PHASE1_HITS else BLINK_EVERY
			_orb_timer = 2.0
			_drowser_timer = 4.0
			if hits >= PHASE1_HITS:
				_light_moons()
			else:
				GameState.set_objective("Dawnbreak [Q] to pin it in light, then Pulse it (%d/%d)" % [hits, PHASE1_HITS])
		2:
			set_dark(false, 1.0)
			lecture_hall.visible = true
			somnarch.visible = false
			_question_timer = 2.5
			_ink_timer = 4.0
			_new_round()
		3:
			lecture_hall.visible = false
			somnarch.visible = true
			somnarch.scale = Vector3.ONE
			somnarch.set_dark(false)
			somnarch.global_position = FLOAT_POINT
			somnarch.set_floating(true)
			set_flooded(true, 2.0)
			player.air.drain_rate = AIR_DRAIN
			player.calm_water = false
			whirlpool.visible = true
			anchors_heard = 0
			_bubbles_spawned = 0
			_bubble_timer = FIRST_BUBBLE_AFTER
			_plead_timer = 3.0
			GameState.set_objective("Swim to it. Against the current.")
	_update_bar()


## Clear every hazard and put it at rest (before a cutscene, or at the end).
func stop() -> void:
	_active = false
	_run_id += 1
	clear_summons()
	player.clear_flow(self)
	somnarch.end_stun()
	for copy in copies:
		copy.visible = false
	if phase == 1:
		for moon in moons:
			if moon.is_lit():
				_show_moon(moon, false)


func clear_summons() -> void:
	for node in summons_root.get_children():
		if node.has_method("burn_out"):
			node.burn_out()
		else:
			node.remove_from_group("enemy")
			node.set_physics_process(false)
			var tween := node.create_tween()
			tween.tween_property(node, "scale", Vector3.ONE * 0.05, 0.4)
			tween.tween_callback(node.queue_free)


func _win(won_phase: int) -> void:
	stop()
	if won_phase == 1:
		somnarch.hold_up_the_dark(false)
	_update_bar()
	phase_won.emit(won_phase)


## Put the fight as it is when `number` starts (debug starts): earlier phases won.
func set_progress(number: int) -> void:
	if number >= 2:
		hits = PHASE1_HITS
		moons_out = moons.size()
	if number >= 3:
		rounds_won = PHASE2_HITS


# --- The arena ------------------------------------------------------------------------

## Phase 1's darkness: the ambient light and the arena's lamps go out.
func set_dark(on: bool, seconds: float) -> void:
	if environment == null:
		return
	if _env_tween:
		_env_tween.kill()
	_env_tween = create_tween().set_parallel()
	var energy := 0.03 if on else _normal_ambient
	var background := Color(0.0, 0.0, 0.01) if on else _normal_background
	_env_tween.tween_property(environment, "ambient_light_energy", energy, maxf(seconds, 0.01))
	_env_tween.tween_property(environment, "background_color", background, maxf(seconds, 0.01))
	arena_lights.visible = not on


## Phase 3's flood: the water rises over everything (Ren can't reach the surface:
## the ceiling stops them first). Off = the water drains away below the platform.
func set_flooded(on: bool, seconds: float) -> void:
	var surface := FLOOD_SURFACE if on else -40.0
	var target_y: float = surface - water.size.y / 2.0
	if _water_tween:
		_water_tween.kill()
	if seconds <= 0.0:
		water.global_position.y = target_y
	else:
		_water_tween = create_tween().set_trans(Tween.TRANS_SINE)
		_water_tween.tween_property(water, "global_position:y", target_y, seconds)
	ceiling.collision_layer = 1 if on else 0
	if not on:
		player.air.drain_rate = 0.0


# --- Every frame -----------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not _active or player.is_movement_locked() or player._asleep:
		return
	_phase_time += delta
	match phase:
		1:
			_phase1_tick(delta)
		2:
			_phase2_tick(delta)
		3:
			_phase3_tick(delta)


func _phase1_tick(delta: float) -> void:
	if somnarch.visible:
		somnarch.face_toward(player.global_position, delta)
		_stalk(delta)
	if hits < PHASE1_HITS and not _between:
		_blink_timer -= delta
		if _blink_timer <= 0.0 and not somnarch.stunned:
			_blink_timer = BLINK_EVERY
			_blink()
	_orb_timer -= delta
	if _orb_timer <= 0.0 and somnarch.visible and not somnarch.stunned:
		_orb_timer = ORB_EVERY
		_throw_orb()
	_drowser_timer -= delta
	if _drowser_timer <= 0.0:
		_drowser_timer = DROWSER_EVERY
		_summon_drowser()
	if hits == 0 and _phase_time > 14.0:
		_tip_once("ch4_boss_dark_hint")


func _phase2_tick(delta: float) -> void:
	for copy in copies:
		if copy.visible:
			copy.face_toward(player.global_position, delta)
	if _between:
		return
	_ask_timer -= delta
	if _ask_timer <= 0.0:
		_ask_timer = ASK_EVERY
		_ask_next()
	_question_timer -= delta
	if _question_timer <= 0.0:
		_question_timer = QUESTION_EVERY
		_throw_question()
	_ink_timer -= delta
	if _ink_timer <= 0.0:
		_ink_timer = INK_EVERY
		_slam_ink()


func _phase3_tick(delta: float) -> void:
	whirlpool.rotation.y += delta * (0.4 + 0.8 * _strength())
	if not player.is_swimming:
		player.clear_flow(self)
	else:
		# Down and in toward the pillows, and around: the whirlpool.
		var center := throne_point.global_position
		var to_center := center - player.global_position
		var around := Vector3(-to_center.z, 0.0, to_center.x).normalized()
		var flow := to_center.normalized() * PULL_SPEED + around * SWIRL_SPEED
		player.set_flow(self, flow * _strength())
		if to_center.length() < PILLOW_RANGE:
			player.drowsiness.add(PILLOW_DROWSINESS * delta)
			_tip_once("ch4_boss_pillows")
	_bubble_timer -= delta
	if _bubble_timer <= 0.0 and _bubbles_spawned < ANCHOR_BUBBLES.size() and _open_bubbles() == 0:
		_bubble_timer = BUBBLE_EVERY
		_spawn_bubble()
	_plead_timer -= delta
	if _plead_timer <= 0.0:
		_plead_timer = PLEAD_EVERY
		somnarch.plead_gesture()
		if not DialogueManager.is_active():
			DialogueManager.start("ch4_boss_plead", false)
	_update_bar()
	if _chest().distance_to(player.global_position + Vector3.UP) < REACH_RANGE:
		_win(3)


# --- Phase 1: the Endless Dusk -----------------------------------------------------------

## Between blinks it walks after Ren in the dark (never onto the throne's pillows,
## never closer than STALK_STOP).
func _stalk(delta: float) -> void:
	var flat := Vector3(player.global_position.x, 0.0, player.global_position.z)
	var me := Vector3(somnarch.global_position.x, 0.0, somnarch.global_position.z)
	var next := me.move_toward(flat, STALK_SPEED * delta)
	if _between or somnarch.stunned or somnarch.scale.x < 0.99 or me.distance_to(flat) < STALK_STOP \
			or next.length() < THRONE_CLEARANCE or next.length() > ARENA_RADIUS - 1.0:
		somnarch.set_walking(false)
		return
	somnarch.step_toward(player.global_position, STALK_SPEED, delta)


## Vanish and reappear at another spot on the ring (its eyes first).
func _blink() -> void:
	var id := _run_id
	await somnarch.vanish(0.4)
	if id != _run_id:
		return
	await get_tree().create_timer(0.6).timeout
	# _between: the last hit landed mid-blink and _light_moons already sent it to the throne.
	if id != _run_id or _between:
		return
	await somnarch.appear_at(_ring_spot(PHASE1_RING, 6.0), 0.5)


## A spot on a ring around the throne, at least `min_from_player` from Ren.
func _ring_spot(radius: float, min_from_player: float) -> Vector3:
	var spot := Vector3.ZERO
	for attempt in 12:
		var angle := randf() * TAU
		spot = Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
		if spot.distance_to(Vector3(player.global_position.x, 0.0, player.global_position.z)) >= min_from_player:
			break
	return spot


func _throw_orb() -> void:
	var alive := summons_root.get_children().filter(func(n): return n.scene_file_path == ORB_SCENE.resource_path).size()
	if alive >= MAX_ORBS:
		return
	# It winds up and hurls it: the orb leaves its hand after the wind-up.
	var id := _run_id
	somnarch.throw_gesture()
	await get_tree().create_timer(Somnarch.WIND_UP).timeout
	if id != _run_id or not _active or not somnarch.visible or somnarch.stunned:
		return
	var orb := ORB_SCENE.instantiate()
	orb.arena_radius = ARENA_RADIUS
	orb.position = somnarch.global_position + Vector3.UP * 1.8 - somnarch.global_basis.z * 0.8
	summons_root.add_child(orb)
	orb.launch_toward(player.global_position)
	AudioManager.play_sound_at("dusk_orb", orb.position, 2.0)


func _summon_drowser() -> void:
	var drowsers := summons_root.get_children().filter(func(n): return n.is_in_group("enemy") and n.has_method("freeze"))
	if drowsers.size() >= MAX_DROWSERS:
		return
	var spot := _ring_spot(12.0, 8.0)
	if somnarch.visible and not somnarch.stunned:
		somnarch.summon_gesture()
	var drowser := DROWSER_SCENE.instantiate()
	drowser.position = spot
	drowser.notice_range = 30.0
	drowser.leash_range = 40.0
	summons_root.add_child(drowser)
	AudioManager.play_sound_at("yawn", spot + Vector3.UP)


func _on_somnarch_dawnbroken(full_power: bool) -> void:
	if phase != 1 or not _active or hits >= PHASE1_HITS or not somnarch.visible:
		return
	somnarch.stun(FULL_POWER_STUN_SECONDS if full_power else STUN_SECONDS)
	_blink_timer = BLINK_EVERY
	_tip_once("ch4_boss_stunned_hint")


func _on_somnarch_pulsed(_impulse: Vector3) -> void:
	if phase != 1 or not _active or hits >= PHASE1_HITS:
		return
	if not somnarch.stunned:
		AudioManager.play_sound_at("clink", somnarch.get_face_position(), 0.0)
		return
	hits += 1
	somnarch.flash_hit()
	somnarch.end_stun()
	AudioManager.play_sound_at("boss_hit", somnarch.get_face_position(), 6.0)
	_update_bar()
	if hits >= PHASE1_HITS:
		_light_moons()
	else:
		GameState.set_objective("Dawnbreak [Q] to pin it in light, then Pulse it (%d/%d)" % [hits, PHASE1_HITS])
		_blink_timer = 1.2


## Mid-phase: four moon lanterns keep the dark going. Back to the throne it goes.
func _light_moons() -> void:
	var id := _run_id
	_between = true
	for moon in moons:
		_show_moon(moon, not _moon_was_snuffed(moon))
	somnarch.set_walking(false)
	if somnarch.global_position.distance_to(throne_point.global_position) > 1.0:
		await somnarch.vanish(0.4)
		if id != _run_id:
			return
		await somnarch.appear_at(throne_point.global_position + Vector3.UP * 0.6, 0.6)
	# On the throne it holds the dark up with both arms while the moons burn.
	somnarch.hold_up_the_dark(true)
	_update_moon_objective()
	DialogueManager.start("ch4_boss_moons", false)


func _moon_was_snuffed(moon: Node3D) -> bool:
	return moon in _snuffed_moons


func _show_moon(moon: Node3D, lit: bool) -> void:
	moon.visible = lit or _moon_was_snuffed(moon)
	moon.set_state(lit)
	moon.collision_layer = _moon_layers[moon] if moon.visible else 0


func _on_moon_snuffed() -> void:
	if phase != 1 or not _active:
		return
	_snuffed_moons.clear()
	for moon in moons:
		if not moon.is_lit():
			_snuffed_moons.append(moon)
	moons_out = _snuffed_moons.size()
	_update_bar()
	if moons_out >= moons.size():
		_win(1)
	else:
		_update_moon_objective()


func _update_moon_objective() -> void:
	GameState.set_objective("Put out the moon lanterns: hold E (%d/%d)" % [moons_out, moons.size()])


# --- Phase 2: the Endless Test ------------------------------------------------------------

## The three copies take new places; one of them (at random) is the real one.
func _new_round() -> void:
	_between = false
	var angles: Array = [0, 1, 2, 3, 4, 5]
	angles.shuffle()
	var real_index := randi() % copies.size()
	for i in copies.size():
		var copy := copies[i]
		copy.is_real = i == real_index
		var angle: float = TAU * angles[i] / 6.0 + 0.3
		copy.appear_at(Vector3(cos(angle) * COPY_RING, 0.0, sin(angle) * COPY_RING), 0.6)
		copy.set_unmasked(not somnarch.masked)
	_ask_timer = 1.0
	_ask_index = 0
	GameState.set_objective("Only one is real. Echo Call [F] to hear which, then Pulse it (%d/%d)" % [rounds_won, PHASE2_HITS])


func real_copy() -> Somnarch:
	for copy in copies:
		if copy.is_real:
			return copy
	return null


## Each copy asks its question in turn (Story Bible).
func _ask_next() -> void:
	var visible_copies := copies.filter(func(c): return c.visible)
	if visible_copies.is_empty():
		return
	var copy: Somnarch = copies[_ask_index % copies.size()]
	var line: String = COPY_LINES[_ask_index % COPY_LINES.size()]
	_ask_index += 1
	if not copy.visible:
		return
	AudioManager.play_sound_at("whisper", copy.get_face_position(), 0.0)
	copy.ask_gesture()
	if not DialogueManager.is_active():
		DialogueManager.start(line, false)


func _throw_question() -> void:
	var alive := summons_root.get_children().filter(func(n): return n.scene_file_path == QUESTION_SCENE.resource_path).size()
	if alive >= MAX_QUESTIONS:
		return
	var throwers := copies.filter(func(c): return c.visible)
	if throwers.is_empty():
		return
	var copy: Somnarch = throwers.pick_random()
	copy.throw_gesture()
	var question := QUESTION_SCENE.instantiate()
	question.arena_radius = ARENA_RADIUS
	question.bounces = 0
	question.position = copy.global_position + Vector3.UP * 1.4
	summons_root.add_child(question)
	question.launch_toward(player.global_position)
	AudioManager.play_sound_at("question", question.position, 2.0)


## Red ink "rains from the sky": a red X near Ren.
func _slam_ink() -> void:
	var spot := Vector3(player.global_position.x, 0.0, player.global_position.z)
	spot += Vector3(randf_range(-1.2, 1.2), 0.0, randf_range(-1.2, 1.2))
	if spot.length() < THRONE_CLEARANCE:
		spot = spot.normalized() * THRONE_CLEARANCE if spot.length() > 0.01 else Vector3(0, 0, THRONE_CLEARANCE)
	var mark := INK_SCENE.instantiate()
	mark.position = spot.limit_length(ARENA_RADIUS - 1.0)
	mark.rotation.y = randf() * TAU
	summons_root.add_child(mark)


func _on_copy_pulsed(_impulse: Vector3, copy: Somnarch) -> void:
	if phase != 2 or not _active or _between or not copy.visible:
		return
	if copy.is_real:
		rounds_won += 1
		copy.flash_hit()
		AudioManager.play_sound_at("boss_hit", copy.get_face_position(), 6.0)
		_update_bar()
		_between = true
		var id := _run_id
		for other in copies:
			if other.visible:
				other.vanish(0.5)
		if rounds_won >= PHASE2_HITS:
			_win(2)
			return
		DialogueManager.start("ch4_boss_real_hit", false)
		await get_tree().create_timer(1.6).timeout
		if id == _run_id and _active:
			_new_round()
	else:
		wrong_guesses += 1
		copy.shatter()
		_wake_echoes()
		DialogueManager.start("ch4_boss_wrong", false)


## A wrong guess: a wave of Echoes wakes at the edge of the arena, behind Ren.
func _wake_echoes() -> void:
	var alive := summons_root.get_children().filter(func(n): return n.scene_file_path == ECHO_SCENE.resource_path).size()
	var back := player.global_basis.z
	back.y = 0.0
	for i in mini(ECHOES_PER_WRONG, MAX_ECHOES - alive):
		var direction := back.normalized().rotated(Vector3.UP, deg_to_rad(-40.0 + 40.0 * i))
		var spot := Vector3(player.global_position.x, 0.0, player.global_position.z) + direction * 9.0
		var echo := ECHO_SCENE.instantiate()
		echo.direct_chase = true
		echo.active = true
		echo.position = spot.limit_length(ARENA_RADIUS - 1.0)
		summons_root.add_child(echo)
	AudioManager.play_sound_at("whisper", player.global_position - back * 6.0, 2.0)


# --- Phase 3: the Endless Sleep ---------------------------------------------------------------

## 1 = the full current; each anchor bubble reached weakens it.
func _strength() -> float:
	return pow(BUBBLE_WEAKEN, anchors_heard)


func _chest() -> Vector3:
	return somnarch.global_position + Vector3.UP * 1.4


func _open_bubbles() -> int:
	var count := 0
	for node in summons_root.get_children():
		if node.scene_file_path == BUBBLE_SCENE.resource_path and node.visible:
			count += 1
	return count


## An anchor bubble appears on Ren's way to it (between Ren and the Somnarch).
func _spawn_bubble() -> void:
	var data: Dictionary = ANCHOR_BUBBLES[_bubbles_spawned]
	_bubbles_spawned += 1
	var bubble := BUBBLE_SCENE.instantiate()
	bubble.air_amount = 70.0
	bubble.memory_conversation = data["line"]
	var from := player.global_position + Vector3.UP
	bubble.position = from.lerp(_chest(), 0.35) + Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0))
	summons_root.add_child(bubble)
	bubble.visibility_changed.connect(_on_bubble_popped.bind(bubble, data), CONNECT_ONE_SHOT)
	AudioManager.play_sound_at(data["sound"], bubble.position, 2.0)
	if _bubbles_spawned == 1:
		_tip_once("ch4_boss_bubbles")


func _on_bubble_popped(bubble: Node3D, data: Dictionary) -> void:
	if bubble.visible or phase != 3 or not _active:
		return
	anchors_heard += 1
	AudioManager.play_sound(data["sound"])
	_bubble_timer = 1.5


# --- Falling asleep ------------------------------------------------------------------------------

func _on_player_fell_asleep() -> void:
	if not _active:
		return
	_run_id += 1
	clear_summons()
	player.clear_flow(self)


## Back at the checkpoint: the same phase again, with the progress kept.
func _on_player_respawned() -> void:
	if not _active:
		return
	if phase == 2:
		for copy in copies:
			copy.visible = false
	var heard := anchors_heard
	start_phase(phase)
	if phase == 3:
		# Progress is kept: anchors already heard stay heard (the current stays weaker),
		# and a bubble that was cleared unpopped comes back.
		anchors_heard = heard
		_bubbles_spawned = heard
		_update_bar()


# --- Helpers ------------------------------------------------------------------------------------

func _update_bar() -> void:
	player.hud.set_boss_bar(health())


func _tip_once(conversation: String) -> void:
	if _tips.has(conversation):
		return
	_tips[conversation] = true
	if not DialogueManager.is_active():
		DialogueManager.start(conversation, false)
