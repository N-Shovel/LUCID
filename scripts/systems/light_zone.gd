class_name LightZone
extends Node3D
## A pool of lantern light on the ground. Drowsers can't enter it, and their yawns
## can't reach a player standing inside it (Ch. 1 light puzzle).
##
## Place it at GROUND level (a child of a lantern, so it moves when the lantern is
## Bent). It draws a faint warm circle so the player can see where "safe" ends.
## The light is a vertical cylinder: `radius` across, `height` tall.

@export var radius := 4.5
@export var height := 4.0
@export var lit := true:
	set(value):
		lit = value
		if _ring:
			_ring.visible = value

var _ring: MeshInstance3D


func _ready() -> void:
	add_to_group("light_zone")
	_ring = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.02
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(1.0, 0.75, 0.4, 0.06)
	disc.material = material
	_ring.mesh = disc
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.position.y = 0.04
	_ring.visible = lit
	add_child(_ring)


func contains(point: Vector3) -> bool:
	if not lit:
		return false
	var offset := point - global_position
	if offset.y < -1.0 or offset.y > height:
		return false
	return Vector2(offset.x, offset.z).length() <= radius


## True if any lit LightZone in the scene covers `point`.
static func is_lit(tree: SceneTree, point: Vector3) -> bool:
	return lit_zone_at(tree, point) != null


## The first lit LightZone covering `point`, or null.
static func lit_zone_at(tree: SceneTree, point: Vector3) -> LightZone:
	for zone in tree.get_nodes_in_group("light_zone"):
		if zone.contains(point):
			return zone
	return null
