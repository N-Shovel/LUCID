extends StaticBody3D
## A platform the dream has hidden (Echo Call, Anchor 2). It's always SOLID, but
## you can't see it until Ren calls out with Echo Call (F): when the call reaches
## it, it answers with an echo from where it is (3D sound + a small ripple) and
## shows itself for `reveal_seconds`, then fades out again. A path of these over a
## gap is the "invisible platforms" the Story Bible talks about.
##
## Set `size` in the level to change its shape (the mesh and collider follow).

@export var size := Vector3(2.0, 0.3, 2.0):
	set(value):
		size = value
		if is_node_ready():
			_apply_size()
@export var reveal_seconds := 10.0
## Already visible (for testing a layout in the editor).
@export var start_revealed := false

const COLOR := Color(0.55, 0.8, 1.0)

var revealed := false

var _material := StandardMaterial3D.new()
var _reveal_left := 0.0
var _fade: Tween

@onready var mesh: MeshInstance3D = $Mesh
@onready var shape: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	add_to_group("echo_call_target")
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.albedo_color = Color(COLOR, 0.0)
	_material.emission_enabled = true
	_material.emission = COLOR
	_material.emission_energy_multiplier = 0.6
	mesh.material_override = _material
	_apply_size()
	_set_alpha(0.0)
	if start_revealed:
		on_echo_call(global_position)


func _apply_size() -> void:
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	var collider := BoxShape3D.new()
	collider.size = size
	shape.shape = collider
	mesh.position.y = -size.y / 2.0
	shape.position.y = -size.y / 2.0


## Echo Call reached it: answer, and show for a while.
func on_echo_call(_origin: Vector3) -> void:
	AudioManager.play_sound_at("echo_return", global_position, 2.0)
	EchoCall.spawn_ring(get_tree().current_scene, global_position, maxf(size.x, size.z) * 0.9, 0.8)
	_reveal_left = reveal_seconds
	revealed = true
	# From wherever it is now (fading out or mid-flicker) back to fully shown.
	_fade_to(0.75, 0.4)


func _process(delta: float) -> void:
	if not revealed:
		return
	_reveal_left -= delta
	if _reveal_left <= 0.0:
		revealed = false
		_fade_to(0.0, 1.2)
	elif _reveal_left < 2.0:
		# Flicker before it fades, so you know it's about to go.
		_set_alpha(0.45 + 0.3 * absf(sin(_reveal_left * 9.0)))


## One fade at a time: a new Echo Call during the fade-out must not lose to it.
func _fade_to(alpha: float, seconds: float) -> void:
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_method(_set_alpha, _material.albedo_color.a, alpha, seconds)


func _set_alpha(alpha: float) -> void:
	_material.albedo_color.a = alpha
	_material.emission_energy_multiplier = 0.6 * alpha / 0.75
	mesh.visible = alpha > 0.01
