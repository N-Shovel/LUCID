class_name Drowsiness
extends Meter
## Rises from yawns, whispers, comfort zones and running out of Air.
## When it fills up, the player "falls asleep deeper" (the game's version of death).
## It slowly drains again once nothing has added to it for a moment.

## Seconds after the last increase before it starts draining.
@export var recovery_delay := 2.0
## How much it drains per second while recovering.
@export var recovery_rate := 8.0

var _time_since_increase := INF


func add(amount: float) -> void:
	if amount > 0.0:
		if GameState.debug_invincible:
			return
		_time_since_increase = 0.0
	super(amount)


func _process(delta: float) -> void:
	_time_since_increase += delta
	if _time_since_increase >= recovery_delay and value > 0.0:
		value -= recovery_rate * delta
