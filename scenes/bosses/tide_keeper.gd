extends StaticBody3D
## The Tide Keeper (Ch. 3 boss): a huge, gentle, whale-like creature with soft
## glowing eyes and barnacles shaped like family photos. It never attacks: the
## fight (tide_keeper_fight.gd) sends its comfort currents and illusions. This
## script is only the creature: drifting, growing sadder, lying down, closing
## its eyes and dissolving into rising light and bubbles.
## Faces -Z (its eyes are at the -Z end). The body is the whale model ($Model).
##
## Body language: the whale's bones are posed in code by a BonePoser (the Tripo
## model has a spine chain, a tail with two flukes, two pectoral fins and a
## head, but no animation clips). It swims in place: a slow wave runs down its
## spine to the flukes, its fins scull, and its head follows Ren. It sighs out
## each comfort current, lifts its head to call up the memories, wriggles when
## an illusion heals it, droops as it grows sadder, heaves for breath once it
## lies on the floor, and goes still when it closes its eyes.

## Tapped E on it ("Say goodbye.") once that's allowed.
signal goodbye

const EYES_WARM := Color(1.0, 0.85, 0.55)
const EYES_SAD := Color(0.5, 0.7, 1.0)

## 0 = content, 1 = heartbroken (eyes go pale blue, it sinks and drifts slower).
var sadness := 0.0
var lying := false

var _base_position: Vector3
var _base_rotation: Vector3
var _time := 0.0

## Bone names in the whale model. The tail chain runs from Spine1 to the flukes.
const BONES := {"Spine0": "tripo__Spine_0", "Spine1": "tripo__Spine_1", "Spine2": "tripo__Spine_2",
		"Spine3": "tripo__Spine_3", "Tail": "bone_5", "FlukeA": "bone_6", "FlukeB": "bone_7",
		"FinA": "bone_8", "FinB": "bone_9", "Head": "tripo__Head_0"}
## The tail wave: degrees of up-and-down swing for each bone, front to back.
const TAIL_CHAIN := ["Spine1", "Spine2", "Spine3", "Tail", "FlukeA", "FlukeB"]
const TAIL_SWING := [3.0, 5.0, 7.0, 9.0, 12.0, 12.0]
## Which way each fin's roll lowers it (set from the model's fin positions).
var _fin_down := {"FinA": 1.0, "FinB": -1.0}

var poser := BonePoser.new()
## How hard it swims (1 = normal; 2 = a happy flick; it slows as it saddens).
var _swim := 1.0
var _swim_phase := 0.0
## Lying on the floor: how hard it struggles for breath (0 = still).
var _struggle := 0.0
var _breath_phase := 0.0
## Extra head lift (degrees) for exhale/call_out, blended by tweens.
var _head_lift := 0.0
## The head's turn toward Ren (radians), smoothed.
var _head_yaw := 0.0
## The model's own scale (the exhale swells it a little). Read from the node:
## its transform also turns it around, so never write a negative scale.
var _model_scale := Vector3.ONE

## A see-through copy of the whale's material (dissolve fades it).
var body_material: StandardMaterial3D
@onready var eye_material: StandardMaterial3D = $EyeLeft.material_override
@onready var eyes: Array[Node3D] = [$EyeLeft, $EyeRight]
@onready var motes: GPUParticles3D = $Motes
@onready var bubbles: GPUParticles3D = $Bubbles
@onready var interactable: Interactable = $Interactable


func _ready() -> void:
	for mesh: MeshInstance3D in $Model.find_children("*", "MeshInstance3D", true, false):
		body_material = mesh.get_active_material(0).duplicate()
		body_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		body_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
		mesh.material_override = body_material
	_base_position = position
	_base_rotation = rotation
	interactable.enabled = false
	interactable.interacted.connect(func(_p): goodbye.emit())
	var skeleton: Skeleton3D = $Model.find_children("*", "Skeleton3D", true, false)[0]
	poser.name = "Poser"
	add_child(poser)
	poser.setup(skeleton, self, BONES)
	_model_scale = $Model.scale
	# A fin rolled "down" swings toward the floor: the fin on the frame's +X
	# side lowers with a negative roll.
	for fin in _fin_down:
		var fin_position: Vector3 = global_transform.affine_inverse() * skeleton.global_transform \
				* skeleton.get_bone_global_rest(skeleton.find_bone(BONES[fin])).origin
		_fin_down[fin] = -1.0 if fin_position.x > 0.0 else 1.0
	_apply_sadness()


