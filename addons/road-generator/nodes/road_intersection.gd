@tool
@icon ("res://addons/road-generator/resources/road_intersection.png")
class_name RoadIntersection
extends RoadGraphNode
signal on_transform(node: Node3D, low_poly: bool)
@export var settings: IntersectionSettings = null: get = _get_settings, set = _set_settings
@export_group ("Road Generation")
@export var create_geo:= true:
	set(value):
		if value == create_geo:
			return
		create_geo = value
		_do_roadmesh_creation()
		if create_geo:
			emit_transform()
@export var flatten_terrain: bool = true
@export_group ("Internal")
@export var edge_points: Array[RoadPoint] = []: get = _get_edge_points, set = _set_edge_points
var _mesh: MeshInstance3D
var _is_internal_updating: bool = false
var _skip_next_on_transform: bool = false
var is_dirty:= true
func _set_edge_points(value: Array[RoadPoint]) -> void:
	for point in value:
		if is_instance_of(point, RoadIntersection):
			push_error("RoadIntersection %s cannot directly connect to another RoadIntersection %s. Use an intermediate RoadPoint." % [self.name, point.name])
	edge_points = value
	_sort_edges_clockwise()
	if not is_instance_valid(container):
		return
	emit_transform()
func _get_edge_points() -> Array[RoadPoint]:
	return edge_points
func _get_settings() -> IntersectionSettings:
	return settings
func _set_settings(value: IntersectionSettings) -> void:
	settings = value
func _init() -> void:
	settings = IntersectionNGon.new()
func _ready() -> void:
	set_notify_transform(true)
	set_notify_local_transform(true)
	if not container or not is_instance_valid(container):
		var par = get_parent()
		if not par.has_method("is_road_container"):
			push_warning("Parent of RoadIntersection %s is not a RoadContainer" % self.name)
		container = par
	on_transform.connect(container.on_point_update)
	_do_roadmesh_creation()
	if container.debug_scene_visible and is_instance_valid(_mesh):
		_mesh.owner = container.get_owner()
func _get_configuration_warnings() -> PackedStringArray:
	var par = get_parent()
	if par.has_method("is_road_container"):
		return []
	else:
		return ["Intersection should be a direct child of a RoadContainer"]
func _notification(what):
	if not is_instance_valid(container):
		return
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		if _skip_next_on_transform:
			_skip_next_on_transform = false
			return
		var low_poly = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Engine.is_editor_hint()
		emit_transform(low_poly)
func is_road_intersection() -> bool:
	return true
func emit_transform(low_poly: bool = false) -> void:
	is_dirty = true
	on_transform.emit(self, low_poly)
func add_branch(road_point: RoadPoint) -> void:
	if is_instance_of(road_point, RoadIntersection):
		push_error("RoadIntersection %s cannot directly connect to another RoadIntersection %s. Use an intermediate RoadPoint." % [self.name, road_point.name])
		return
	if edge_points.has(road_point):
		push_warning("Already connected to intersection")
		return
	if road_point.container != self.container:
		push_error("Can directly connect RoadPoints and RoadIntersections from the same container")
		return
	edge_points.append(road_point)
	_sort_edges_clockwise()
	var is_prior_connected = road_point.is_prior_connected()
	var is_next_connected = road_point.is_next_connected()
	road_point._is_internal_updating = true
	if not is_prior_connected and not is_next_connected:
		var dir_to_inter: Vector3 = self.position - road_point.position
		var is_fwd_facing: bool = (road_point.global_basis.z.dot(dir_to_inter)) > 0
		if is_fwd_facing:
			road_point.next_pt_init = road_point.get_path_to(self)
		else:
			road_point.prior_pt_init = road_point.get_path_to(self)
	elif is_prior_connected:
		road_point.next_pt_init = road_point.get_path_to(self)
	elif is_next_connected:
		road_point.prior_pt_init = road_point.get_path_to(self)
	else:
		push_error("Cannot connect RoadPoint %s already fully connected" %road_point.name)
		road_point._is_internal_updating = false
		return
	road_point._is_internal_updating = false
	container.update_edges()
	is_dirty = true
	emit_transform()
func remove_branch(road_point: RoadPoint) -> void:
	if not road_point in edge_points:
		push_error("Failed to remove branch, RoadPoint %s not found among edges of RoadIntersection %s" % [road_point.name, self.name])
	edge_points.erase(road_point)
	if road_point.get_node_or_null(road_point.prior_pt_init) == self:
		road_point.prior_pt_init = ^""
	if road_point.get_node_or_null(road_point.next_pt_init) == self:
		road_point.next_pt_init = ^""
	_sort_edges_clockwise()
	container.update_edges()
	is_dirty = true
	emit_transform()
func sort_branches() -> void:
	var new_edges: Array[RoadPoint] = []
	var any_skipped: bool = false
	for _edge in edge_points:
		if is_instance_valid(_edge) and _edge.is_inside_tree() and _edge is RoadPoint:
			new_edges.append(_edge)
		else:
			any_skipped = true
	if any_skipped:
		edge_points = new_edges
	else:
		_sort_edges_clockwise()
func check_rebuild() -> bool:
	if is_queued_for_deletion():
		return false
	if not is_instance_valid(container):
		return false
	if is_dirty:
		_rebuild()
		is_dirty = false
		return true
	return false
func refresh_intersection_mesh() -> void:
	_rebuild()
func _rebuild() -> void:
	if not is_instance_valid(settings) or not is_instance_valid(container):
		return
	if not container.create_geo:
		return
	sort_branches()
	if not edge_points:
		return
	var mesh: Mesh = settings.generate_mesh(self, edge_points, container)
	_mesh.mesh = mesh
	container._create_collisions(_mesh)
func _do_roadmesh_creation():
	var do_create:= _should_add_mesh()
	if do_create:
		_add_road_mesh()
	else:
		_remove_road_mesh()
func _should_add_mesh() -> bool:
	var should_add_mesh = true
	if create_geo == false:
		should_add_mesh = false
	if container.create_geo == false:
		should_add_mesh = false
	return should_add_mesh
func _add_road_mesh() -> void:
	if is_instance_valid(_mesh):
		return
	_mesh = MeshInstance3D.new()
	add_child(_mesh)
	_mesh.name = "intersection_mesh"
	_mesh.layers = container.render_layers
	if container.debug_scene_visible and is_instance_valid(_mesh):
		_mesh.owner = container.get_owner()
func _remove_road_mesh():
	if _mesh == null:
		return
	_mesh.queue_free()
func _sort_edges_clockwise() -> void:
	if edge_points.size() <= 1:
		return
	var axis: Vector3 = self.transform.basis.y.normalized()
	var plane = Plane(axis)
	var origin = plane.project(self.position)
	var angle_zero: Vector3 = plane.project(self.position + self.transform.basis.x) - origin
	angle_zero = angle_zero.normalized()
	edge_points.sort_custom(func(a, b):
		var projected_oa = plane.project(a.position) - origin
		var projected_ob = plane.project(b.position) - origin
		projected_oa = projected_oa.normalized()
		projected_ob = projected_ob.normalized()
		var angle_a = angle_zero.signed_angle_to(projected_oa, axis)
		var angle_b = angle_zero.signed_angle_to(projected_ob, axis)
		return angle_a - angle_b > 0)
