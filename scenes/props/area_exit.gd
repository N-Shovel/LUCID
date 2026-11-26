extends Area3D
## Walk through it to go to the next area (fades to black first).
## The sign above it shows the next area's name from data/areas.json.
## The rippling veil is visual only. The Area3D handles travel from either side.

@export var next_area := "1-2"

var _leaving := false


func _ready() -> void:
	var area := GameState.get_area(next_area)
	$Label3D.text = "To %s" % area.get("name", next_area)
	body_entered.connect(_on_body_entered)
	# Load the next area in the background while the player plays this one.
	GameState.preload_area(next_area)


func _on_body_entered(body: Node3D) -> void:
	if _leaving or not body.is_in_group("player"):
		return
	_leaving = true
	body.set_cutscene_mode(true)
	await body.hud.fade_to(1.0, 0.4).finished
	GameState.go_to_area(next_area)
