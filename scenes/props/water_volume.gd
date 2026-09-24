extends Area3D
## Swimmable water. Set `size` in the Inspector; the collision box and the visible
## surface are built from it when the game starts. The node's origin is the CENTER
## of the water box, so the surface is at origin.y + size.y / 2.

@export var size := Vector3(10, 5, 10)

@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var surface: MeshInstance3D = $Surface


func _ready() -> void:
	var box := BoxShape3D.new()
	box.size = size
	collision_shape.shape = box
	var plane := PlaneMesh.new()
	plane.size = Vector2(size.x, size.z)
	surface.mesh = plane
	surface.position.y = size.y / 2.0
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func get_surface_y() -> float:
	return global_position.y + size.y / 2.0


func _on_body_entered(body: Node3D) -> void:
	if body.has_method("enter_water"):
		body.enter_water(self)


func _on_body_exited(body: Node3D) -> void:
	if body.has_method("exit_water"):
		body.exit_water(self)
