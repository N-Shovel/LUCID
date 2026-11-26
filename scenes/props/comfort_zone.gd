class_name ComfortZone
extends Area3D
## Ch. 3 COMFORT ZONE: an especially cozy spot (the old couch, a nest of
## blankets). Resting in it refills Air completely, but it also slowly fills
## Drowsiness, and a gentle current draws Ren toward its middle. Stay too long
## and Ren falls asleep deeper. (Story Bible: "the chapter's central
## temptation, built into gameplay".)
##
## Place it around a cozy prop and set `size`. The origin is the center of the
## BOTTOM of the box (like story_trigger.tscn). The warm light is part of it.
## Nothing happens while movement is locked (the safety rule).

## Ren is inside for the first time (the area plays Mote's comment).
signal rested_first_time
## Drowsiness went past `warn_at` while resting here (Mote: "get up").
signal getting_drowsy

@export var size := Vector3(3, 2.5, 3)
## Air refilled per second while inside (Air is 100: a full refill in ~2 s).
@export var air_per_second := 60.0
## Drowsiness added per second while inside (100 = asleep: ~14 s at 7).
@export var drowsiness_per_second := 7.0
## The pull toward the middle, in meters per second (easy to swim against).
@export var pull_speed := 0.7
## Drowsiness at which `getting_drowsy` fires (once per visit).
@export var warn_at := 55.0

var _player: Node3D
var _has_rested := false
var _warned := false

@onready var light: OmniLight3D = $Light


func _ready() -> void:
	var box := BoxShape3D.new()
	box.size = size
	$CollisionShape3D.shape = box
	$CollisionShape3D.position.y = size.y / 2.0
	light.position.y = size.y * 0.6
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func is_player_inside() -> bool:
	return _player != null


func _physics_process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	if _player.is_movement_locked() or not _player.eyes_open():
		_player.clear_flow(self)
		return
	_player.air.add(air_per_second * delta)
	_player.drowsiness.add(drowsiness_per_second * delta)
	if not _warned and _player.drowsiness.value >= warn_at:
		_warned = true
		getting_drowsy.emit()
	# The soft pull toward the coziest spot (the middle, a little above the floor).
	var center := global_position + Vector3.UP * minf(size.y * 0.4, 1.0)
	var to_center: Vector3 = center - _player.global_position
	if to_center.length() > 0.4:
		_player.set_flow(self, to_center.normalized() * pull_speed)
	else:
		_player.set_flow(self, Vector3.ZERO)
	# The light breathes, warm and slow.
	light.light_energy = 1.1 + sin(Time.get_ticks_msec() / 700.0) * 0.2


func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	_player = body
	_warned = false
	if not _has_rested:
		_has_rested = true
		rested_first_time.emit()


func _on_body_exited(body: Node3D) -> void:
	if body != _player:
		return
	_player.clear_flow(self)
	_player = null
	light.light_energy = 1.0
