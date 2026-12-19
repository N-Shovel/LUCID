class_name SleepingDoors
extends Node3D
## The huge double doors at the end of the Hall of Masks (Ch. 4, area 4-2),
## carved with sleeping faces. TAP E on the glowing keyhole with the UNLOCK
## ability (Anchor 3, the front door key): the faces "wake", the doors swing
## open onto soft light, and walking through leaves for `next_area`.
## Without Unlock they won't move.
##
## Local layout: Ren's side is +Z. The doorway is 6 m wide and 7 m tall in a
## wall whose Ren-side surface is at z = 0 (the area builds the wall around it).
## The panels swing away from Ren (-Z). Everything is built in code.
## PLACEHOLDER look: dark wooden slabs with pale carved faces (see NEEDED.md).

signal unlocked
signal entered

@export var next_area := ""

const WIDTH := 6.0
const HEIGHT := 7.0
const THICKNESS := 0.35
const OPEN_ANGLE := 100.0

var is_open := false
var interactable: Interactable
var _hinges: Array[Node3D] = []
var _eye_materials: Array[StandardMaterial3D] = []
var _beyond_light: OmniLight3D
var _keyhole: StaticBody3D
var _leaving := false


func _ready() -> void:
	if not next_area.is_empty():
		GameState.preload_area(next_area)
	_build()


## Open them (`seconds` 0 = at once). Called by the keyhole with Unlock.
func unlock(seconds: float = 2.0) -> void:
	if is_open:
		return
	is_open = true
	interactable.enabled = false
	_keyhole.collision_layer = 0
	# The lock is fixed to the left panel, so it swings open with it.
	_keyhole.reparent(_hinges[0])
	AudioManager.play_sound_at("unlock", global_position + Vector3.UP * 1.4, 2.0)
	# The carved faces open their eyes: a soft light in each.
	for material in _eye_materials:
		material.emission_energy_multiplier = 3.0
	for hinge in _hinges:
		for body in hinge.find_children("*", "StaticBody3D", true, false):
			body.collision_layer = 0
	if seconds > 0.0:
		AudioManager.play_sound_at("door", global_position + Vector3.UP * 3.0, 2.0)
		var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween.tween_property(_hinges[0], "rotation_degrees:y", OPEN_ANGLE, seconds)
		tween.tween_property(_hinges[1], "rotation_degrees:y", -OPEN_ANGLE, seconds)
		tween.tween_property(_beyond_light, "light_energy", 3.0, seconds)
		await tween.finished
	else:
		_hinges[0].rotation_degrees.y = OPEN_ANGLE
		_hinges[1].rotation_degrees.y = -OPEN_ANGLE
		_beyond_light.light_energy = 3.0
	unlocked.emit()


func _on_keyhole_used(_player: Node) -> void:
	if not GameState.has_ability("unlock"):
		AudioManager.play_sound_at("locked", global_position + Vector3.UP * 1.4)
		GameState.show_message("Sealed. It needs a key.")
		return
	unlock()


func _on_trigger_body_entered(body: Node3D) -> void:
	if not is_open or _leaving or not body.is_in_group("player"):
		return
	_leaving = true
	entered.emit()
	if next_area.is_empty():
		return
	body.set_cutscene_mode(true)
	await body.hud.fade_to(1.0, 1.0).finished
	GameState.go_to_area(next_area)


