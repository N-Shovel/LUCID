extends Node3D
## Area 4-end: waking up. Ren's room at the desk, played as a cutscene with its own
## camera (no player, no HUD). Which ending plays comes from GameState.ending
## (set by 4-boss); the F1 menu can pick one (debug start 1 = normal, 2 = true).
##
## NORMAL ENDING (the Somnarch was destroyed): Ren gasps awake, 7:15 AM, the alarm
##   ringing. Ready in a rush; at the door Ren glances at the phone (Mara's unread
##   messages), hesitates, and pockets it unread. Final shot: Ren walking into the
##   interview building alone. "One thing at a time." THE END.
## TRUE ENDING (it was held): Ren wakes gently at 6:00 AM, exactly sunrise, golden
##   light through the window. Opens Mara's messages, types, deletes, types again,
##   presses CALL. "...Ren?" The camera pulls back out the window as the sun rises
##   (the only free camera shot in the game; it never shows Ren's face). THE END.
##   Post-credits: the empty desk; the interview notes folded into a small paper
##   fox. It isn't moving. It tilts its head once. Cut to black.
## Then back to the main menu. (Credits and the collect-all-7 scene: Phase 6.)

## Ren's eyes, sitting at the desk.
const SEAT_EYE := Vector3(0, 1.2, -1.35)
const TRUE_MESSAGES := ["Can we talk?", "I'm sorry about what I said.", "Good luck tomorrow. I believe in you."]

var ending := "normal"
## Set when the last shot is over (tests wait for it).
var finished := false

@onready var camera: Camera3D = $Camera
@onready var fade: ColorRect = $Screen/Fade
@onready var white: ColorRect = $Screen/White
@onready var card: Label = $Screen/Card
@onready var clock_text: Label3D = $Room/Clock/Time
@onready var phone: Node3D = $Room/Phone
@onready var phone_text: Label3D = $Room/Phone/Model/Text
@onready var sun: DirectionalLight3D = $Sun
@onready var sun_disc: Node3D = $SunDisc
@onready var window_glass: Node3D = $Room/WindowGlass
@onready var ren_body: Node3D = $Room/RenAtDesk
@onready var fox: Node3D = $Room/PaperFox
@onready var walker: Node3D = $Interview/Ren
@onready var environment: Environment = $WorldEnvironment.environment


func _ready() -> void:
	DialogueManager.stop()
	GameState.set_objective("")
	var start := GameState.debug_boss_start
	GameState.debug_boss_start = 0
	if start == 1:
		ending = "normal"
	elif start == 2:
		ending = "true"
	else:
		ending = GameState.ending if not GameState.ending.is_empty() else "normal"
	GameState.ending = ending
	GameState.set_flag("4-end:" + ending)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	ren_body.visible = false
	fox.visible = false
	phone.visible = true  # (phone_anchor hides itself until it's needed)
	card.modulate.a = 0.0
	if ending == "true":
		await _true_ending()
	else:
		await _normal_ending()
	finished = true
	if is_inside_tree():
		GameState.go_to_main_menu()


func _skip() -> bool:
	return GameState.debug_skip_cutscenes


func _wait(seconds: float) -> void:
	await get_tree().create_timer(0.05 if _skip() else seconds).timeout


## Move the camera to `position` looking at `point` over `seconds`.
func _shot(position: Vector3, point: Vector3, seconds: float) -> void:
	var target := Transform3D(Basis(), position).looking_at(point, Vector3.UP)
	if _skip() or seconds <= 0.0:
		camera.global_transform = target
		return
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(camera, "global_transform", target, seconds)
	await tween.finished


func _fade(rect: ColorRect, alpha: float, seconds: float) -> void:
	var tween := create_tween()
	tween.tween_property(rect, "color:a", alpha, 0.01 if _skip() else seconds)
	await tween.finished


func _say(conversation: String) -> void:
	if _skip():
		DialogueManager.start(conversation, false)
		DialogueManager.stop()
		return
	await Cutscene.say(conversation)


func _show_card(text: String, seconds: float) -> void:
	card.text = text
	var tween := create_tween()
	tween.tween_property(card, "modulate:a", 1.0, 0.01 if _skip() else 1.2)
	tween.tween_interval(0.05 if _skip() else seconds)
	tween.tween_property(card, "modulate:a", 0.0, 0.01 if _skip() else 1.0)
	await tween.finished


# --- Normal ending ------------------------------------------------------------------

func _normal_ending() -> void:
	clock_text.text = "7:15"
	_set_light(false)
	white.color.a = 1.0
	fade.color.a = 0.0
	# Head down on the desk...
	await _shot(SEAT_EYE + Vector3(0, -0.35, -0.45), $Room/Desk.global_position + Vector3(0, 0.4, 0), 0.0)
	_fade(white, 0.0, 0.25)
	# ...and a gasp: up, to the ringing clock.
	_ring_alarm(5)
	await _shot(SEAT_EYE, clock_text.global_position, 0.5)
	await _wait(2.5)
	# Ready in a rush. At the door: the phone.
	await _fade(fade, 1.0, 0.5)
	await _wait(0.6)
	camera.global_transform = Transform3D(Basis(), Vector3(1.6, 1.6, 1.5)).looking_at(Vector3(2.5, 1.5, 1.5), Vector3.UP)
	await _fade(fade, 0.0, 0.5)
	await _wait(0.6)
	phone_text.text = "3 UNREAD MESSAGES\nFROM MARA"
	phone.hold_in_front(camera)
	AudioManager.play_sound("buzz")
	await _wait(2.8)  # Ren hesitates...
	phone.put_away()  # ...and pockets it, unread.
	await _wait(1.0)
	await _fade(fade, 1.0, 0.8)
	# Final shot: walking into the interview building alone.
	walker.position = Vector3(0, 0, 14)
	camera.global_transform = Transform3D(Basis(), $Interview.global_position + Vector3(0.8, 1.9, 19)).looking_at($Interview.global_position + Vector3(0, 1.5, 0), Vector3.UP)
	await _fade(fade, 0.0, 1.0)
	var walk := create_tween().set_parallel()
	walk.tween_property(walker, "position:z", 3.0, 0.05 if _skip() else 7.0)
	walk.tween_property(camera, "global_position:z", camera.global_position.z - 5.0, 0.05 if _skip() else 7.0)
	await _wait(2.0)
	DialogueManager.start("ch4_normal_end", false)
	if walk.is_running():  # (skipping, it may already be over: never await a past signal)
		await walk.finished
	await _fade(fade, 1.0, 1.5)
	DialogueManager.stop()
	await _show_card("THE END", 3.0)


