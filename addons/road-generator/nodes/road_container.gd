@tool
@icon ("res://addons/road-generator/resources/road_container.png")
class_name RoadContainer
extends Node3D
signal on_road_updated(updated_segments: Array[Node3D])
signal on_transform(node)
const RoadSegment = preload("res://addons/road-generator/nodes/road_segment.gd")
const RoadMaterial = preload("res://addons/road-generator/resources/road_texture.material")
@export_group ("Road Generation")
@export var create_geo:= true: set = _set_create_geo
@export var material_resource: Material: set = _set_material
@export var material_underside: Material: set = _set_material_underside
@export var density: float = -1.0: set = _set_density
@export var use_lowpoly_preview: bool = false
@export var flatten_terrain: bool = true
@export var underside_thickness: float = -1.0: set = _set_thickness
@export_flags_3d_render var render_layers: int = 1:
	set(value):
		render_layers = value
		_defer_refresh_on_change()
@export_group ("Collision")
@export var physics_material: PhysicsMaterial:
	set(value):
		physics_material = value
		_defer_refresh_on_change()
@export var collider_group_name:= "": set = _set_collider_group
@export var collider_meta_name:= "": set = _set_collider_meta
@export var override_collision_layers: bool = false
@export_flags_3d_physics var collision_layer: int = 1:
	set(value):
		collision_layer = value
		_defer_refresh_on_change()
@export_flags_3d_physics var collision_mask: int = 1:
	set(value):
		collision_mask = value
		_defer_refresh_on_change()
@export_group ("Lanes and AI")
@export var generate_ai_lanes:= false: set = _set_gen_ai_lanes
@export var ai_lane_group:= "": set = _set_ai_lane_group
@export var auto_free_vehicles:= true: set = _set_auto_free_vehicles
@export var draw_lanes_editor:= false: get = _get_draw_lanes_editor, set = _set_draw_lanes_editor
@export var draw_lanes_game:= false: get = _get_draw_lanes_game, set = _set_draw_lanes_game
@export_group ("Decoration")
@export var create_edge_curves:= false: set = _set_create_edge_curves
@export_group ("Internal data")
@export var debug:= false
@export var edge_containers: Array[NodePath]
@export var edge_rp_targets: Array[NodePath]
@export var edge_rp_target_dirs: Array[int]
@export var edge_rp_locals: Array[NodePath]
@export var edge_rp_local_dirs: Array[int]
var segid_map = {}
var debug_scene_visible: bool = false
var _dirty: bool = false
var _auto_refresh = true
var _needs_refresh = false
var _draw_lanes_editor: bool = false
var _draw_lanes_game: bool = false
var _manager: RoadManager
var _edge_error: String = ""
var _drag_init_transform
var _drag_source_rp: RoadPoint
var _drag_target_rp: RoadPoint
func _ready():
	setup_road_container.call_deferred()
	set_notify_transform(true)
	set_notify_local_transform(true)
	get_manager()
	update_edges()
	validate_edges()
	rebuild_segments(true)
func _enter_tree() -> void:
	pass
func _exit_tree():
	segid_map = {}
	return
func _get_configuration_warnings() -> PackedStringArray:
	var warnstr
	if get_tree().get_edited_scene_root() != self:
		var any_manager:= false
		var _last_par = get_parent()
		while true:
			if _last_par.get_path() == ^"/root":
				break
			if _last_par.has_method("is_road_manager"):
				any_manager = true
				_last_par._skip_warn_found_rc_child = true
				break
			_last_par = _last_par.get_parent()
		if any_manager == false:
			warnstr = "A RoadContainer should either be the scene root, or have a RoadManager somewhere in its parent hierarchy"
			return [warnstr]
	var has_rp_child = false
	for ch in get_children():
		if ch is RoadPoint:
			has_rp_child = true
			break
	if not has_rp_child:
		warnstr = "Add RoadPoint nodes as children to form a road, or use the Roads menu in the 3D view header"
		return [warnstr]
	if _needs_refresh:
		warnstr = "Refresh outdated geometry by selecting this node and going to 3D view > Roads menu > Refresh Roads"
		return [warnstr]
	if _edge_error != "":
		warnstr = "Refresh roads to clear invalid connections:\n%s" %_edge_error
		return [warnstr]
	return []
