class_name TideKeeperFight
extends Node
## The GAMEPLAY of the Tide Keeper fight (Ch. 3 boss). The story around it is in
## area_3_boss.gd (same split as the Lamplighter and the Examiner).
##
## A NON-VIOLENT fight: Ren never attacks. The Keeper's hold on Ren is the water
## itself, and the boss bar shows how much is left.
##   Phase 1 (The Warm Current): slow COMFORT CURRENTS pull Ren toward the cozy
##     spots (the comfort zones), filling Drowsiness. Bend two drains open (the
##     bathtub and the kitchen sink). Each one lowers the water.
##   Phase 2 (The Pleading): the controls get slightly heavy. Two MEMORY
##     ILLUSIONS (Grandma, Mara) call and pull Ren in: reaching one heals the
##     Keeper and closes the last drain again (the water rises). The basement
##     grate and the rain gutter show up, each with an illusion copy; Echo Call
##     pops the copies (Bending one just pops it).
##   Then the water drains away (phase_won(2)) and the area script plays phase 3.

signal phase_won(phase: int)

## Water surface height (y) for 0..4 open drains. 4 = nearly drained.
const WATER_LEVELS := [9.0, 7.2, 5.4, 3.4, 0.35]
## Phase 1 ends at this many open drains; phase 2 at all four.
const PHASE_1_DRAINS := 2
## Comfort currents: one every CURRENT_EVERY seconds, for CURRENT_SECONDS.
const CURRENT_EVERY := 7.0
const CURRENT_SECONDS := 4.0
const CURRENT_SPEED := 1.5
const CURRENT_DROWSINESS := 3.0
## Phase 2: movement is slightly heavy.
const HEAVY := 0.72
## Illusions pull from this far (m), and catch Ren this close.
const ILLUSION_PULL_RANGE := 7.0
const ILLUSION_PULL_SPEED := 0.9
const ILLUSION_CATCH_RANGE := 1.6
const ILLUSION_RETURN_SECONDS := 6.0
const ILLUSION_CALL_EVERY := 9.0

@export var player: CharacterBody3D
@export var water: Area3D
@export var keeper: Node3D
## The four real drains, in order: bathtub, sink (phase 1), grate, gutter (phase 2).
@export var drains: Array[Drain] = []
## Illusion copies of the grate and the gutter (phase 2).
@export var fakes: Array[Drain] = []
## The memory illusions (memory_figure.tscn), and the conversation each calls with.
@export var illusions: Array[Node3D] = []
@export var illusion_lines: PackedStringArray = []
## Where the comfort currents pull to (the comfort zones).
@export var cozy_spots: Array[Node3D] = []
## The visible current: a vortex (Tube + Funnel children) laid between Ren and the spot.
@export var current_visual: Node3D

var phase := 0
var open_count := 0
var _active := false
var _current_timer := CURRENT_EVERY
var _current_left := 0.0
var _current_target: Node3D
var _illusion_away: Dictionary = {}  # illusion -> seconds until it returns
var _illusion_call_timer := 3.0
var _illusion_call_index := 0
var _water_tween: Tween
var _opened_order: Array[Drain] = []
var _said_current := false


func _ready() -> void:
	for drain in drains:
		drain.opened.connect(_on_drain_opened)
	for fake in fakes:
		fake.popped.connect(_on_fake_popped)
		fake.set_available(false)
	for i in range(PHASE_1_DRAINS, drains.size()):
		drains[i].set_available(false)
	for illusion in illusions:
		illusion.shown = 0.0
	if current_visual:
		current_visual.visible = false
	set_water_level(0, 0.0)
	# Falling asleep: Ren wakes at the checkpoint free of any pull (progress is kept).
	player.fell_asleep.connect(func():
		_end_current()
		for illusion in illusions:
			player.clear_flow(illusion))


func is_active() -> bool:
	return _active


func start_phase(number: int) -> void:
	phase = number
	_active = true
	_current_timer = CURRENT_EVERY * 0.6
	player.speed_multiplier = HEAVY if number == 2 else 1.0
	if number == 2:
		for i in range(PHASE_1_DRAINS, drains.size()):
			drains[i].set_available(true)
		for fake in fakes:
			if fake.scale.x > 0.5:
				fake.set_available(true)
		for illusion in illusions:
			illusion.fade_to(0.85, 1.5)
		_illusion_call_timer = 2.0


## Clear every hazard (before a cutscene, or when the fight ends).
func stop() -> void:
	_active = false
	_end_current()
	player.speed_multiplier = 1.0
	for illusion in illusions:
		player.clear_flow(illusion)


## Put the fight as it is after `count` drains (debug starts).
func set_progress(count: int) -> void:
	for i in drains.size():
		var drain := drains[i]
		if i < count:
			drain.set_available(true)
			drain.bend_node.used = true
			drain.open_drain()  # counted by _on_drain_opened
	set_water_level(open_count, 0.0)


## Lower/raise the water to the level for `count` open drains.
func set_water_level(count: int, seconds: float) -> void:
	var surface: float = WATER_LEVELS[clampi(count, 0, WATER_LEVELS.size() - 1)]
	# The water box is centered on its node: surface = origin.y + size.y / 2.
	var target_y: float = surface - water.size.y / 2.0
	if _water_tween:
		_water_tween.kill()
	if seconds <= 0.0:
		water.global_position.y = target_y
	else:
		_water_tween = create_tween().set_trans(Tween.TRANS_SINE)
		_water_tween.tween_property(water, "global_position:y", target_y, seconds)
	player.hud.set_boss_bar(1.0 - float(count) / drains.size())


