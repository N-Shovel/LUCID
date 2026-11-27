extends Node3D
## The Lamplighter: a lanky old man with a lantern for a head.
## Area 1-2 uses him for the rooftop sighting; the boss fight (area 1-boss) drives
## him through scenes/bosses/lamplighter_fight.gd. This script only knows how to
## MOVE and LOOK (glide, reach, swing, pant, kneel...). The fight decides when.
##
## Being hit: Pulse calls apply_pulse() and Bend-freeze calls freeze(); both just
## pass the news on through the `pulsed` / `frozen` signals, so the fight script
## decides whether the hit counts (shielded, out of breath...).
## The body is a rigged model (Body); his right arm bone follows the ArmRight pivot.

signal pulsed(impulse: Vector3)
signal frozen(seconds: float)

const HEAD_COLOR := Color(1, 0.6, 0.2)
const CRACKED_HEAD_COLOR := Color(1, 0.3, 0.1)
## Multiplies the body texture (white = its own colors).
const COAT_COLOR := Color.WHITE
const FROZEN_COAT_COLOR := Color(0.45, 0.65, 0.95)

## Mote's enemy warnings show a chevron while this is true (the fight sets it).
var threatening := false

@onready var head: Node3D = $Head
@onready var head_light: OmniLight3D = $Head/Light
@onready var head_glow: MeshInstance3D = $Head/Glow
@onready var head_panes: MeshInstance3D = $Head/Cage/Panes
@onready var arm: Node3D = $ArmRight
@onready var shield: MeshInstance3D = $Shield
@onready var swing_arc: MeshInstance3D = $SwingArc
@onready var freeze_bend: BendFreeze = $Freeze
@onready var skeleton: Skeleton3D = $Body.find_children("*", "Skeleton3D", true, false)[0]

var _head_material: StandardMaterial3D
var _coat_material: StandardMaterial3D
var _arc_material: StandardMaterial3D
## Head brightness set by set_head_brightness (flicker and pant wobble around it).
var _brightness := 1.0
var _flicker := false
var _panting := false
## The current glide or stagger. A new move cancels the old one, so a knockback
## can interrupt a glide cleanly.
var _move_tween: Tween
var _arm_bone := -1
var _arm_axis := Vector3.RIGHT


func _ready() -> void:
	add_to_group("enemy")
	add_to_group("pulse_target")
	_head_material = head_glow.get_active_material(0).duplicate()
	head_glow.material_override = _head_material
	# His own copy of the body material, tinted for Freeze and flashed by hits.
	for piece: MeshInstance3D in $Body.find_children("*", "MeshInstance3D", true, false):
		_coat_material = piece.get_active_material(0).duplicate()
		_coat_material.albedo_color = COAT_COLOR
		piece.material_override = _coat_material
	_arm_bone = skeleton.find_bone("mixamorig_RightArm")
	if _arm_bone < 0:
		_arm_bone = skeleton.find_bone("mixamorig:RightArm")
	# Raising the arm = turning it around his sideways (X) axis, seen from the skeleton.
	var to_skeleton := (skeleton.global_transform.affine_inverse() * global_transform).basis.orthonormalized()
	_arm_axis = (to_skeleton * Vector3.RIGHT).normalized()
	_arc_material = swing_arc.get_active_material(0).duplicate()
	swing_arc.material_override = _arc_material
	shield.visible = false
	swing_arc.visible = false


func _process(_delta: float) -> void:
	_pose_arm()
	# Flickering (head-lantern failing) and panting (out of breath) both wobble
	# the head light around its set brightness.
	var t := Time.get_ticks_msec() / 1000.0
	var amount := _brightness
	if _flicker:
		amount *= 0.55 + 0.45 * absf(sin(t * 23.0) * sin(t * 7.0))
	if _panting:
		amount *= 0.45 + 0.25 * sin(t * 6.0)
	head_light.light_energy = 3.0 * amount
	_head_material.emission_energy_multiplier = 3.0 * amount


