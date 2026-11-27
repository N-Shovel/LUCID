extends Node3D
## Mote, the paper fox, floating in the lower-right of the view.
## The origami fox model is assets/characters/mote_fox.glb.
## - Bobs gently.
## - Fades out while you're aiming at something bendable or noticeable, and
##   hides completely while the Dream Lens is up.
## - Hops when it speaks in dialogue.
## - Can be hidden, then appear() unfolds it (the Ch. 1 opening, where Ren meets Mote).
## - Goes soft in the water of Ch. 3 (set_soggy): the paper greys and sags, and
##   it bobs less, as if it's too heavy to float.
##
## Mote sits only 0.3 m in front of the camera (scaled down to look the same size).
## That's inside the player's collision capsule, so it can't poke into walls.

@export var aim: RayCast3D
## Mote hides while the Dream Lens is up.
@export var lens: DreamLens
## How see-through Mote gets while you aim at something (0 = invisible).
@export var faded_alpha := 0.15

## The grey-blue of wet paper (set_soggy blends toward it).
const SOGGY_COLOR := Color(0.55, 0.6, 0.66)

var _alpha := 1.0
var _target_alpha := 1.0
var _hop := 0.0
var _materials: Array[StandardMaterial3D] = []
## Each material's own color, so set_soggy() can blend away from it and back.
var _base_colors: Array[Color] = []
## 0 = crisp paper, 1 = soaked through (see set_soggy).
var soggy := 0.0
var _soggy_tween: Tween
@onready var _base_position := position
@onready var _base_scale := scale
@onready var _base_yaw := rotation.y


func _ready() -> void:
	for child in find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := child as MeshInstance3D
		mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var material := mesh_instance.get_active_material(0)
		# The model's imported material is opaque: make it fade-able, and give it a
		# little glow from its own texture so dusk light doesn't tint the paper pink.
		if material is StandardMaterial3D and material.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
			material.emission_enabled = true
			material.emission = Color.WHITE
			material.emission_texture = material.albedo_texture
			material.emission_energy_multiplier = 0.35
		# Each material plus its next_pass (the outline), so both fade together.
		while material is StandardMaterial3D:
			if not material in _materials:
				_materials.append(material)
				# The materials are shared by every copy of mote.tscn (and stay
				# loaded between areas), so remember the TRUE base color once.
				if not material.has_meta("base_color"):
					material.set_meta("base_color", material.albedo_color)
				_base_colors.append(material.get_meta("base_color"))
			material = material.next_pass
	if aim:
		aim.target_changed.connect(_on_aim_target_changed)
	DialogueManager.line_shown.connect(_on_line_shown)


func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	_hop = move_toward(_hop, 0.0, delta * 2.5)
	var hop_height := sin(_hop * PI) * 0.025
	# Soggy paper bobs less and hangs lower and tilted (too heavy to float well).
	var bob := sin(t * 2.0) * 0.006 * (1.0 - 0.7 * soggy)
	position = _base_position + Vector3(0.0, bob + hop_height - 0.02 * soggy, 0.0)
	rotation.z = sin(t * 1.3) * 0.06 * (1.0 - 0.5 * soggy) - 0.35 * soggy

	_alpha = move_toward(_alpha, _target_alpha, delta * 4.0)
	var shown := _alpha * (1.0 - lens.amount if lens else 1.0)
	for i in _materials.size():
		var color := _base_colors[i].lerp(SOGGY_COLOR, soggy * 0.65)
		color.a = shown
		_materials[i].albedo_color = color


## Hide Mote instantly (before the Ch. 1 opening introduces it).
func hide_instantly() -> void:
	visible = false


## Soak Mote's paper: 0 = crisp, 1 = soaked through. Ch. 3 raises it as Ren
## goes deeper (Mote is dissolving). `seconds` 0 = at once.
func set_soggy(amount: float, seconds: float = 0.0) -> void:
	if _soggy_tween:
		_soggy_tween.kill()
	amount = clampf(amount, 0.0, 1.0)
	if seconds <= 0.0:
		soggy = amount
		return
	_soggy_tween = create_tween()
	_soggy_tween.tween_property(self, "soggy", amount, seconds)


## The end of Ch. 3: Mote comes apart into paper scraps that drift down out of
## view (into Ren's pocket). Hidden afterwards; appear() brings it back.
func dissolve(seconds: float = 2.5) -> void:
	var home := _base_position
	set_soggy(1.0, seconds * 0.4)
	AudioManager.play_sound("paper")
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "_base_position", _base_position + Vector3(0.0, -0.25, 0.0), seconds)
	tween.tween_property(self, "scale", _base_scale * 0.1, seconds)
	tween.tween_property(self, "_target_alpha", 0.0, seconds)
	await tween.finished
	visible = false
	_target_alpha = 1.0
	_base_position = home


## Unfold from a crumpled speck into the fox: grows and spins into place.
func appear() -> void:
	visible = true
	scale = _base_scale * 0.05
	rotation.y = _base_yaw - PI
	AudioManager.play_sound("unfold")
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", _base_scale, 0.9)
	tween.tween_property(self, "rotation:y", _base_yaw, 0.9)
	await tween.finished


func _on_aim_target_changed(target: Dictionary) -> void:
	var aiming_at_something := target.has("bendable") or target.has("dream_error")
	_target_alpha = faded_alpha if aiming_at_something else 1.0


func _on_line_shown(line: Dictionary) -> void:
	if line.get("speaker", "") == "MOTE":
		_hop = 1.0