func _ring_alarm(times: int) -> void:
	for i in times:
		if not is_inside_tree():
			return
		AudioManager.play_sound_at("alarm", clock_text.global_position, 2.0)
		await get_tree().create_timer(0.9).timeout


# --- True ending --------------------------------------------------------------------

func _true_ending() -> void:
	clock_text.text = "6:00"
	_set_light(true)
	white.color.a = 1.0
	fade.color.a = 0.0
	await _shot(SEAT_EYE, $Room/Desk.global_position + Vector3(0, 0.5, 0), 0.0)
	# Waking up gently.
	await _fade(white, 0.0, 3.5)
	await _wait(1.0)
	# The golden light from the window behind.
	await _shot(SEAT_EYE, Vector3(-1.5, 1.4, 3.0), 2.2)
	await _wait(1.5)
	await _shot(SEAT_EYE, phone.global_position, 2.2)
	await _wait(2.0)  # A long moment.
	phone.hold_in_front(camera)
	phone_text.text = "MARA"
	await _wait(1.0)
	for message in TRUE_MESSAGES:
		phone_text.text += "\n" + message
		AudioManager.play_sound("buzz")
		await _wait(1.8)
	# Types, deletes, types again...
	await _type_reply("I'm sorry too", true)
	await _type_reply("Hey. Are you up?", true)
	# ...then presses CALL.
	phone_text.text = "Calling Mara..."
	for i in 2:
		AudioManager.play_sound("phone_ring")
		await _wait(1.3)
	await _say("ch4_true_call")
	await _wait(0.8)
	phone.put_away()
	await _pull_back_out_the_window()
	await _show_card("THE END", 3.0)
	await _post_credits()


## Type `text` letter by letter under the messages; `delete` = then delete it again.
func _type_reply(text: String, delete: bool) -> void:
	var base := phone_text.text
	for i in text.length():
		phone_text.text = base + "\n> " + text.substr(0, i + 1)
		AudioManager.play_sound("typing")
		await _wait(0.09)
	await _wait(0.9)
	if delete:
		for i in range(text.length(), -1, -1):
			phone_text.text = base + "\n> " + text.substr(0, i)
			await _wait(0.035)
		phone_text.text = base
		await _wait(0.6)


## The one free camera shot: back out through the window as the sun rises over
## the city. It moves away behind Ren's head, so Ren's face is never seen.
func _pull_back_out_the_window() -> void:
	ren_body.visible = true
	window_glass.visible = false
	var behind := SEAT_EYE + Vector3(0, 0.25, 1.4)
	await _shot(behind, SEAT_EYE + Vector3(0, -0.2, -1.0), 2.5)
	var out := Vector3(0, 1.7, 5.5)
	await _shot(out, SEAT_EYE, 3.0)
	var sky := Vector3(0, 9.0, 22.0)
	var rise := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	rise.tween_property(sun_disc, "position:y", sun_disc.position.y + 14.0, 0.05 if _skip() else 6.0)
	rise.tween_property(sun, "rotation_degrees:x", -28.0, 0.05 if _skip() else 6.0)
	await _shot(sky, Vector3(0, 6.0, 80.0), 6.0)
	await _wait(1.5)
	await _fade(fade, 1.0, 1.5)


func _post_credits() -> void:
	await _wait(2.0)
	# Ren's desk, empty. The interview notes, folded into a small paper fox.
	ren_body.visible = false
	phone.visible = false
	fox.visible = true
	GameState.set_flag("4-end:post_credits")
	camera.global_transform = Transform3D(Basis(), fox.global_position + Vector3(0.35, 0.25, 0.75)).looking_at(fox.global_position + Vector3(0, 0.08, 0), Vector3.UP)
	await _fade(fade, 0.0, 0.01)
	await _wait(3.0)  # It isn't moving.
	# It tilts its head once.
	var tilt := create_tween().set_trans(Tween.TRANS_SINE)
	tilt.tween_property(fox, "rotation:z", 0.35, 0.05 if _skip() else 0.35)
	tilt.tween_interval(0.05 if _skip() else 0.5)
	tilt.tween_property(fox, "rotation:z", 0.0, 0.05 if _skip() else 0.4)
	await tilt.finished
	await _wait(0.6)
	fade.color.a = 1.0  # Cut to black.
	await _wait(2.0)


# --- Light -----------------------------------------------------------------------------

## true = sunrise (golden light through the window), false = a grey 7:15 morning.
func _set_light(golden: bool) -> void:
	sun.visible = golden
	sun_disc.visible = golden
	$Room/WindowGlass/Glow.visible = golden
	environment.ambient_light_color = Color(1.0, 0.82, 0.6) if golden else Color(0.7, 0.74, 0.8)
	environment.background_color = Color(0.95, 0.7, 0.45) if golden else Color(0.55, 0.6, 0.66)