## Copy ArmRight's raise (rotation.x, which the tweens below animate) onto the
## model's right upper-arm bone: rotate its rest pose around the sideways axis.
func _pose_arm() -> void:
	if _arm_bone < 0:
		return
	var parent := skeleton.get_bone_parent(_arm_bone)
	var parent_rest := skeleton.get_bone_global_rest(parent).basis if parent >= 0 else Basis()
	var bone_rest := skeleton.get_bone_global_rest(_arm_bone).basis
	var raised := Basis(_arm_axis, arm.rotation.x) * bone_rest
	skeleton.set_bone_pose_rotation(_arm_bone, (parent_rest.inverse() * raised).get_rotation_quaternion())


# --- Being hit ------------------------------------------------------------------

## Called by Pulse.
func apply_pulse(impulse: Vector3) -> void:
	pulsed.emit(impulse)


## Aim Pulse at his chest.
func get_pulse_point() -> Vector3:
	return global_position + Vector3.UP * 1.8


## Called by his BendFreeze child (only enabled in the fight's last phase).
func freeze(seconds: float) -> void:
	frozen.emit(seconds)


func is_threatening() -> bool:
	return threatening


# --- Moving ---------------------------------------------------------------------

## Glide to a spot (he doesn't walk so much as drift), facing where he's going
## (unless `turn` is off: the fight keeps him facing the player instead).
## Returns true if he got there, false if another move interrupted him.
func glide_to(target: Vector3, seconds: float, turn: bool = true) -> bool:
	var flat := Vector3(target.x, global_position.y, target.z)
	if turn and flat.distance_to(global_position) > 0.01:
		look_at(flat, Vector3.UP)
	stop_moving()
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_move_tween = tween
	tween.tween_property(self, "global_position", target, seconds)
	await tween.finished
	return _move_tween == tween


## Cancel the current glide or stagger (he stops where he is).
func stop_moving() -> void:
	if _move_tween and _move_tween.is_valid():
		_move_tween.kill()
	_move_tween = null


## Turn to face a point (e.g. the player) over `seconds`.
func face(point: Vector3, seconds: float) -> void:
	var to_point := point - global_position
	var yaw := atan2(-to_point.x, -to_point.z)
	yaw = rotation.y + wrapf(yaw - rotation.y, -PI, PI)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "rotation:y", yaw, seconds)
	await tween.finished


## Raise the long arm toward a lantern (lighting it or snuffing it), then lower it.
func reach(seconds: float = 0.8) -> void:
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(arm, "rotation:x", deg_to_rad(120.0), seconds * 0.5)
	tween.tween_property(arm, "rotation:x", 0.0, seconds * 0.5)
	await tween.finished


## Hold the arm up (tending the Dusk Lantern) or put it down.
func raise_arm(up: bool, seconds: float = 0.4) -> void:
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(arm, "rotation:x", deg_to_rad(150.0) if up else 0.0, seconds)
	await tween.finished


## Knocked back: slide `offset` meters over `seconds`, easing out.
func stagger(offset: Vector3, seconds: float = 0.6) -> void:
	stop_moving()
	var tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_move_tween = tween
	tween.tween_property(self, "global_position", global_position + offset, seconds)
	await tween.finished


# --- Looks ----------------------------------------------------------------------

## Brighten or dim his head-lantern (1 = normal, 0 = out).
func set_head_brightness(amount: float, seconds: float = 0.3) -> void:
	var tween := create_tween()
	tween.tween_property(self, "_brightness", amount, maxf(seconds, 0.001))


## The failing head-lantern flickers (vulnerable in phase 1, cracked in phase 3).
func set_flicker(on: bool) -> void:
	_flicker = on


## Out of breath after a swing (phase 2): the head dims and pulses slowly.
func set_panting(on: bool) -> void:
	_panting = on


## Phase 1: a glowing bubble around him while his four lanterns burn.
func set_shielded(on: bool) -> void:
	shield.visible = on


## Phase 3: the head-lantern cracks. Redder, dimmer glass that flickers.
func set_cracked(on: bool) -> void:
	_head_material.albedo_color = CRACKED_HEAD_COLOR if on else HEAD_COLOR
	_head_material.emission = CRACKED_HEAD_COLOR if on else HEAD_COLOR
	head_panes.set_instance_shader_parameter("fracture", 1.0 if on else 0.0)
	set_flicker(on)