func _on_drain_opened(drain: Drain) -> void:
	_opened_order.append(drain)
	open_count += 1
	set_water_level(open_count, 3.0)
	keeper.set_sadness(float(open_count) / drains.size())
	if not _active:
		return
	if open_count < drains.size():
		DialogueManager.start("ch3_drain_%d" % open_count, false)
	if phase == 1 and open_count >= PHASE_1_DRAINS:
		phase_won.emit(1)
	elif phase == 2 and open_count >= drains.size():
		phase_won.emit(2)


func _on_fake_popped(_drain: Drain, revealed: bool) -> void:
	if not revealed:
		DialogueManager.start("ch3_fake_drain", false)


# --- Every frame ------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	# eyes_open(): nothing runs during the falling-asleep black screen either.
	if not _active or player.is_movement_locked() or not player.eyes_open():
		return
	_update_currents(delta)
	if phase == 2:
		_update_illusions(delta)


## Every few seconds a slow, warm current pulls Ren toward the nearest cozy spot.
func _update_currents(delta: float) -> void:
	if _current_left > 0.0:
		_current_left -= delta
		var to_spot: Vector3 = _current_target.global_position - player.global_position
		if _current_left <= 0.0 or to_spot.length() < 1.0:
			_end_current()
			return
		player.set_flow(self, to_spot.normalized() * CURRENT_SPEED)
		if player.is_swimming:
			player.drowsiness.add(CURRENT_DROWSINESS * delta)
		_place_current_visual(_current_target.global_position)
		return
	_current_timer -= delta
	if _current_timer > 0.0 or cozy_spots.is_empty() or not player.is_swimming:
		return
	_current_timer = CURRENT_EVERY
	_current_left = CURRENT_SECONDS
	_current_target = _nearest(cozy_spots)
	AudioManager.play_sound_at("current", keeper.global_position, 2.0)
	keeper.exhale()
	if not _said_current:
		_said_current = true
		DialogueManager.start("ch3_current", false)


func _end_current() -> void:
	_current_left = 0.0
	player.clear_flow(self)
	if current_visual:
		current_visual.visible = false


## Lay the vortex from a little ahead of Ren (below the eyes, so it never covers the view)
## to the cozy spot, with the whirlpool funnel standing on the spot.
func _place_current_visual(to: Vector3) -> void:
	if current_visual == null:
		return
	var eyes: Vector3 = player.global_position + Vector3.UP * 1.0
	if eyes.distance_to(to) < 2.5:
		current_visual.visible = false
		return
	var from := eyes + (to - eyes).normalized() * 1.5 + Vector3.DOWN * 0.5
	var length := from.distance_to(to)
	current_visual.visible = true
	current_visual.global_position = from
	current_visual.look_at(to, Vector3.UP if absf((to - from).normalized().y) < 0.95 else Vector3.RIGHT)
	var tube: Node3D = current_visual.get_node("Tube")
	tube.position = Vector3(0.0, 0.0, -length / 2.0)
	tube.scale = Vector3(1.0, 1.0, length)
	# Keep the spiral's spacing the same however long the tube gets.
	tube.get_node("Mesh").get_active_material(0).set_shader_parameter("twist", length * 0.5)
	var funnel: Node3D = current_visual.get_node("Funnel")
	funnel.global_position = to + Vector3.UP * 1.3


## The illusions call out now and then, pull Ren in, and catch Ren if they get close.
func _update_illusions(delta: float) -> void:
	_illusion_call_timer -= delta
	for i in illusions.size():
		var illusion := illusions[i]
		if _illusion_away.has(illusion):
			_illusion_away[illusion] -= delta
			if _illusion_away[illusion] <= 0.0:
				_illusion_away.erase(illusion)
				illusion.fade_to(0.85, 1.2)
			continue
		var to_illusion: Vector3 = illusion.global_position - player.global_position
		# Caught only at the figure's own height: swimming far above it doesn't count.
		var level := absf(to_illusion.y) < 2.0
		to_illusion.y = 0.0
		var distance := to_illusion.length()
		if distance < ILLUSION_CATCH_RANGE and level:
			_caught_by(illusion)
		elif distance < ILLUSION_PULL_RANGE:
			player.set_flow(illusion, to_illusion.normalized() * ILLUSION_PULL_SPEED)
		else:
			player.clear_flow(illusion)
	if _illusion_call_timer <= 0.0 and not illusions.is_empty():
		_illusion_call_timer = ILLUSION_CALL_EVERY
		var index := _illusion_call_index % illusions.size()
		_illusion_call_index += 1
		var caller := illusions[index]
		if not _illusion_away.has(caller) and index < illusion_lines.size():
			AudioManager.play_sound_at("memory", caller.global_position + Vector3.UP * 1.5, 0.0)
			if not DialogueManager.is_active():
				DialogueManager.start(illusion_lines[index], false)


## Ren walked into a memory: it heals the Keeper and the water rises again (the
## last drain Ren opened closes). The illusion fades and comes back later.
func _caught_by(illusion: Node3D) -> void:
	player.clear_flow(illusion)
	_illusion_away[illusion] = ILLUSION_RETURN_SECONDS
	illusion.fade_to(0.0, 0.6)
	keeper.heal_pulse()
	if not _opened_order.is_empty():
		var drain: Drain = _opened_order.pop_back()
		drain.reseal()
		open_count -= 1
		set_water_level(open_count, 2.0)
		keeper.set_sadness(float(open_count) / drains.size())
	DialogueManager.start("ch3_illusion_caught", false)


func _nearest(nodes: Array[Node3D]) -> Node3D:
	var best: Node3D = nodes[0]
	for node in nodes:
		if node.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position):
			best = node
	return best
