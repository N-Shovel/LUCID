extends CanvasLayer
## The in-game HUD: Lucidity / Drowsiness / Air bars, crosshair, action prompt,
## objective, messages, fragment pickups, screen effects, the fade for falling
## asleep, and letterbox bars during cutscenes.
## Lives inside the player scene and reads the player's meters directly.

## Drowsiness below this ratio has no visual effect yet.
const DROWSY_EFFECT_START := 0.3
const MESSAGE_SECONDS := 2.5
const FRAGMENT_SECONDS := 6.0
## Height of each black cutscene bar (the HUD is laid out for 1920x1080).
const LETTERBOX_HEIGHT := 110.0

@export var player: CharacterBody3D

@onready var drowsy_effect: ColorRect = %DrowsyEffect
@onready var underwater_tint: ColorRect = %UnderwaterTint
@onready var ripple: ColorRect = %Ripple
@onready var crosshair: Control = %Crosshair
@onready var prompt_label: Label = %PromptLabel
@onready var lucidity_bar: ProgressBar = %LucidityBar
@onready var drowsiness_bar: ProgressBar = %DrowsinessBar
@onready var air_row: Control = %AirRow
@onready var air_bar: ProgressBar = %AirBar
@onready var message_label: Label = %MessageLabel
@onready var fragment_panel: Control = %FragmentPanel
@onready var fragment_title: Label = %FragmentTitle
@onready var fragment_text: Label = %FragmentText
@onready var fade: ColorRect = %Fade
@onready var fade_label: Label = %FadeLabel
@onready var objective_label: Label = %ObjectiveLabel
@onready var lens_frame: ColorRect = %LensFrame
@onready var letterbox_top: ColorRect = %LetterboxTop
@onready var letterbox_bottom: ColorRect = %LetterboxBottom
## Everything that's hidden while a cutscene plays.
@onready var _gameplay_nodes: Array[CanvasItem] = [%Bars, %Crosshair, %PromptLabel, %ObjectiveLabel, %HintArrow, %EnemyWarnings]

var _target: Dictionary = {}
var _message_tween: Tween
var _fragment_tween: Tween
var _cutscene_tween: Tween
var _fade_tween: Tween


func _ready() -> void:
	# Children are ready before their parent, so wait for the player to finish
	# setting up (its @onready meter variables) before reading them.
	if not player.is_node_ready():
		await player.ready
	_connect_meter(player.lucidity, lucidity_bar)
	_connect_meter(player.drowsiness, drowsiness_bar)
	_connect_meter(player.air, air_bar)
	player.lucidity.changed.connect(func(_v, _m): _refresh_prompt())

	player.aim.target_changed.connect(_on_target_changed)
	player.aim.notice_progress.connect(func(r): crosshair.notice_ratio = r)
	player.aim.bend_progress.connect(func(r): crosshair.bend_ratio = r)
	player.aim.noticed.connect(func(_e): _play_ripple())
	player.pulse.pulsed.connect(crosshair.flash_pulse)
	player.fell_asleep.connect(_on_fell_asleep)
	player.respawned.connect(_on_respawned)
	GameState.message.connect(show_message)
	GameState.fragment_collected.connect(_on_fragment_collected)
	GameState.objective_changed.connect(_on_objective_changed)
	player.cutscene_changed.connect(_on_cutscene_changed)

	ripple.visible = false
	message_label.modulate.a = 0.0
	fragment_panel.modulate.a = 0.0
	fade.color.a = 0.0
	fade_label.modulate.a = 0.0
	letterbox_top.offset_bottom = 0.0
	letterbox_bottom.offset_top = 0.0
	_on_objective_changed(GameState.objective)
	_refresh_prompt()


func _connect_meter(meter: Meter, bar: ProgressBar) -> void:
	bar.max_value = meter.max_value
	bar.value = meter.value
	meter.changed.connect(func(value, max_value):
		bar.max_value = max_value
		bar.value = value)


