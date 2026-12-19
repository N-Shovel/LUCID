extends StaticBody3D
## "ARE YOU GOOD ENOUGH?", floating in front of the Examiner's cracked face in
## Phase 3. Approved adaptation: the question itself is the dream error. Look at
## it through the Dream Lens to notice it: that fills Lucidity (enough for a
## full-power Dawnbreak), and the question dissolves (its "normal version" is no
## question at all). If the fight goes on, the Examiner asks again (`ask()`).
##
## On the aim_only layer (8): the aim ray hits it, but nothing else does.

@onready var label: Label3D = $Label
@onready var dream_error: DreamError = $DreamError
@onready var shape: CollisionShape3D = $CollisionShape3D

## How loud it's asking: the text grows each time it repeats.
var loudness := 0


func _ready() -> void:
	hide_question()


## The Examiner asks (again): the text appears and can be noticed.
func ask() -> void:
	visible = true
	label.visible = true
	shape.disabled = false
	dream_error.reset()


## Each repeat is LOUDER: bigger text.
func repeat_louder() -> void:
	loudness = mini(loudness + 1, 6)
	var tween := create_tween()
	tween.tween_property(label, "scale", Vector3.ONE * (1.0 + 0.1 * loudness) * 1.15, 0.1)
	tween.tween_property(label, "scale", Vector3.ONE * (1.0 + 0.1 * loudness), 0.3)


func is_asking() -> bool:
	return visible and not dream_error.is_noticed


## DreamError calls this at the peak of its green flash: the question is gone.
func restore_normal() -> void:
	# Asked again (ask() resets the error) before the flash peaked: keep the new question.
	if not dream_error.is_noticed:
		return
	label.visible = false
	shape.set_deferred("disabled", true)


func hide_question() -> void:
	visible = false
	shape.disabled = true
	loudness = 0
	label.scale = Vector3.ONE
