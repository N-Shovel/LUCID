class_name SightCheck
extends RefCounted
## "Can Ren see this point right now?" Used by everything in Chapter 2 that
## reacts to being looked at: Echoes (they only move while NOT seen), the poster
## that changes when you look away, the chalkboard that writes a new answer.
##
## A point counts as seen when all of these are true:
## - it's in front of the camera and inside its view. This uses the camera's
##   CURRENT field of view, so raising the Dream Lens (FOV 75 -> 55) really
##   narrows what you can see (an approved adaptation: Echoes creep in from
##   the edges while you use the lens);
## - while the lens is up, it's inside the lens's clear circle (outside it, the
##   paper frame darkens the screen; see lens_frame.gdshader);
## - nothing solid (world layer 1) is in between.
## Ren's eyes are closed while falling asleep, so nothing is seen then.
##
## Works without a window (headless tests): it only uses camera math and rays.

## Radius of the lens's clear circle as a fraction of the screen height, and how
## much bigger it is while the lens is still rising. Same numbers as
## scenes/player/shaders/lens_frame.gdshader (`radius`, and the 0.35 in `grown`).
const LENS_RADIUS := 0.44
const LENS_GROW := 0.35
const WORLD_LAYER := 1


## Can `camera` see `point`? `lens_amount` is how far the Dream Lens is raised
## (0..1). `exclude` = colliders the line-of-sight ray should ignore (the thing
## being looked at, if it's solid itself).
static func can_see(camera: Camera3D, point: Vector3, lens_amount: float = 0.0, exclude: Array[RID] = []) -> bool:
	if camera == null or not camera.is_inside_tree():
		return false
	if camera.is_position_behind(point) or not camera.is_position_in_frustum(point):
		return false
	if lens_amount > 0.0 and not _inside_lens(camera, point, lens_amount):
		return false
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, point, WORLD_LAYER)
	query.exclude = exclude
	return camera.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## The same check from the player's eyes (finds the player in the scene tree).
static func player_sees(node: Node, point: Vector3, exclude: Array[RID] = []) -> bool:
	var player := node.get_tree().get_first_node_in_group("player")
	if player == null or not player.has_method("eyes_open") or not player.eyes_open():
		return false
	return can_see(player.camera, point, player.lens.amount, exclude)


## True if any of `points` can be seen (an Echo is seen if any part of it is).
static func player_sees_any(node: Node, points: Array[Vector3], exclude: Array[RID] = []) -> bool:
	for point in points:
		if player_sees(node, point, exclude):
			return true
	return false


static func _inside_lens(camera: Camera3D, point: Vector3, lens_amount: float) -> bool:
	var screen := camera.get_viewport().get_visible_rect().size
	# Distance from the middle of the screen, measured in screen heights (the
	# same units the lens frame shader uses).
	var offset := (camera.unproject_position(point) - screen / 2.0) / screen.y
	var radius := LENS_RADIUS * (1.0 + (1.0 - lens_amount) * LENS_GROW)
	return offset.length() <= radius
