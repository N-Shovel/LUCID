class_name FadingLantern
extends Node3D
## A dead street lantern on the Floor of Dusk (Ch. 4, area 4-1). Dark until a
## Dawnbreak reaches it: then it lights up (a pool of light Drowsers can't
## enter, like Ch. 1's lanterns), but the dark keeps creeping back. After
## `burn_seconds` it flickers and goes out again, so Ren has to keep moving
## from light to light (adaptation of the Bible's "Some lanterns relight
## themselves, so Ren has to be fast").
## Everything is built in code; the .tscn only holds the settings.
## PLACEHOLDER look: an iron pole and a glowing sphere (see assets/NEEDED.md).

signal lit_changed(on: bool)

## How long it burns after a Dawnbreak.
@export var burn_seconds := 9.0
## A full-power Dawnbreak keeps it burning longer.
@export var full_power_burn_seconds := 15.0
## The last seconds it flickers as a warning before going out.
@export var warning_seconds := 2.5
@export var light_radius := 4.0
@export var pole_height := 3.0

const LIT_COLOR := Color(1.0, 0.78, 0.45)
const DEAD_COLOR := Color(0.12, 0.1, 0.14)
const LIGHT_ENERGY := 2.2

var lit := false
var _burn_left := 0.0
var _light: OmniLight3D
var _zone: LightZone
var _glass_material := StandardMaterial3D.new()


func _ready() -> void:
	add_to_group("dawnbreak_target")
	_build()
	_set_lit(false)


func _process(delta: float) -> void:
	if not lit:
		return
	_burn_left -= delta
	if _burn_left <= 0.0:
		_set_lit(false)
		AudioManager.play_sound_at("snuff", _light.global_position, -6.0)
		return
	if _burn_left < warning_seconds:
		# Sputtering: the light drops out in short bursts.
		var on := fmod(_burn_left, 0.3) > 0.12
		_light.light_energy = LIGHT_ENERGY * (1.0 if on else 0.2)


## Dawnbreak: light up (or burn longer).
func on_dawnbreak(full_power: bool) -> void:
	# A weaker Dawnbreak never shortens a longer burn already going.
	_burn_left = maxf(_burn_left, full_power_burn_seconds if full_power else burn_seconds)
	if lit:
		# Caught mid-sputter: back to full brightness (_process only writes it while sputtering).
		_light.light_energy = LIGHT_ENERGY
	else:
		_set_lit(true)


## Light it without a Dawnbreak (debug starts and tests). `seconds` < 0 = burn_seconds.
func light_now(seconds: float = -1.0) -> void:
	_burn_left = burn_seconds if seconds < 0.0 else seconds
	_set_lit(true)


func put_out() -> void:
	_burn_left = 0.0
	_set_lit(false)


func _set_lit(on: bool) -> void:
	lit = on
	_zone.lit = on
	_light.light_energy = LIGHT_ENERGY if on else 0.0
	_glass_material.albedo_color = LIT_COLOR if on else DEAD_COLOR
	_glass_material.emission_energy_multiplier = 2.2 if on else 0.0
	lit_changed.emit(on)


func _build() -> void:
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.16, 0.14, 0.18)
	var pole := MeshInstance3D.new()
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.07
	pole_mesh.bottom_radius = 0.12
	pole_mesh.height = pole_height
	pole.mesh = pole_mesh
	pole.material_override = iron
	pole.position.y = pole_height / 2.0
	add_child(pole)
	var glass := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.2
	sphere.height = 0.5
	glass.mesh = sphere
	glass.position.y = pole_height + 0.2
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glass_material.emission_enabled = true
	_glass_material.emission = LIT_COLOR
	glass.material_override = _glass_material
	add_child(glass)
	_light = OmniLight3D.new()
	_light.light_color = LIT_COLOR
	_light.omni_range = light_radius + 2.0
	_light.position.y = pole_height + 0.2
	add_child(_light)
	_zone = LightZone.new()
	_zone.radius = light_radius
	add_child(_zone)
	var label := Label3D.new()
	label.text = "Fading Lantern"
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 32
	label.outline_size = 8
	label.position.y = pole_height + 0.9
	label.add_to_group("debug_label")
	label.visible = GameState.show_debug_labels
	add_child(label)
