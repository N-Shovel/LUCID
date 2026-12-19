extends Node3D
## A plain hinged door (Ch. 3: the blue front door of Grandma's house). This
## node is the hinge; the panel is a child. open() swings it by `open_angle`
## degrees around the hinge (positive = counter-clockwise seen from above).

@export var open_angle := 95.0

var is_open := false

var _tween: Tween


func open(seconds: float = 1.0) -> void:
	if is_open:
		return
	is_open = true
	AudioManager.play_sound_at("door_creak", global_position + Vector3.UP * 1.2)
	_swing(open_angle, seconds)


func close(seconds: float = 0.0) -> void:
	is_open = false
	_swing(0.0, seconds)


func _swing(angle: float, seconds: float) -> void:
	if _tween:
		_tween.kill()
	if seconds <= 0.0:
		rotation_degrees.y = angle
		return
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(self, "rotation_degrees:y", angle, seconds)