func is_road_container() -> bool:
	return true
func get_owner() -> Node:
	return self.owner if is_instance_valid(self.owner) else self
func is_subscene() -> bool:
	return scene_file_path and self != get_tree().edited_scene_root
func _defer_refresh_on_change() -> void:
	if _dirty:
		return
	elif not is_node_ready():
		return
	elif _auto_refresh:
		_dirty = true
		call_deferred("_dirty_rebuild_deferred")
	else:
		_needs_refresh = true
func _set_gen_ai_lanes(value: bool) -> void:
	generate_ai_lanes = value
	_defer_refresh_on_change()
func _set_ai_lane_group(value: String) -> void:
	ai_lane_group = value
	_defer_refresh_on_change()
func _set_auto_free_vehicles(value: bool) -> void:
	auto_free_vehicles = value
	for seg in get_segments():
		for _lane in seg.get_lanes():
			_lane.auto_free_vehicles = value
func _set_collider_group(value: String) -> void:
	collider_group_name = value
	_defer_refresh_on_change()
func _set_collider_meta(value: String) -> void:
	collider_meta_name = value
	_defer_refresh_on_change()
func _set_density(value) -> void:
	density = value
	_defer_refresh_on_change()
func effective_density() -> float:
	if density > 0.0:
		return density
	var manager = get_manager()
	if is_instance_valid(manager) and manager.density > 0.0:
		return manager.density
	else:
		return RoadSegment.DEFAULT_DENSITY
func _set_thickness(value) -> void:
	underside_thickness = value
	_defer_refresh_on_change()
func _set_material(value) -> void:
	material_resource = value
	_defer_refresh_on_change()
func effective_surface_material() -> Material:
	if material_resource:
		return material_resource
	elif is_instance_valid(_manager) and _manager.material_resource:
		return _manager.material_resource
	return null
func _set_material_underside(value) -> void:
	material_underside = value
	_defer_refresh_on_change()
func effective_underside_material() -> Material:
	if material_underside:
		return material_underside
	elif is_instance_valid(_manager) and _manager.material_underside:
		return _manager.material_underside
	return null
func _dirty_rebuild_deferred() -> void:
	if not is_node_ready():
		return
	if _dirty:
		_dirty = false
		call_deferred("rebuild_segments", true)
func _set_draw_lanes_editor(value: bool):
	_draw_lanes_editor = value
	for seg in get_segments():
		if not generate_ai_lanes:
			seg.clear_lane_segments()
		else:
			seg.update_lane_visibility()
func _get_draw_lanes_editor() -> bool:
	return _draw_lanes_editor
func _set_draw_lanes_game(value: bool):
	_draw_lanes_game = value
	for seg in get_segments():
		seg.update_lane_visibility()
func _get_draw_lanes_game() -> bool:
	return _draw_lanes_game
func _set_create_geo(value: bool) -> void:
	if value == create_geo:
		return
	create_geo = value
	for ch in get_children():
		if not ch.has_method("is_road_point"):
			continue
		for rp_ch in ch.get_children():
			if rp_ch.has_method("is_road_segment"):
				rp_ch.do_roadmesh_creation()
	if value == true:
		_dirty = true
		call_deferred("_dirty_rebuild_deferred")
func _set_create_edge_curves(value: bool) -> void:
	create_edge_curves = value
	if create_edge_curves:
		for seg in get_segments():
			seg.generate_edge_curves()
	else:
		for seg in get_segments():
			seg.clear_edge_curves()
