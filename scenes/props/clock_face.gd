extends StaticBody3D
## A clock face that builds its own numbers. With hours = 13 it's the Ch. 1 dream
## error; with 12 it's a normal clock (the Ch. 1 time puzzle will reuse this).
## The face points along +Z (toward the viewer).
## PLACEHOLDER look: flat disc, Label3D numbers, box hands.

@export_range(1, 24) var hours := 13
@export var radius := 1.2
## Where the hands point, in hours (e.g. 6.0 = six o'clock).
@export var shown_time := 3.25:
	set(value):
		shown_time = value
		_update_hands()

@onready var numbers: Node3D = $Numbers
@onready var hour_hand: Node3D = $HourHand
@onready var minute_hand: Node3D = $MinuteHand


func _ready() -> void:
	for i in range(1, hours + 1):
		var label := Label3D.new()
		label.text = str(i)
		label.font_size = 72
		label.outline_size = 10
		label.modulate = Color(0.15, 0.1, 0.2)
		label.outline_modulate = Color(0.95, 0.9, 0.8)
		# Angle measured clockwise from 12 o'clock (straight up).
		var angle := TAU * i / hours
		label.position = Vector3(sin(angle), cos(angle), 0.0) * radius * 0.8 + Vector3(0, 0, 0.06)
		numbers.add_child(label)
	_update_hands()


func _update_hands() -> void:
	if not is_node_ready():
		return
	# rotation.z turns counter-clockwise, so negate for clockwise hands.
	hour_hand.rotation.z = -TAU * fmod(shown_time, hours) / hours
	minute_hand.rotation.z = -TAU * fmod(shown_time, 1.0)