func set_lens_raised(raised: bool) -> void:
	head_panes.set_instance_shader_parameter("lens_raised", raised)


## Frozen by a Bend: pale blue, and the arm stops where it is.
func set_frozen_look(on: bool) -> void:
	_coat_material.albedo_color = FROZEN_COAT_COLOR if on else COAT_COLOR


## A short bright flash when a hit lands.
func flash_hit() -> void:
	_coat_material.emission_enabled = true
	_coat_material.emission = Color(1, 0.8, 0.5)
	var tween := create_tween()
	tween.tween_property(_coat_material, "emission_energy_multiplier", 2.0, 0.05).from(0.0)
	tween.tween_property(_coat_material, "emission_energy_multiplier", 0.0, 0.3)


## Phase 2 swing warning: a glowing arc on the floor in front of him, `radius`
## meters long and `half_angle` degrees to either side. Shown for `seconds`,
## pulsing brighter, then hidden. Awaitable.
func show_swing_arc(radius: float, half_angle: float, seconds: float) -> void:
	swing_arc.mesh = _make_arc_mesh(radius, deg_to_rad(half_angle))
	swing_arc.visible = true
	var tween := create_tween()
	tween.tween_method(func(a: float): _arc_material.albedo_color.a = a, 0.15, 0.7, seconds)
	await tween.finished
	swing_arc.visible = false


## The swing itself: his whole body whips around through the arc.
func swing(half_angle: float, seconds: float) -> void:
	var start := rotation.y
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "rotation:y", start + deg_to_rad(half_angle), seconds * 0.2)
	tween.tween_property(self, "rotation:y", start - deg_to_rad(half_angle), seconds * 0.6)
	tween.tween_property(self, "rotation:y", start, seconds * 0.2)
	await tween.finished


## Fade away (squashes into a thin line and disappears).
func vanish(seconds: float = 0.8) -> void:
	set_head_brightness(0.0, seconds)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3(0.05, 1.3, 0.05), seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	await tween.finished
	visible = false


## The reverse of vanish (phase 2 teleports).
func appear(seconds: float = 0.4) -> void:
	visible = true
	scale = Vector3(0.05, 1.3, 0.05)
	set_head_brightness(1.0, seconds)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3.ONE, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tween.finished


## Defeat: the head-lantern bursts into sparks and goes dark.
func shatter_head() -> void:
	var sparks := CPUParticles3D.new()
	sparks.one_shot = true
	sparks.amount = 60
	sparks.lifetime = 1.2
	sparks.explosiveness = 1.0
	sparks.direction = Vector3.UP
	sparks.spread = 180.0
	sparks.initial_velocity_min = 2.0
	sparks.initial_velocity_max = 6.0
	var spark_mesh := SphereMesh.new()
	spark_mesh.radius = 0.04
	spark_mesh.height = 0.08
	var spark_material := StandardMaterial3D.new()
	spark_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_material.albedo_color = Color(1, 0.7, 0.3)
	spark_mesh.material = spark_material
	sparks.mesh = spark_mesh
	head.add_child(sparks)
	sparks.emitting = true
	head_glow.visible = false
	head_panes.hide()
	set_flicker(false)
	_brightness = 0.0


## Defeat: he sinks to his knees and slumps forward.
func kneel(seconds: float = 1.2) -> void:
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "position:y", position.y - 0.9, seconds)
	tween.tween_property(self, "rotation:x", deg_to_rad(-18.0), seconds)
	tween.tween_property(arm, "rotation:x", deg_to_rad(20.0), seconds)
	await tween.finished


## A flat pie-slice mesh lying on the floor, pointing along -Z (his front).
func _make_arc_mesh(radius: float, half_angle: float) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var steps := 16
	for i in steps:
		var a0 := -half_angle + 2.0 * half_angle * i / steps
		var a1 := -half_angle + 2.0 * half_angle * (i + 1) / steps
		vertices.append(Vector3(0, 0.05, 0))
		vertices.append(Vector3(sin(a1), 0, -cos(a1)) * radius + Vector3(0, 0.05, 0))
		vertices.append(Vector3(sin(a0), 0, -cos(a0)) * radius + Vector3(0, 0.05, 0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