func _notification(what):
	if what == NOTIFICATION_TRANSFORM_CHANGED and Engine.is_editor_hint():
		var lmb_down = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		if lmb_down and not _drag_init_transform:
			self._drag_init_transform = global_transform
		elif not lmb_down:
			on_transform.emit(self)
			var manager = get_manager()
			if is_instance_valid(manager):
				manager.on_container_transformed.emit(self)
			_drag_init_transform = null
func get_manager() -> RoadManager:
	var _this_manager: RoadManager = null
	var _last_par = get_parent()
	while true:
		if _last_par == null or not _last_par.is_inside_tree():
			break
		if _last_par.get_path() == ^"/root":
			break
		if _last_par is RoadManager:
			_this_manager = _last_par
		_last_par = _last_par.get_parent()
	_manager = _this_manager
	return _manager
func get_roadpoints(skip_edge_connected = false) -> Array[RoadPoint]:
	var rps: Array[RoadPoint] = []
	for obj in get_children():
		if not obj is RoadPoint:
			continue
		if not obj.visible:
			continue
		if obj.is_queued_for_deletion():
			continue
		var pt: RoadPoint = obj
		rps.append(pt)
	if skip_edge_connected:
		for itm in rps:
			if itm.cross_container_connected():
				rps.erase(itm)
	return rps
func get_intersections() -> Array[RoadIntersection]:
	var results: Array[RoadIntersection] = []
	for obj in get_children():
		if not obj is RoadIntersection:
			continue
		if not obj.visible:
			continue
		if obj.is_queued_for_deletion():
			continue
		var inters: RoadIntersection = obj
		results.append(inters)
	return results
func get_segments() -> Array:
	var segs = []
	for ch in get_children():
		if not ch is RoadPoint:
			continue
		for pt_ch in ch.get_children():
			if not pt_ch is RoadSegment:
				continue
			if pt_ch.is_queued_for_deletion():
				continue
			segs.append(pt_ch)
	return segs
func get_all_road_containers(root: Node) -> Array[RoadContainer]:
	var nodes: Array[RoadContainer] = []
	var dist: float
	for n in root.get_children():
		if n.get_child_count() > 0:
			if n.has_method("is_road_container"):
				var pt: RoadContainer = n
				nodes.append(pt)
			nodes.append_array(get_all_road_containers(n))
		else:
			if n.has_method("is_road_container"):
				var pt: RoadContainer = n
				nodes.append(pt)
	return nodes
func get_open_edges() -> Array[RoadPoint]:
	var rp_edges: Array[RoadPoint] = []
	for idx in len(edge_rp_locals):
		var edge: RoadPoint = get_node_or_null(edge_rp_locals[idx])
		var edge_cont: RoadContainer = get_node_or_null(edge_containers[idx])
		if edge_cont:
			continue
		elif edge and edge.terminated:
			continue
		elif edge:
			rp_edges.append(edge)
		else:
			continue
	return rp_edges
func get_closest_graphnode(g_search_pos: Vector3, ignore_node: RoadGraphNode = null, include_intersections: bool = true) -> RoadGraphNode:
	var nodes: Array[RoadGraphNode] = []
	for _node in get_roadpoints():
		if _node == ignore_node:
			continue
		nodes.append(_node)
	if include_intersections:
		for _node in get_intersections():
			if _node == ignore_node:
				continue
			nodes.append(_node)
	return _cloest_graph_node(g_search_pos, nodes)
func get_closest_edge_road_point(g_search_pos: Vector3, ignore_rp: RoadPoint = null) -> RoadPoint:
	var nodes: Array[RoadGraphNode] = []
	for _node in get_open_edges():
		if _node == ignore_rp:
			continue
		nodes.append(_node)
	return _cloest_graph_node(g_search_pos, nodes) as RoadPoint
func _cloest_graph_node(g_search_pos: Vector3, reference_rps: Array[RoadGraphNode]) -> RoadGraphNode:
	var closest_rp: RoadPoint
	var closest_dist: float
	for rp in reference_rps:
		var this_dist = g_search_pos.distance_squared_to(rp.global_position)
		if not closest_dist or this_dist < closest_dist:
			closest_dist = this_dist
			closest_rp = rp
	return closest_rp
