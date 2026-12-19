extends StaticBody3D
## A dream error with two authored labels. Show WrongText at first and switch to
## NormalText when Ren notices the error through the Dream Lens.

@export_multiline var normal_text := ""
@export_multiline var wrong_text := ""

@onready var normal_label: Label3D = $NormalText
@onready var inscriptions := get_node_or_null("LensInscriptions") as Node3D
@onready var wrong_label: Label3D = $WrongText


func _ready() -> void:
	if not normal_text.is_empty():
		normal_label.text = normal_text
	if not wrong_text.is_empty():
		wrong_label.text = wrong_text


func restore_normal() -> void:
	normal_label.show()
	wrong_label.hide()
	if inscriptions:
		inscriptions.hide()


func shows_wrong_text() -> bool:
	return wrong_label.visible and wrong_label.modulate.a > 0.5
