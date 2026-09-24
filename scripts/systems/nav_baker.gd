class_name NavBaker
extends RefCounted
## Builds a NavigationRegion3D's navigation mesh (where enemies can walk) when an
## area loads, so editing a level never needs a manual "Bake" click.
##
## Why not just call region.bake_navigation_mesh()? For CSG shapes, Godot would
## read their meshes back from the graphics card, which is slow. Our levels are
## made of boxes, so this builds the same input straight from the box sizes:
## - every CSGBox3D under the region (except ones that subtract), and
## - every BoxShape3D collision shape on a StaticBody3D in the world layer (houses).
## Anything else (lanterns, enemies, props) is ignored.

const WORLD_LAYER := 1


static func bake(region: NavigationRegion3D) -> void:
	var source := NavigationMeshSourceGeometryData3D.new()
	_collect(region, source)
	NavigationServer3D.bake_from_source_geometry_data(region.navigation_mesh, source)
	# Re-assign so the region picks up the freshly baked polygons.
	region.navigation_mesh = region.navigation_mesh


static func _collect(node: Node, source: NavigationMeshSourceGeometryData3D) -> void:
	if node is CSGBox3D and node.operation != CSGShape3D.OPERATION_SUBTRACTION:
		source.add_faces(_box_faces(node.size), node.global_transform)
	elif node is CollisionShape3D and node.shape is BoxShape3D:
		var body := node.get_parent() as StaticBody3D
		if body and body.collision_layer & WORLD_LAYER:
			source.add_faces(_box_faces(node.shape.size), node.global_transform)
	for child in node.get_children():
		_collect(child, source)


## The 12 triangles (36 corners) of a box centered on the origin.
static func _box_faces(size: Vector3) -> PackedVector3Array:
	var h := size / 2.0
	var c := [
		Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, h.y, -h.z), Vector3(-h.x, h.y, -h.z),
		Vector3(-h.x, -h.y, h.z), Vector3(h.x, -h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z),
	]
	# Each face as two triangles, listed by corner index.
	var quads := [[0, 1, 2, 3], [5, 4, 7, 6], [4, 0, 3, 7], [1, 5, 6, 2], [3, 2, 6, 7], [4, 5, 1, 0]]
	var faces := PackedVector3Array()
	for quad in quads:
		faces.append_array([c[quad[0]], c[quad[1]], c[quad[2]], c[quad[0]], c[quad[2]], c[quad[3]]])
	return faces
