extends Bendable
## The Bend on a Drain (drain.gd): opens it.


func _do_bend() -> void:
	get_parent().open_drain()