func _process(delta: float) -> void:
	_pose_body(delta)
	if lying:
		return
	# Slow, heavy drifting, like breathing.
	_time += delta * (1.0 - 0.5 * sadness)
	position = _base_position + Vector3(0.0, sin(_time * 0.6) * 0.35 - sadness * 0.8, 0.0)
	rotation = _base_rotation + Vector3(sin(_time * 0.4) * 0.04, sin(_time * 0.25) * 0.08, sin(_time * 0.5) * 0.05)


## The swim cycle (or, lying down, the struggle to breathe), as bone turns.
func _pose_body(delta: float) -> void:
	var cycle := poser.cycle
	if not lying:
		# A wave runs down the spine to the flukes; slower and weaker as it saddens.
		_swim_phase += delta * 1.7 * _swim * (1.0 - 0.45 * sadness)
		var strength := _swim * (1.0 - 0.4 * sadness)
		for i in TAIL_CHAIN.size():
			var swing: float = TAIL_SWING[i] * strength * sin(_swim_phase - i * 0.65)
			cycle[TAIL_CHAIN[i]] = Vector3(deg_to_rad(swing), 0.0, 0.0)
		# The fins scull in time with the tail; they hang lower when it's sad.
		var fin: float = 12.0 * strength * sin(_swim_phase + 0.8) + 18.0 * sadness
		for fin_name in _fin_down:
			cycle[fin_name] = Vector3(0.0, deg_to_rad(fin * _fin_down[fin_name]), 0.0)
		# The head bobs against the tail, droops when sad, and turns toward Ren.
		var player := get_tree().get_first_node_in_group("player") as Node3D
		var want_yaw := 0.0
		if player:
			var local := global_transform.affine_inverse() * player.global_position
			want_yaw = clampf(atan2(-local.x, -local.z), -0.45, 0.45)
		_head_yaw = lerpf(_head_yaw, want_yaw, 1.0 - exp(-1.5 * delta))
		var head_pitch := -2.5 * sin(_swim_phase - 0.4) - 10.0 * sadness + _head_lift
		cycle["Head"] = Vector3(deg_to_rad(head_pitch), 0.0, _head_yaw)
	elif _struggle > 0.0:
		# Stranded: a slow, heaving breath every few seconds; the chest lifts,
		# the head rises with it, the fins flap weakly and the tail twitches.
		_breath_phase += delta * 1.9
		var breath := pow(maxf(sin(_breath_phase), 0.0), 2.0) * _struggle
		cycle["Spine0"] = Vector3(deg_to_rad(-5.0 * breath), 0.0, 0.0)
		cycle["Head"] = Vector3(deg_to_rad(9.0 * breath + _head_lift), 0.0, 0.0)
		var flap := 14.0 * _struggle * sin(_breath_phase * 2.3)
		for fin_name in _fin_down:
			cycle[fin_name] = Vector3(0.0, deg_to_rad((30.0 + flap) * _fin_down[fin_name]), 0.0)
		var twitch := 8.0 * _struggle * pow(sin(_breath_phase * 0.7), 9.0)
		for i in TAIL_CHAIN.size():
			cycle[TAIL_CHAIN[i]] = Vector3(deg_to_rad(twitch * (i + 1) * 0.5), 0.0, 0.0)
	else:
		# Still: the fins rest flat on the floor.
		for fin_name in _fin_down:
			cycle[fin_name] = Vector3(0.0, deg_to_rad(30.0 * _fin_down[fin_name]), 0.0)


## Where its eyes are (cutscenes look here).
func get_face_position() -> Vector3:
	return ($EyeLeft.global_position + $EyeRight.global_position) / 2.0


func set_sadness(amount: float, seconds: float = 1.5) -> void:
	var tween := create_tween()
	tween.tween_method(func(v: float):
		sadness = v
		_apply_sadness(), sadness, clampf(amount, 0.0, 1.0), maxf(seconds, 0.01))


func _apply_sadness() -> void:
	eye_material.emission = EYES_WARM.lerp(EYES_SAD, sadness)
	eye_material.albedo_color = eye_material.emission