func get_connected_edges() -> Array:
	var rp_edges: Array = []
	for idx in len(edge_rp_locals):
		var edge: RoadPoint = get_node_or_null(edge_rp_locals[idx])
		var target_cont: RoadContainer = get_node_or_null(edge_containers[idx])
		if target_cont and target_cont.scene_file_path:
			print("%s %s is a scene %s" % [Time.get_ticks_msec(), target_cont.name, target_cont.scene_file_path])
		if not target_cont:
			continue
		var target: RoadPoint = target_cont.get_node_or_null(edge_rp_targets[idx])
		if target and edge:
			rp_edges.append( [edge, target, target_cont])
		elif edge and edge.terminated:
			continue
		elif edge:
			continue
		else:
			continue
	return rp_edges
func get_moving_edges() -> Array:
	var rp_edges: Array = []
	for rp in get_connected_edges():
		var edge: RoadPoint = rp[0]
		var target: RoadPoint = rp[1]
		var target_cont: RoadContainer = rp[2]
		if target_cont and target_cont.is_subscene():
			continue
		rp_edges.append( [edge, target, target_cont])
	return rp_edges
func validate_edges(autofix: bool = false) -> bool:
	var is_valid:= true
	for _idx in range(len(edge_rp_locals)):
		var this_pt_path = edge_rp_locals[_idx]
		var this_pt = get_node_or_null(this_pt_path)
		if not is_instance_valid(this_pt):
			is_valid = false
			_invalidate_edge(_idx, autofix, "edge_rp_local node reference is invalid")
			continue
		var this_dir = edge_rp_local_dirs[_idx]
		var target_pt = edge_rp_targets[_idx]
		var target_dir = edge_rp_target_dirs[_idx]
		var target = null
		if this_dir == this_pt.PointInit.NEXT:
			if this_pt.next_pt_init != ^"":
				is_valid = false
				_invalidate_edge(_idx, autofix, "next_pt_init should be empty for this edge's next pt")
				continue
			else:
				target = this_pt.get_next_road_node()
		elif this_dir == this_pt.PointInit.PRIOR:
			if this_pt.prior_pt_init != ^"":
				is_valid = false
				_invalidate_edge(_idx, autofix, "prior_pt_init should be empty for this edge's prior pt")
				continue
			else:
				target = this_pt.get_prior_road_node()
		elif this_dir == -1:
			is_valid = false
			_invalidate_edge(_idx, autofix, "edge_rp_local_dir is -1, should not happen")
			continue
		else:
			is_valid = false
			_invalidate_edge(_idx, autofix, "edge_rp_local_dirs value invalid")
			continue
		if edge_containers[_idx] != ^"":
			var cont = get_node_or_null(edge_containers[_idx])
			if not is_instance_valid(cont):
				is_valid = false
				_invalidate_edge(_idx, autofix, "edge_container reference not valid")
				continue
			var tg_node = cont.get_node_or_null(target_pt)
			if not is_instance_valid(tg_node):
				is_valid = false
				_invalidate_edge(_idx, autofix, "edge_rp_target reference not valid")
				continue
			if not target_dir in [tg_node.PointInit.NEXT, tg_node.PointInit.PRIOR]:
				is_valid = false
				_invalidate_edge(_idx, autofix, "edge_rp_target_dirs value invalid")
				continue
			var tg_ready = is_instance_valid(tg_node.container) and tg_node.container.is_node_ready()
			var this_ready = is_instance_valid(this_pt.container) and this_pt.container.is_node_ready()
			if not tg_ready or not this_ready:
				continue
			if tg_node.global_transform.origin != this_pt.global_transform.origin:
				var loc_diff = tg_node.global_transform.origin - this_pt.global_transform.origin
				if loc_diff.length() < 0.001:
					pass
				elif autofix:
					snap_and_update(tg_node, this_pt)
					continue
				else:
					is_valid = false
					_invalidate_edge(_idx, false, "Edge points don't occupy the same location: %s/%s and %s/%s" % [tg_node.container.name, tg_node.name, this_pt.container.name, this_pt.name])
					continue
		else:
			pass
	if is_valid:
		_edge_error = ""
	elif debug:
		print("Found invalid edges on %s" % self.name)
	return is_valid
