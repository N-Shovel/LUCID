extends StaticBody3D
## A lens-only dream error made of text: it reads normally to the naked eye, but
## through the Dream Lens the words change to what's wrong (every trophy says
## the same name; every day on the calendar is a TEST; every grade is an F).
## Once noticed it keeps its normal words for good.
##
## The scene needs two Label3D children, NormalText and WrongText, and a
## DreamError child with lens_only = true. The texts come from the exports below
## so each copy can say something different.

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
	$DreamError.lens_amount_changed.connect(_on_lens_amount_changed)
	_on_lens_amount_changed(0.0)


## 0 = the normal words, 1 = the wrong ones (the lens is fully up).
func _on_lens_amount_changed(amount: float) -> void:
	normal_label.visible = amount < 0.5
	wrong_label.visible = amount >= 0.5
	if inscriptions:
		inscriptions.visible = wrong_label.visible


func shows_wrong_text() -> bool:
	return wrong_label.visible and wrong_label.modulate.a > 0.5
