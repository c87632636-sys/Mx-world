@tool
@icon ("res://addons/road-generator/resources/road_intersection.png")
class_name IntersectionSettings
extends Resource
func generate_mesh(intersection: Node3D, edges: Array[RoadPoint], container: RoadContainer) -> Mesh:
	push_error("IntersectionSettings.generate_mesh() not implemented by child class.")
	return null
func can_generate_mesh(intersection_transform: Transform3D, edges: Array[RoadPoint]) -> bool:
	for edge in edges:
		if not is_instance_valid(edge):
			push_warning("Invalid edge, cannot create intersection")
			return false
		if edge.position.distance_to(intersection_transform.origin) < get_min_distance_from_intersection_point(edge):
			return false
	return true
func get_min_distance_from_intersection_point(rp: RoadPoint) -> float:
	return 0.0