func move_connected_road_points():
	if not is_subscene():
		return
	for rp in get_moving_edges():
		var sel_rp: RoadPoint = rp[0]
		var tgt_rp: RoadPoint = rp[1]
		tgt_rp.global_transform = sel_rp.global_transform
		var is_prior_prior: bool = sel_rp.next_pt_init and tgt_rp.next_pt_init
		var is_next_next: bool = sel_rp.prior_pt_init and tgt_rp.prior_pt_init
		if is_prior_prior or is_next_next:
			var basis_y = sel_rp.global_transform.basis.y
			sel_rp.rotate(basis_y, PI)
func update_edges():
	var _tmp_containers: Array[NodePath] = []
	var _tmp_rp_targets: Array[NodePath] = []
	var _tmp_rp_target_dirs: Array[int] = []
	var _tmp_rp_locals: Array[NodePath] = []
	var _tmp_rp_local_dirs: Array[int] = []
	for ch in get_roadpoints():
		var pt: RoadPoint = ch
		if pt.terminated:
			continue
		for this_dir in [RoadPoint.PointInit.NEXT, RoadPoint.PointInit.PRIOR]:
			var is_edge:= false
			var dir_pt_init
			if this_dir == RoadPoint.PointInit.PRIOR:
				dir_pt_init = pt.prior_pt_init
			else:
				dir_pt_init = pt.next_pt_init
			if dir_pt_init == ^"":
				is_edge = true
			elif dir_pt_init == pt.get_path_to(self):
				is_edge = true
			else:
				is_edge = false
			if is_edge == false:
				continue
			_tmp_rp_locals.append(self.get_path_to(pt))
			_tmp_rp_local_dirs.append(this_dir)
			var idx = -1
			for _find_idx in len(edge_rp_locals):
				if _find_idx >= len(edge_rp_locals) or _find_idx >= len(edge_rp_local_dirs):
					break
				if edge_rp_locals[_find_idx] != self.get_path_to(pt):
					continue
				if edge_rp_local_dirs[_find_idx] != this_dir:
					continue
				idx = _find_idx
				break
			if idx >= 0 and len(edge_containers) > idx:
				_tmp_containers.append(edge_containers[idx])
				_tmp_rp_targets.append(edge_rp_targets[idx])
				_tmp_rp_target_dirs.append(edge_rp_target_dirs[idx])
			else:
				_tmp_containers.append(^"")
				_tmp_rp_targets.append(^"")
				_tmp_rp_target_dirs.append(-1)
	edge_containers = _tmp_containers
	edge_rp_targets = _tmp_rp_targets
	edge_rp_target_dirs = _tmp_rp_target_dirs
	edge_rp_locals = _tmp_rp_locals
	edge_rp_local_dirs = _tmp_rp_local_dirs
func remove_segment(seg: RoadSegment) -> void:
	if not seg or not is_instance_valid(seg):
		push_warning("RoadSegment is invalid, cannot remove: ")
		return
	seg.clear_lane_segments()
	var id:= seg.get_id()
	seg.queue_free()
	segid_map.erase(id)
func snap_to_road_point(sel_rp: RoadPoint, tgt_rp: RoadPoint) -> void:
	var res:= get_transform_for_snap_rp(sel_rp, tgt_rp)
	global_transform = res[0]
	var sel_dir: int = res[1]
	var tgt_dir: int = res[2]
	sel_rp.connect_container(sel_dir, tgt_rp, tgt_dir)