## Phase 1: it breathes out a comfort current. The head lifts, the body swells
## a little, and it lets the breath go with a long, slow sigh.
func exhale() -> void:
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "_head_lift", 14.0, 0.6)
	tween.parallel().tween_property($Model, "scale", _model_scale * 1.04, 0.6)
	tween.tween_property(self, "_head_lift", 0.0, 1.6)
	tween.parallel().tween_property($Model, "scale", _model_scale, 1.6)


## Phase 2: it lifts its head high to call up the memory illusions.
func call_out(seconds: float = 2.4) -> void:
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "_head_lift", 25.0, seconds * 0.3)
	tween.tween_interval(seconds * 0.4)
	tween.tween_property(self, "_head_lift", 0.0, seconds * 0.3)


## A soft glow when an illusion "heals" it (Ren walked toward a memory), and a
## happy flick of the tail.
func heal_pulse() -> void:
	var swim := create_tween()
	swim.tween_property(self, "_swim", 2.2, 0.3)
	swim.tween_property(self, "_swim", 1.0, 1.5)
	var tween := create_tween()
	tween.tween_property(eye_material, "emission_energy_multiplier", 6.0, 0.3)
	tween.tween_property(eye_material, "emission_energy_multiplier", 2.5, 1.0)
	AudioManager.play_sound_at("whale", get_face_position(), 4.0)


## The water is gone: it sinks onto the floor at `floor_position`, rolled onto its side.
func lie_down(floor_position: Vector3, seconds: float) -> void:
	lying = true
	_struggle = 1.0
	if seconds <= 0.0:
		position = floor_position
		rotation = _base_rotation + Vector3(0, 0, 0.35)
		return
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "position", floor_position, seconds)
	tween.tween_property(self, "rotation", _base_rotation + Vector3(0, 0, 0.35), seconds)
	await tween.finished


func allow_goodbye(on: bool) -> void:
	interactable.enabled = on


## Its last breath: the eyes close, the heaving slows and stops, the fins go flat.
func close_eyes(seconds: float) -> void:
	var tween := create_tween().set_parallel()
	for eye in eyes:
		tween.tween_property(eye, "scale:y", 0.08, maxf(seconds, 0.01))
	tween.tween_property(self, "_struggle", 0.0, maxf(seconds, 0.01)).set_trans(Tween.TRANS_SINE)
	await tween.finished


## Its goodbye: the body glows softly and fades into rising light motes and
## bubbles, while caustic light ripples on the floor below. Then it's gone.
func dissolve(seconds: float) -> void:
	interactable.enabled = false
	collision_layer = 0
	if seconds <= 0.0:
		hide()
		set_process(false)
		return
	motes.emitting = true
	bubbles.emitting = true
	AudioManager.play_sound_at("rain_up", global_position, 4.0)
	var caustics: MeshInstance3D = $Caustics
	caustics.global_position = Vector3(global_position.x, 0.03, global_position.z)
	caustics.visible = true
	var caustic_material: ShaderMaterial = caustics.mesh.material
	body_material.emission_enabled = true
	body_material.emission = Color(0.55, 0.8, 1.0)
	body_material.emission_energy_multiplier = 0.0
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	# First it brightens into light...
	tween.tween_property(body_material, "emission_energy_multiplier", 2.5, seconds * 0.5)
	tween.tween_property($GoodbyeLight, "light_energy", 2.5, seconds * 0.5)
	tween.tween_method(func(v: float): caustic_material.set_shader_parameter("strength", v), 0.0, 0.9, seconds * 0.5)
	tween.tween_property(eye_material, "albedo_color:a", 0.0, seconds * 0.6)
	tween.tween_property(eye_material, "emission_energy_multiplier", 0.0, seconds * 0.6)
	# ...then the light fades away with it.
	tween.tween_property(body_material, "albedo_color:a", 0.0, seconds * 0.6).set_delay(seconds * 0.4)
	await tween.finished
	$Model.hide()
	# Gone: stop posing and drifting the hidden body every frame.
	set_process(false)
	for child in get_children():
		if child is MeshInstance3D and child != caustics:
			child.hide()
	motes.emitting = false
	bubbles.emitting = false
	var fade_out := create_tween().set_parallel()
	fade_out.tween_property($GoodbyeLight, "light_energy", 0.0, 3.0)
	fade_out.tween_method(func(v: float): caustic_material.set_shader_parameter("strength", v), 0.9, 0.0, 3.0)
	await fade_out.finished
	caustics.visible = false
