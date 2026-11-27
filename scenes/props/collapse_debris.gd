class_name CollapseDebris
extends RefCounted
## Chapter 4's tower is falling apart. These helpers make pieces break off and
## fall into the void (decoration only: the falling chunks have no collision).
##
##   CollapseDebris.burst(self, point, 12)       # chunks rain down around a point
##   await CollapseDebris.drop(floor_piece, 1.5) # a solid piece falls away


## `count` chunks of stone break off around `origin` (within `spread` meters),
## tumble down `fall` meters and vanish.
static func burst(parent: Node, origin: Vector3, count: int = 10, spread: float = 4.0,
		color: Color = Color(0.32, 0.3, 0.38), fall: float = 40.0) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.95
	for i in count:
		var chunk := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(randf_range(0.2, 0.9), randf_range(0.2, 0.7), randf_range(0.2, 0.9))
		chunk.mesh = box
		chunk.material_override = material
		chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(chunk)
		chunk.global_position = origin + Vector3(randf_range(-spread, spread), randf_range(0.0, 2.0), randf_range(-spread, spread))
		var seconds := randf_range(1.6, 3.0)
		var tween := chunk.create_tween().set_parallel()
		tween.tween_property(chunk, "global_position:y", chunk.global_position.y - fall, seconds) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).set_delay(randf_range(0.0, 0.6))
		tween.tween_property(chunk, "rotation", Vector3(randf() * 6.0, randf() * 6.0, randf() * 6.0), seconds + 0.6)
		tween.chain().tween_callback(chunk.queue_free)


## A solid piece of the level (a CSG shape or any Node3D) shakes, then falls
## away `fall` meters and is hidden. Its collision goes first, so whoever stands
## on it drops too. Awaitable.
static func drop(piece: Node3D, shake_seconds: float = 1.0, fall: float = 30.0) -> void:
	var start := piece.position
	var tween := piece.create_tween()
	var steps := int(shake_seconds / 0.06)
	for i in steps:
		tween.tween_property(piece, "position", start + Vector3(randf_range(-0.06, 0.06), randf_range(-0.04, 0.0), randf_range(-0.06, 0.06)), 0.06)
	await tween.finished
	_disable_collision(piece)
	var fall_tween := piece.create_tween().set_parallel()
	fall_tween.tween_property(piece, "position:y", start.y - fall, 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall_tween.tween_property(piece, "rotation_degrees:x", randf_range(-25.0, 25.0), 2.0)
	await fall_tween.finished
	piece.visible = false


## Put a dropped piece back where it was (`start`) and make it solid again.
static func restore(piece: Node3D, start: Vector3) -> void:
	piece.position = start
	piece.rotation = Vector3.ZERO
	piece.visible = true
	if piece is CSGShape3D:
		piece.use_collision = piece.get_meta("had_collision", piece.use_collision)
	for body in piece.find_children("*", "CollisionObject3D", true, false):
		body.collision_layer = body.get_meta("layer", body.collision_layer)


static func _disable_collision(piece: Node3D) -> void:
	if piece is CSGShape3D:
		piece.set_meta("had_collision", piece.use_collision)
		piece.use_collision = false
	for body in piece.find_children("*", "CollisionObject3D", true, false):
		body.set_meta("layer", body.collision_layer)
		body.collision_layer = 0