func _build() -> void:
	var wood := _material(Color(0.2, 0.16, 0.2), 0.8)
	var carving := _material(Color(0.82, 0.8, 0.86), 0.4)
	for side in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.position = Vector3(side * WIDTH / 2.0, 0, -THICKNESS / 2.0)
		add_child(hinge)
		_hinges.append(hinge)
		var panel := StaticBody3D.new()
		panel.collision_layer = 1
		panel.collision_mask = 0
		# The panel reaches from its hinge to the middle of the doorway.
		panel.position = Vector3(-side * WIDTH / 4.0, HEIGHT / 2.0, 0)
		hinge.add_child(panel)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(WIDTH / 2.0, HEIGHT, THICKNESS)
		shape.shape = box
		panel.add_child(shape)
		_add_box(panel, Vector3.ZERO, Vector3(WIDTH / 2.0 - 0.04, HEIGHT, THICKNESS), wood)
		# Two sleeping faces carved into each panel.
		for y in [-1.4, 1.4]:
			_add_face(panel, Vector3(0, y, THICKNESS / 2.0 + 0.02), carving)
	# Soft light waiting behind the doors (the throne room).
	_beyond_light = OmniLight3D.new()
	_beyond_light.light_color = Color(0.85, 0.85, 1.0)
	_beyond_light.light_energy = 0.0
	_beyond_light.omni_range = 12.0
	_beyond_light.position = Vector3(0, 3.5, -4.0)
	add_child(_beyond_light)
	var glow := _material(Color(0.9, 0.9, 1.0), 0.5)
	glow.emission_enabled = true
	glow.emission = Color(0.85, 0.85, 1.0)
	glow.emission_energy_multiplier = 1.5
	_add_box(self, Vector3(0, HEIGHT / 2.0, -6.0), Vector3(WIDTH, HEIGHT, 0.1), glow)
	# The keyhole, glowing gold where the panels meet.
	_keyhole = StaticBody3D.new()
	_keyhole.collision_layer = 8
	_keyhole.collision_mask = 0
	# Just in front of the panels (their Ren-side face is at z = 0).
	_keyhole.position = Vector3(0, 1.4, 0.05)
	add_child(_keyhole)
	var key_shape := CollisionShape3D.new()
	var key_box := BoxShape3D.new()
	key_box.size = Vector3(0.6, 0.8, 0.3)
	key_shape.shape = key_box
	_keyhole.add_child(key_shape)
	var gold := _material(Color(1.0, 0.8, 0.4), 0.3)
	gold.emission_enabled = true
	gold.emission = Color(1.0, 0.72, 0.3)
	gold.emission_energy_multiplier = 2.0
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.16
	torus.outer_radius = 0.24
	ring.mesh = torus
	ring.rotation_degrees.x = 90.0
	ring.material_override = gold
	_keyhole.add_child(ring)
	# A dark iron plate behind the ring fastens it to the wood.
	_add_box(_keyhole, Vector3(0, 0, -0.035), Vector3(0.62, 0.62, 0.03), _material(Color(0.12, 0.1, 0.1), 0.6))
	_add_box(_keyhole, Vector3(0, -0.12, 0.0), Vector3(0.06, 0.2, 0.05), _material(Color(0.05, 0.03, 0.02), 0.9))
	interactable = Interactable.new()
	interactable.prompt = "Unlock"
	_keyhole.add_child(interactable)
	interactable.interacted.connect(_on_keyhole_used)
	var key_light := OmniLight3D.new()
	key_light.light_color = Color(1.0, 0.75, 0.35)
	key_light.light_energy = 1.0
	key_light.omni_range = 3.0
	key_light.position = Vector3(0, 0, 0.5)
	_keyhole.add_child(key_light)
	# Walking through the open doorway.
	var trigger := Area3D.new()
	trigger.collision_layer = 64
	trigger.collision_mask = 2
	trigger.monitorable = false
	trigger.position = Vector3(0, 1.5, -2.5)
	var trigger_shape := CollisionShape3D.new()
	var trigger_box := BoxShape3D.new()
	trigger_box.size = Vector3(WIDTH - 0.4, 3.0, 1.5)
	trigger_shape.shape = trigger_box
	trigger.add_child(trigger_shape)
	add_child(trigger)
	trigger.body_entered.connect(_on_trigger_body_entered)


## A pale oval face with closed eyes (two thin arcs) and a calm mouth.
func _add_face(parent: Node3D, center: Vector3, carving: Material) -> void:
	var face := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.3
	face.mesh = sphere
	face.scale = Vector3(1, 1, 0.2)
	face.position = center
	face.material_override = carving
	parent.add_child(face)
	for x in [-0.18, 0.18]:
		var eye := _material(Color(0.25, 0.22, 0.3), 0.6)
		eye.emission_enabled = true
		eye.emission = Color(1.0, 0.85, 0.55)
		eye.emission_energy_multiplier = 0.0
		_eye_materials.append(eye)
		_add_box(parent, center + Vector3(x, 0.12, 0.1), Vector3(0.2, 0.03, 0.03), eye)
	_add_box(parent, center + Vector3(0, -0.28, 0.1), Vector3(0.18, 0.03, 0.03), _material(Color(0.25, 0.22, 0.3), 0.6))


func _add_box(parent: Node3D, center: Vector3, size: Vector3, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = material
	mesh.position = center
	parent.add_child(mesh)


func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material