func get_transform_for_snap_rp(src_rp: RoadPoint, tgt_rp: RoadPoint) -> Array:
	var rp_trans: Transform3D = src_rp.global_transform
	var tgt_trans: Transform3D = tgt_rp.global_transform
	var cont_trans: Transform3D = global_transform
	var start_dir: int
	var end_dir: int
	var is_prior_prior: bool = src_rp.next_pt_init and tgt_rp.next_pt_init
	var is_next_next: bool = src_rp.prior_pt_init and tgt_rp.prior_pt_init
	if is_prior_prior or is_next_next:
		tgt_trans.basis = tgt_trans.basis.rotated(Vector3(0, 1, 0), PI)
	if is_next_next:
		start_dir = RoadPoint.PointInit.NEXT
		end_dir = RoadPoint.PointInit.NEXT
	elif is_prior_prior:
		start_dir = RoadPoint.PointInit.PRIOR
		end_dir = RoadPoint.PointInit.PRIOR
	elif not src_rp.next_pt_init:
		start_dir = RoadPoint.PointInit.NEXT
		end_dir = RoadPoint.PointInit.PRIOR
	else:
		start_dir = RoadPoint.PointInit.PRIOR
		end_dir = RoadPoint.PointInit.NEXT
	var transform_difference = tgt_trans * rp_trans.affine_inverse()
	return [transform_difference * cont_trans, start_dir, end_dir]
func snap_and_update(rp_a: Node, rp_b: Node) -> void:
	if debug:
		print("Snapping %s and %s" % [rp_a.name, rp_b.name])
	var rpa_sub = rp_a.container.is_subscene()
	var rpb_sub = rp_b.container.is_subscene()
	if rpa_sub and rpb_sub:
		push_warning("Cannot snap together two RoadPoints both of saved subscenes")
		return
	var src_pt
	var tgt_pt
	if rpb_sub:
		src_pt = rp_b
		tgt_pt = rp_a
	else:
		src_pt = rp_a
		tgt_pt = rp_b
	if debug:
		print("Snapping %s/%s to position/settings of %s/%s" % [tgt_pt.container.name, tgt_pt.name, src_pt.container.name, src_pt.name])
	tgt_pt._is_internal_updating = true
	tgt_pt._is_internal_updating = true
	tgt_pt.global_transform = src_pt.global_transform
	tgt_pt.copy_settings_from(src_pt)
	tgt_pt._is_internal_updating = false
	tgt_pt._is_internal_updating = false
func update_lane_seg_connections():
	for obj in get_children():
		if not obj is RoadPoint:
			continue
		if not obj.visible:
			continue
		if obj.is_queued_for_deletion():
			continue
		var pt: RoadPoint = obj
		var prior_valid = pt.prior_seg and is_instance_valid(pt.prior_seg)
		var next_valid = pt.next_seg and is_instance_valid(pt.next_seg)
		if not (prior_valid and next_valid):
			continue
		var prior_seg_lanes = pt.prior_seg.get_lanes()
		var next_seg_lanes = pt.next_seg.get_lanes()
		for prior_ln in prior_seg_lanes:
			for next_ln in next_seg_lanes:
				if prior_ln.lane_next_tag == next_ln.lane_prior_tag:
					if prior_ln.lane_next_tag[0] == "F":
						prior_ln.lane_prior = prior_ln.get_path_to(next_ln)
						next_ln.lane_next = next_ln.get_path_to(prior_ln)
					else:
						assert(prior_ln.lane_next_tag[0] == "R")
						prior_ln.lane_next = prior_ln.get_path_to(next_ln)
						next_ln.lane_prior = next_ln.get_path_to(prior_ln)
func setup_road_container():
	use_lowpoly_preview = true
	var own
	if owner:
		own = owner
	else:
		own = self
	if not is_instance_valid(get_manager()) and not material_resource:
		material_resource = RoadMaterial
