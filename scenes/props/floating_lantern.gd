extends Node3D
## A paper lantern floating over the street, bobbing gently. Its light keeps
## Drowsers out (LightZone). The Lamplighter lights and blows these out.
## The origin is on the GROUND; the lantern floats `height` meters above it.

@export var height := 3.5
@export var lit := true
## Set false for decoration-only lanterns (up on rooftops) that shouldn't make a
## safe zone on the street.
@export var makes_safe_zone := true

@onready var lantern: Node3D = $Lantern
@onready var glow: LanternGlow = $LanternGlow
@onready var zone: LightZone = $LightZone

var _seed := randf() * TAU


func _ready() -> void:
	lantern.position.y = height
	if not makes_safe_zone:
		glow.zone = null
		zone.queue_free()
	glow.set_lit(lit, 0.0)


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	lantern.position.y = height + sin(t * 1.3 + _seed) * 0.12
	lantern.rotation.y = sin(t * 0.7 + _seed) * 0.3


func set_lit(on: bool, seconds: float = 0.4) -> void:
	lit = on
	glow.set_lit(on, seconds)
