@tool
extends Node3D
## A classroom door with a number plate ("2-A"), used in the Ch. 2 school.
## Tap E to open it; it swings into a small dark room behind it. Walking into
## that room fires `entered`, and the area script decides what that means (in
## the Loop, every classroom door "leads back to where you started").
##
## Local layout: the hallway is on the +Z side, the room on the -Z side. The wall
## it sits in should have a 1.2 m wide, 2.3 m tall opening, with its hallway-side
## surface at z = 0 and 0.2 m thick. Rotate the door to face the hallway.
## @tool: the number plate shows the right label in the editor too.
## PLACEHOLDER look: a wooden door with a dark window, a pale frame, a black room.

## Ren walked through the open door into the room behind it.
signal entered(door: Node3D)
## E was pressed on the door (whether or not it opened).
signal open_attempted(door: Node3D)

enum DoorState { CLOSED, AJAR, OPEN }

## How far the door swings, in degrees.
const AJAR_ANGLE := 14.0
const OPEN_ANGLE := 88.0

@export var label := "2-A":
	set(value):
		label = value
		if is_node_ready():
			_set_plate_text(value)
@export var locked := false
## Shown on screen when E is pressed on a locked door.
@export var locked_message := "It's locked."
## Show the dark room behind the door (off when the area builds its own room).
@export var dark_room := true
## If set, walking in through the open door leaves for this area (an area id
## from data/areas.json), like area_exit.tscn does.
@export var next_area := ""

var state := DoorState.CLOSED

@onready var hinge: Node3D = $Hinge
@onready var panel: StaticBody3D = $Hinge/Panel
@onready var interactable: Interactable = $Hinge/Panel/Interactable
@onready var inside_light: OmniLight3D = $InsideLight
@onready var trigger: Area3D = $Trigger

var _tween: Tween


func _ready() -> void:
	_set_plate_text(label)
	$Room.visible = dark_room
	if Engine.is_editor_hint():
		return
	if not next_area.is_empty():
		GameState.preload_area(next_area)  # load it in the background
	if not dark_room:
		$Room.process_mode = Node.PROCESS_MODE_DISABLED
		for body in $Room.find_children("*", "StaticBody3D"):
			body.collision_layer = 0
	interactable.interacted.connect(_on_interacted)
	trigger.body_entered.connect(_on_trigger_body_entered)


## Swing it all the way open (`seconds` 0 = instantly).
func open(seconds: float = 0.7) -> void:
	if state == DoorState.OPEN:
		return
	state = DoorState.OPEN
	interactable.enabled = false
	AudioManager.play_sound_at("door_creak", global_position + Vector3.UP * 1.2)
	_swing(OPEN_ANGLE, seconds)


## Left slightly open, with a little light spilling out (Loop 1: "Classroom 2-A's
## door is slightly open. It wasn't before.").
func set_ajar(on: bool) -> void:
	if on:
		state = DoorState.AJAR
		interactable.enabled = true
		_swing(AJAR_ANGLE, 0.0)
		inside_light.light_energy = 1.2
	else:
		close(0.0)


func close(seconds: float = 0.0) -> void:
	state = DoorState.CLOSED
	interactable.enabled = true
	inside_light.light_energy = 0.0
	_swing(0.0, seconds)


## Hide the whole door (the room number that doesn't exist yet).
func set_shown(shown: bool) -> void:
	visible = shown
	panel.collision_layer = 1 if shown else 0
	interactable.enabled = shown and state != DoorState.OPEN
	trigger.monitoring = shown


func is_open() -> bool:
	return state == DoorState.OPEN


func _swing(angle: float, seconds: float) -> void:
	if _tween:
		_tween.kill()
	if seconds <= 0.0:
		hinge.rotation_degrees.y = angle
		return
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_property(hinge, "rotation_degrees:y", angle, seconds)


func _on_interacted(_player: Node) -> void:
	open_attempted.emit(self)
	if locked:
		GameState.show_message(locked_message)
		AudioManager.play_sound_at("locked", global_position + Vector3.UP * 1.2)
		return
	open()


func _on_trigger_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player") or state != DoorState.OPEN or not visible:
		return
	entered.emit(self)
	if not next_area.is_empty():
		_leave(body)


func _leave(player: Node3D) -> void:
	player.set_cutscene_mode(true)
	await player.hud.fade_to(1.0, 0.6).finished
	GameState.go_to_area(next_area)


## Long names ("KITCHEN") would spill off the small plate: shrink the text to fit it.
func _set_plate_text(text: String) -> void:
	var plate: Label3D = $Plate
	plate.text = text
	var font: Font = plate.font if plate.font else ThemeDB.fallback_font
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, plate.font_size).x * plate.pixel_size
	var room: float = $PlateBack.mesh.size.x - 0.04
	var fit := minf(1.0, room / maxf(width, 0.001))
	plate.scale = Vector3(fit, fit, 1.0)