func on_point_update(node: RoadGraphNode, low_poly: bool) -> void:
	if not _auto_refresh:
		_needs_refresh = true
		return
	elif not is_instance_valid(node):
		return
	if node is RoadIntersection:
		var inter: RoadIntersection = node
		inter.is_dirty = true
		var was_rebuilt:= inter.check_rebuild()
		if was_rebuilt:
			_emit_road_updated( [inter])
		return
	var point: RoadPoint = node as RoadPoint
	if point.is_on_edge():
		point.container.validate_edges()
	var segs_updated = []
	var res
	if _auto_refresh:
		point.validate_junctions()
	var use_lowpoly = low_poly and use_lowpoly_preview
	if is_instance_valid(point.prior_seg):
		point.prior_seg.low_poly = use_lowpoly
		point.prior_seg.is_dirty = true
		point.prior_seg.call_deferred("check_rebuild")
		segs_updated.append(point.prior_seg)
	elif point.get_node_or_null(point.prior_pt_init) and point.get_node_or_null(point.prior_pt_init).visible:
		var prior = point.get_node_or_null(point.prior_pt_init)
		if not is_instance_valid(prior):
			push_warning("Auto-cleared invalid prior_pt_init %s on %s" % [point.prior_pt_init, point.name])
			point.prior_pt_init = ^""
		elif prior.has_method("is_road_point"):
			res = _process_seg(prior, point, use_lowpoly)
			if res[0] == true:
				segs_updated.append(res[1])
		elif prior is RoadIntersection:
			var inter: RoadIntersection = prior
			inter.is_dirty = true
			var was_rebuilt:= inter.check_rebuild()
			if was_rebuilt:
				segs_updated.append(inter)
	if is_instance_valid(point.next_seg):
		point.next_seg.low_poly = use_lowpoly
		point.next_seg.is_dirty = true
		point.next_seg.call_deferred("check_rebuild")
		segs_updated.append(point.next_seg)
	elif point.get_node_or_null(point.next_pt_init) and point.get_node_or_null(point.next_pt_init).visible:
		var next = point.get_node_or_null(point.next_pt_init)
		if not is_instance_valid(next):
			push_warning("Auto-cleared invalid next_pt_init %s on %s" % [point.next_pt_init, point.name])
			point.next_pt_init = ^""
		elif next.has_method("is_road_point"):
			res = _process_seg(point, next, use_lowpoly)
			if res[0] == true:
				segs_updated.append(res[1])
		elif next is RoadIntersection:
			var inter: RoadIntersection = next
			inter.is_dirty = true
			var was_rebuilt:= inter.check_rebuild()
			if was_rebuilt:
				segs_updated.append(inter)
	if len(segs_updated) > 0:
		_emit_road_updated(segs_updated)
func rebuild_segments(clear_existing:= false):
	if not is_inside_tree() or not is_node_ready():
		return
	var manager = get_manager()
	if is_instance_valid(manager):
		if not manager.is_node_ready():
			return
	update_edges()
	validate_edges(clear_existing)
	_needs_refresh = false
	if debug:
		print("Rebuilding RoadSegments %s" % self.name)
	if clear_existing:
		segid_map = {}
		for ch in get_segments():
			ch.queue_free()
	else:
		pass
	var rebuilt = 0
	var signal_rebuilt = []
	for obj in get_roadpoints():
		var pt: RoadPoint = obj
		var prior_pt
		var next_pt
		if pt.prior_pt_init:
			prior_pt = pt.get_node_or_null(pt.prior_pt_init)
			if not is_instance_valid(prior_pt) or not prior_pt is RoadGraphNode:
				prior_pt = null
		if pt.next_pt_init:
			next_pt = pt.get_node_or_null(pt.next_pt_init)
			if not is_instance_valid(next_pt) or not next_pt is RoadGraphNode:
				next_pt = null
		if not prior_pt and not next_pt:
			push_warning("Road point %s/%s not connected to anything yet" % [pt.get_parent().name, pt.name])
			continue
		var res
		if prior_pt is RoadPoint and prior_pt.visible:
			res = _process_seg(prior_pt, pt)
			if res[0] == true:
				rebuilt += 1
				signal_rebuilt.append(res[1])
		if next_pt is RoadPoint and next_pt.visible:
			res = _process_seg(pt, next_pt)
			if res[0] == true:
				rebuilt += 1
				signal_rebuilt.append(res[1])
	for _inter in get_intersections():
		var inter: RoadIntersection = _inter
		inter.sort_branches()
		if clear_existing:
			inter.is_dirty = true
		var was_rebuilt:= inter.check_rebuild()
		if was_rebuilt:
			signal_rebuilt.append(inter)
	if generate_ai_lanes:
		update_lane_seg_connections()
	if debug:
		print_debug("Road segs rebuilt: ", rebuilt)
	if signal_rebuilt.size() > 0:
		_emit_road_updated(signal_rebuilt)