func _process(_delta: float) -> void:
	# Drowsiness: no effect until 30%, then blur/vignette ramp up to full.
	var drowsy := inverse_lerp(DROWSY_EFFECT_START, 1.0, player.drowsiness.ratio())
	drowsy = clampf(drowsy, 0.0, 1.0)
	drowsy_effect.visible = drowsy > 0.0
	drowsy_effect.material.set_shader_parameter("strength", drowsy)

	# Dream Lens frame fades in with the lens.
	lens_frame.visible = player.lens.amount > 0.0
	lens_frame.material.set_shader_parameter("amount", player.lens.amount)

	underwater_tint.visible = player.head_underwater
	air_row.visible = player.head_underwater or not player.air.is_full()


# --- Prompt -----------------------------------------------------------------

func _on_target_changed(target: Dictionary) -> void:
	_target = target
	crosshair.active = not target.is_empty()
	_refresh_prompt()


func _refresh_prompt() -> void:
	var parts: PackedStringArray = []
	var interactable: Interactable = _target.get("interactable")
	var bendable: Bendable = _target.get("bendable")
	if interactable:
		parts.append("[E] " + interactable.prompt)
	if bendable:
		var text := "[Hold E] %s (%d)" % [bendable.prompt, int(bendable.lucidity_cost)]
		if player.lucidity.value < bendable.lucidity_cost:
			text += " - not enough Lucidity"
		parts.append(text)
	prompt_label.text = "     ".join(parts)


# --- Effects ----------------------------------------------------------------

func _play_ripple() -> void:
	ripple.visible = true
	var tween := create_tween()
	tween.tween_method(func(p): ripple.material.set_shader_parameter("progress", p), 0.0, 1.0, 0.9)
	tween.tween_callback(func(): ripple.visible = false)


func show_message(text: String) -> void:
	message_label.text = text
	if _message_tween:
		_message_tween.kill()
	_message_tween = create_tween()
	_message_tween.tween_property(message_label, "modulate:a", 1.0, 0.15)
	_message_tween.tween_interval(MESSAGE_SECONDS)
	_message_tween.tween_property(message_label, "modulate:a", 0.0, 0.5)


func _on_fragment_collected(fragment_id: int) -> void:
	var fragment := GameState.get_fragment(fragment_id)
	fragment_title.text = "Memory Fragment #%d: %s" % [fragment_id, fragment.get("title", "?")]
	fragment_text.text = "\"%s\"" % fragment.get("text", "")
	if _fragment_tween:
		_fragment_tween.kill()
	_fragment_tween = create_tween()
	_fragment_tween.tween_property(fragment_panel, "modulate:a", 1.0, 0.4)
	_fragment_tween.tween_interval(FRAGMENT_SECONDS)
	_fragment_tween.tween_property(fragment_panel, "modulate:a", 0.0, 0.8)


func _on_objective_changed(text: String) -> void:
	objective_label.text = "" if text.is_empty() else "> " + text
	objective_label.visible = not text.is_empty()


# --- Cutscenes and fades ------------------------------------------------------

## Bars slide in and the gameplay HUD fades out while a cutscene has control.
func _on_cutscene_changed(active: bool) -> void:
	if _cutscene_tween:
		_cutscene_tween.kill()
	_cutscene_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	var bar_height := LETTERBOX_HEIGHT if active else 0.0
	_cutscene_tween.tween_property(letterbox_top, "offset_bottom", bar_height, 0.6)
	_cutscene_tween.tween_property(letterbox_bottom, "offset_top", -bar_height, 0.6)
	for node in _gameplay_nodes:
		_cutscene_tween.tween_property(node, "modulate:a", 0.0 if active else 1.0, 0.4)


## Fade the screen to black (alpha 1) or back (alpha 0). Cutscenes can
## `await hud.fade_to(...).finished`. seconds = 0 changes it instantly.
func fade_to(alpha: float, seconds: float) -> Tween:
	if _fade_tween:
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(fade, "color:a", alpha, maxf(seconds, 0.001))
	return _fade_tween


func _on_fell_asleep() -> void:
	var tween := create_tween().set_parallel()
	tween.tween_property(fade, "color:a", 1.0, 1.2)
	tween.tween_property(fade_label, "modulate:a", 1.0, 1.2).set_delay(0.3)


func _on_respawned() -> void:
	var tween := create_tween().set_parallel()
	tween.tween_property(fade, "color:a", 0.0, 1.0)
	tween.tween_property(fade_label, "modulate:a", 0.0, 0.5)