func segment_rebuild(road_segment: RoadSegment):
	road_segment.check_rebuild()
func _process_seg(pt1: RoadPoint, pt2: RoadPoint, low_poly: bool = false) -> Array:
	var sid = RoadSegment.get_id_for_points(pt1, pt2)
	if sid in segid_map and is_instance_valid(segid_map[sid]):
		var was_rebuilt = segid_map[sid].check_rebuild()
		return [was_rebuilt, segid_map[sid]]
	else:
		var new_seg = RoadSegment.new(self)
		new_seg.set_meta("_edit_lock_", true)
		new_seg.set_meta("_edit_group_", true)
		pt1.add_child(new_seg)
		if debug_scene_visible:
			new_seg.owner = self.get_owner()
		new_seg.low_poly = low_poly
		new_seg.start_point = pt1
		new_seg.end_point = pt2
		if pt1.next_pt_init != pt1.get_path_to(pt2):
			new_seg._start_flip = true
		else:
			new_seg._start_flip = false
		if pt2.prior_pt_init != pt2.get_path_to(pt1):
			new_seg._end_flip = true
		else:
			new_seg._end_flip = false
		segid_map[sid] = new_seg
		new_seg.material = effective_surface_material()
		new_seg.material_underside = effective_underside_material()
		new_seg.check_rebuild()
		var segment_thickness: float
		return [true, new_seg]
func _invalidate_edge(_idx, autofix: bool, reason = ""):
	_edge_error = reason
	var reason_str = "" if reason == "" else " due to %s" %reason
	if _drag_init_transform:
		return
	push_warning("Invalid cross-container connection, %s with edge index %s%s" % [self.name, _idx, reason_str])
	if not autofix:
		return
	edge_containers[_idx] = ^""
	edge_rp_targets[_idx] = ^""
	edge_rp_target_dirs[_idx] = -1
func _create_collisions(road_mesh: MeshInstance3D) -> void:
	for ch in road_mesh.get_children():
		ch.queue_free()
	var manager = get_manager()
	road_mesh.create_trimesh_collision()
	for ch in road_mesh.get_children():
		var sbody:= ch as StaticBody3D
		if not sbody:
			continue
		if collider_group_name != "":
			sbody.add_to_group(collider_group_name)
		elif is_instance_valid(manager) and manager.collider_group_name != "":
			sbody.add_to_group(manager.collider_group_name)
		if collider_meta_name != "":
			sbody.set_meta(collider_meta_name, true)
		elif is_instance_valid(manager) and manager.collider_meta_name != "":
			sbody.set_meta(manager.collider_meta_name, true)
		if physics_material != null:
			sbody.physics_material_override = physics_material
		elif is_instance_valid(manager) and manager.physics_material != null:
			sbody.physics_material_override = manager.physics_material
		if override_collision_layers:
			sbody.collision_layer = collision_layer
			sbody.collision_mask = collision_mask
		elif is_instance_valid(manager):
			sbody.collision_layer = manager.collision_layer
			sbody.collision_mask = manager.collision_mask
		sbody.set_meta("_edit_lock_", true)
func _emit_road_updated(segments: Array) -> void:
	if self.debug:
		print_debug("Road segs rebuilt: ", len(segments))
	on_road_updated.emit(segments)
	if is_instance_valid(_manager):
		_manager.on_container_update(segments)
