@tool
@icon ("res://addons/road-generator/resources/road_point.png")
class_name RoadPoint
extends RoadGraphNode
signal on_transform(node, low_poly)
enum LaneType {NO_MARKING, SHOULDER, SLOW, MIDDLE, FAST, TWO_WAY, ONE_WAY, SINGLE_LINE, TRANSITION_ADD, TRANSITION_REM,}
enum LaneDir {NONE, FORWARD, REVERSE, BOTH}
enum TrafficUpdate {ADD_FORWARD, ADD_REVERSE, REM_FORWARD, REM_REVERSE, MOVE_DIVIDER_LEFT, MOVE_DIVIDER_RIGHT,}
enum PointInit {NEXT, PRIOR,}
enum Alignment {GEOMETRIC, DIVIDER,}
const RoadSegment = preload("res://addons/road-generator/nodes/road_segment.gd")
const UI_TIMEOUT = 50
const COLOR_YELLOW = Color(0.7, 0.7, 0, 7)
const COLOR_RED = Color(0.7, 0.3, 0.3)
const SEG_DIST_MULT: float = 8.0
const DEFAULT_LANE_WIDTH: float = 4.0
@export_group ("Lanes")
@export var traffic_dir: Array[LaneDir]: get = _get_dir, set = _set_dir
@export var auto_lanes:= true: get = _get_auto_lanes, set = _set_auto_lanes
@export var lanes: Array[LaneType]: get = _get_lanes, set = _set_lanes
@export var terminated:= false: set = _set_terminated
@export_group ("Road Generation")
@export var prior_mag:= 5.0: get = _get_prior_mag, set = _set_prior_mag
@export var next_mag:= 5.0: get = _get_next_mag, set = _set_next_mag
@export var create_geo:= true: set = _set_create_geo
@export var flatten_terrain: bool = true
@export var lane_width:= DEFAULT_LANE_WIDTH: get = _get_lane_width, set = _set_lane_width
@export var shoulder_width_l:= 2.0: get = _get_shoulder_width_l, set = _set_shoulder_width_l
@export var shoulder_width_r:= 2.0: get = _get_shoulder_width_r, set = _set_shoulder_width_r
@export var gutter_profile:= Vector2(2.0, -0.5): get = _get_profile, set = _set_profile
@export var alignment: Alignment: get = _get_alignment, set = _set_alignment
@export var underside_thickness: float = -1.0: set = _set_thickness
@export_group ("Internal data")
@export var prior_pt_init: NodePath: get = _get_prior_pt_init, set = _set_prior_pt_init
@export var next_pt_init: NodePath: get = _get_next_pt_init, set = _set_next_pt_init
var rev_width_mag:= -8.0
var fwd_width_mag:= 8.0
var prior_seg: RoadSegment
var next_seg: RoadSegment
var geom: ImmediateMesh
var _last_update_ms
var _is_internal_updating: bool = false
var _skip_next_on_transform: bool = false
func _init():
	traffic_dir = [LaneDir.REVERSE, LaneDir.REVERSE, LaneDir.FORWARD, LaneDir.FORWARD]
	lanes = [LaneType.SLOW, LaneType.FAST, LaneType.FAST, LaneType.SLOW]
func _ready():
	set_notify_transform(true)
	set_notify_local_transform(true)
	traffic_dir = traffic_dir.duplicate(true)
	lanes = lanes.duplicate(true)
	if not container or not is_instance_valid(container):
		var par = get_parent()
		if not par.has_method("is_road_container"):
			push_warning("Parent of RoadPoint %s is not a RoadContainer" % self.name)
		container = par
	on_transform.connect(container.on_point_update)
	container.update_edges()
func _enter_tree() -> void:
	pass
func _exit_tree():
	if is_queued_for_deletion():
		if is_instance_valid(prior_seg):
			prior_seg.queue_free()
		if is_instance_valid(next_seg):
			next_seg.queue_free()
func _to_string():
	var parname
	if self.get_parent():
		parname = self.get_parent()
	else:
		parname = "[not in scene]"
	return "RoadPoint %s (id:%s)" % [self.name, self.get_instance_id()]
func _get_configuration_warnings() -> PackedStringArray:
	var par = get_parent()
	if not par.has_method("is_road_container"):
		return ["Must be a child of a RoadContainer"]
	return []
func is_road_point() -> bool:
	return true
func _set_lanes(values):
	lanes = values
	if not is_instance_valid(container):
		return
	emit_transform()
func _get_lanes():
	return lanes
func _set_auto_lanes(value):
	auto_lanes = value
	if not is_instance_valid(container):
		return
	emit_transform()
func _get_auto_lanes():
	return auto_lanes
func _set_dir(values):
	traffic_dir = values
	if not is_instance_valid(container):
		return
	emit_transform()
func _get_dir():
	return traffic_dir
func _set_lane_width(value):
	lane_width = value
	if not is_instance_valid(container):
		return
	emit_transform()
func _get_lane_width():
	return lane_width
func _set_shoulder_width_l(value):
	shoulder_width_l = value
	if not is_instance_valid(container):
		return
	emit_transform()
func _get_shoulder_width_l():
	return shoulder_width_l
func _set_shoulder_width_r(value):
	shoulder_width_r = value
	if not is_instance_valid(container):
		return
	emit_transform()
func _get_shoulder_width_r():
	return shoulder_width_r
func _set_profile(value: Vector2):
	gutter_profile = value
	if not is_instance_valid(container):
		return
	emit_transform()
func _get_profile():
	return gutter_profile
func _set_prior_pt_init(value: NodePath):
	var _pre_assign = prior_pt_init
	prior_pt_init = value
	if not is_instance_valid(container):
		return
	_autofix_noncyclic_references(_pre_assign, value, true)
	emit_transform()
func _get_prior_pt_init():
	return prior_pt_init
func _set_next_pt_init(value: NodePath):
	var _pre_assign = next_pt_init
	next_pt_init = value
	if not is_instance_valid(container):
		return
	_autofix_noncyclic_references(_pre_assign, value, false)
	emit_transform()
func _set_terminated(value: bool) -> void:
	terminated = value
	if is_instance_valid(container):
		container.update_edges()
func _get_next_pt_init():
	return next_pt_init
func _set_prior_mag(value):
	prior_mag = value
	if not is_instance_valid(container):
		return
	_notification(Node3D.NOTIFICATION_TRANSFORM_CHANGED)
func _get_prior_mag():
	return prior_mag
func _set_next_mag(value):
	next_mag = value
	if not is_instance_valid(container):
		return
	_notification(Node3D.NOTIFICATION_TRANSFORM_CHANGED)
func _get_next_mag():
	return next_mag
func _set_create_geo(value: bool) -> void:
	if value == create_geo:
		return
	create_geo = value
	for ch in get_children():
		if ch.has_method("is_road_segment"):
			ch.do_roadmesh_creation()
	if value == true:
		emit_transform()
func _get_alignment() -> Alignment:
	return alignment
func _set_alignment(value: Alignment) -> void:
	if value == alignment:
		return
	alignment = value
	if not is_instance_valid(container):
		return
	emit_transform()
func _set_thickness(value: float) -> void:
	underside_thickness = value
	if not is_instance_valid(container):
		return
	emit_transform()
func _notification(what):
	if not is_instance_valid(container):
		return
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		if _skip_next_on_transform:
			_skip_next_on_transform = false
			return
		var low_poly = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Engine.is_editor_hint()
		emit_transform(low_poly)
func emit_transform(low_poly = false):
	if _is_internal_updating:
		return
	if auto_lanes:
		assign_lanes()
	var _gizmos: Array[Node3DGizmo] = get_gizmos()
	if !_gizmos.is_empty():
		var _gizmo: Node3DGizmo = _gizmos[0]
		if is_instance_valid(_gizmo):
			_gizmo.get_plugin().refresh_gizmo(_gizmo)
	on_transform.emit(self, low_poly)
func is_on_edge() -> bool:
	if self.prior_pt_init and self.next_pt_init:
		return false
	return true
func cross_container_connected() -> bool:
	if not is_on_edge():
		return false
	var _pr = get_prior_road_node()
	if is_instance_valid(_pr) and _pr.container != self.container:
		return true
	var _nt = get_next_road_node()
	if is_instance_valid(_nt) and _nt.container != self.container:
		return true
	return false
func is_prior_connected() -> bool:
	if self.prior_pt_init:
		return true
	for _idx in range(len(container.edge_rp_locals)):
		if container.get_node_or_null(container.edge_rp_locals[_idx]) != self:
			continue
		if container.edge_rp_local_dirs[_idx] != PointInit.PRIOR:
			continue
		return container.edge_containers[_idx] != ^""
	if not self.terminated:
		push_warning("RP should have been present in container edge list (is_prior_connected)")
	return false
func is_next_connected() -> bool:
	if self.next_pt_init:
		return true
	for _idx in range(len(container.edge_rp_locals)):
		if container.get_node_or_null(container.edge_rp_locals[_idx]) != self:
			continue
		if container.edge_rp_local_dirs[_idx] != PointInit.NEXT:
			continue
		return container.edge_containers[_idx] != ^""
	if not self.terminated:
		push_warning("RP should have been present in container edge list (is_next_connected)")
	return false
func get_prior_rp():
	return get_prior_road_node()
func get_prior_road_node(limit_same_container: bool = false) -> RoadGraphNode:
	if self.prior_pt_init:
		return get_node_or_null(prior_pt_init)
	if limit_same_container:
		return null
	for _idx in range(len(container.edge_rp_locals)):
		if container.get_node_or_null(container.edge_rp_locals[_idx]) != self:
			continue
		if container.edge_rp_local_dirs[_idx] != PointInit.PRIOR:
			continue
		if not container.edge_containers[_idx]:
			return null
		var target_container = container.get_node_or_null(container.edge_containers[_idx])
		if not is_instance_valid(target_container):
			push_warning("Invalid edge container on %s, refresh roads" %container.name)
			return null
		var reverse_rp = target_container.get_node_or_null(container.edge_rp_targets[_idx])
		if not is_instance_valid(reverse_rp):
			push_warning("Invalid reciprocal edge RP on container %s, refresh roads" %target_container.name)
			return null
		return reverse_rp
	if not self.terminated:
		push_warning("RP should have been present in container edge list (get_prior_road_node)")
	return null
func get_next_rp():
	return get_next_road_node()
func get_next_road_node(limit_same_container: bool = false) -> RoadGraphNode:
	if self.next_pt_init:
		return get_node_or_null(next_pt_init)
	if limit_same_container:
		return null
	for _idx in range(len(container.edge_rp_locals)):
		if container.get_node_or_null(container.edge_rp_locals[_idx]) != self:
			continue
		if container.edge_rp_local_dirs[_idx] != PointInit.NEXT:
			continue
		if not container.edge_containers[_idx]:
			return null
		var target_container = container.get_node_or_null(container.edge_containers[_idx])
		if not is_instance_valid(target_container):
			push_warning("Invalid edge container on %s, refresh roads" %container.name)
			return null
		var reverse_rp = target_container.get_node_or_null(container.edge_rp_targets[_idx])
		if not is_instance_valid(reverse_rp):
			push_warning("Invalid reciprocal edge RP on container %s, refresh roads" %target_container.name)
			return null
		return reverse_rp
	if not self.terminated:
		push_warning("RP should have been present in container edge list (get_next_road_node)")
	return null
func get_last_rp(direction: int):
	var _next_itr_point = null
	var _prev_itr_point = null
	var first_loop:= true
	while _next_itr_point != self:
		if first_loop:
			first_loop = false
			if direction == PointInit.NEXT:
				if not self.next_pt_init:
					return self
				_next_itr_point = self.get_node_or_null(self.next_pt_init)
			else:
				if not self.prior_pt_init:
					return self
				_next_itr_point = self.get_node_or_null(self.prior_pt_init)
			if not is_instance_valid(_next_itr_point) or not _next_itr_point.has_method("is_road_point"):
				return self
			_prev_itr_point = self
			continue
		var this_tmp = _next_itr_point.get_node_or_null(_next_itr_point.next_pt_init)
		if this_tmp == null or not this_tmp.has_method("is_road_point"):
			return _next_itr_point
		if this_tmp == _prev_itr_point:
			this_tmp = _next_itr_point.get_node_or_null(_next_itr_point.prior_pt_init)
		if this_tmp == null or not this_tmp.has_method("is_road_point"):
			return _next_itr_point
		if this_tmp == _prev_itr_point:
			return this_tmp
		_prev_itr_point = _next_itr_point
		_next_itr_point = this_tmp
	return self
func assign_lanes():
	lanes.clear()
	if len(traffic_dir) == 1:
		lanes.append(LaneType.NO_MARKING)
		return
	var flips = []
	var only_fwd_rev = true
	var fwd_rev = [LaneDir.FORWARD, LaneDir.REVERSE]
	for i in range(len(traffic_dir) - 1):
		if not traffic_dir[i] in fwd_rev:
			only_fwd_rev = false
			break
		if not traffic_dir[i + 1] in fwd_rev:
			only_fwd_rev = false
			break
		var reversed = traffic_dir[i] != traffic_dir[i + 1]
		flips.append(reversed)
	if only_fwd_rev:
		var running_same_dir = 0
		for i in range(len(traffic_dir) - 1):
			if flips[i]:
				if i == 0:
					lanes.append(LaneType.TWO_WAY)
				elif running_same_dir == 0:
					push_warning("No texture available for double-yellow on both sides of lane, using one-way")
					lanes.append(LaneType.ONE_WAY)
				else:
					lanes.append(LaneType.FAST)
				running_same_dir = 0
			else:
				if i == 0:
					lanes.append(LaneType.SLOW)
				elif running_same_dir == 0:
					lanes.append(LaneType.FAST)
				else:
					lanes.append(LaneType.MIDDLE)
				running_same_dir += 1
		if running_same_dir > 0:
			if running_same_dir == len(flips):
				if traffic_dir[-1] == LaneDir.FORWARD:
					lanes.append(LaneType.SLOW)
					lanes[0] = LaneType.NO_MARKING
				else:
					lanes.append(LaneType.NO_MARKING)
			else:
				lanes.append(LaneType.SLOW)
		else:
			lanes.append(LaneType.TWO_WAY)
	else:
		push_warning("Unable to auto generate roads, using unmarked lanes")
		for i in range(len(traffic_dir)):
			if i == 0:
				lanes.append(LaneType.SINGLE_LINE)
			elif i == len(traffic_dir) - 1:
				lanes.append(LaneType.SINGLE_LINE)
			else:
				lanes.append(LaneType.NO_MARKING)
func get_fwd_lane_count() -> int:
	var td = traffic_dir
	var fwd_lane_count = 0
	for i in range(len(td) - 1, -1, -1):
		if td[i] == LaneDir.FORWARD:
			fwd_lane_count += 1
		if td[i] == LaneDir.REVERSE:
			break
	return fwd_lane_count
func get_rev_lane_count() -> int:
	var td = traffic_dir
	var rev_lane_count = 0
	for i in range(0, len(td)):
		if td[i] == LaneDir.REVERSE:
			rev_lane_count += 1
		if td[i] == LaneDir.FORWARD:
			break
	return rev_lane_count
func update_traffic_dir(traffic_update):
	var fwd_lane_count = get_fwd_lane_count()
	var rev_lane_count = get_rev_lane_count()
	var lane_count = fwd_lane_count + rev_lane_count
	match traffic_update:
		TrafficUpdate.ADD_FORWARD:
			traffic_dir.append(LaneDir.FORWARD)
		TrafficUpdate.ADD_REVERSE:
			traffic_dir.push_front(LaneDir.REVERSE)
		TrafficUpdate.REM_FORWARD:
			if lane_count > 1 and fwd_lane_count > 0:
				traffic_dir.pop_back()
		TrafficUpdate.REM_REVERSE:
			if lane_count > 1 and rev_lane_count > 0:
				traffic_dir.pop_front()
		TrafficUpdate.MOVE_DIVIDER_LEFT:
			pass
		TrafficUpdate.MOVE_DIVIDER_RIGHT:
			pass
	if not is_instance_valid(container):
		return
	emit_transform()
func copy_settings_from(ref_road_point: RoadPoint, copy_transform: bool = true) -> void:
	var tmp_auto_lane = ref_road_point.auto_lanes
	auto_lanes = false
	lanes = ref_road_point.lanes.duplicate(true)
	traffic_dir = ref_road_point.traffic_dir.duplicate(true)
	auto_lanes = tmp_auto_lane
	lane_width = ref_road_point.lane_width
	shoulder_width_l = ref_road_point.shoulder_width_l
	shoulder_width_r = ref_road_point.shoulder_width_r
	gutter_profile.x = ref_road_point.gutter_profile.x
	gutter_profile.y = ref_road_point.gutter_profile.y
	create_geo = ref_road_point.create_geo
	_last_update_ms = ref_road_point._last_update_ms
	alignment = ref_road_point.alignment
	underside_thickness = ref_road_point.underside_thickness
	flatten_terrain = ref_road_point.flatten_terrain
	if copy_transform:
		prior_mag = ref_road_point.prior_mag
		next_mag = ref_road_point.next_mag
		global_transform = ref_road_point.global_transform
func is_road_point_selected(editor_selection) -> bool:
	var selected:= false
	var sel_nodes = editor_selection.get_selected_nodes()
	if sel_nodes.size() == 1:
		if sel_nodes[0] == self:
			selected = true
	return selected
static func increment_name(name: String) -> String:
	var new_name = name
	if not new_name[-1].is_valid_int():
		new_name += "001"
	return new_name
func add_road_point(new_road_point: RoadPoint, direction):
	container.add_child(new_road_point, true)
	new_road_point.copy_settings_from(self)
	var basis_z = new_road_point.transform.basis.z
	new_road_point.name = increment_name(name)
	new_road_point.set_owner(get_tree().get_edited_scene_root())
	new_road_point.prior_mag = lane_width * len(lanes)
	new_road_point.next_mag = lane_width * len(lanes)
	var refresh = container._auto_refresh
	container._auto_refresh = false
	match direction:
		PointInit.NEXT:
			new_road_point.transform.origin += SEG_DIST_MULT * lane_width * basis_z
			new_road_point.prior_pt_init = new_road_point.get_path_to(self)
			next_pt_init = get_path_to(new_road_point)
		PointInit.PRIOR:
			new_road_point.transform.origin -= SEG_DIST_MULT * lane_width * basis_z
			new_road_point.next_pt_init = new_road_point.get_path_to(self)
			prior_pt_init = get_path_to(new_road_point)
	container._auto_refresh = refresh
	if not container._auto_refresh:
		container._needs_refresh = true
func connect_roadpoint(this_direction: int, target_rp: Node, target_direction: int) -> bool:
	if not target_rp.has_method("is_road_point"):
		push_error("Second input must be a valid RoadPoint")
		return false
	if self.container != target_rp.container:
		push_error("Wrong function: Connecting roadpoints from different RoadContainers should use connect_container")
		return false
	var local_path = get_path_to(target_rp)
	var target_path = target_rp.get_path_to(self)
	var refresh = container._auto_refresh
	container._auto_refresh = false
	self._is_internal_updating = true
	target_rp._is_internal_updating = true
	match target_direction:
		PointInit.NEXT:
			if target_rp.next_pt_init:
				push_error("The connecting RP's next point is already set %s:%s" % [target_rp.name, target_rp.next_pt_init])
				return false
		PointInit.PRIOR:
			if target_rp.prior_pt_init:
				push_error("The connecting RP's prior point is already set: %s:%s" % [target_rp.name, target_rp.prior_pt_init])
				return false
	match this_direction:
		PointInit.NEXT:
			if self.next_pt_init:
				push_error("This RP's next point is already set: %s:%s" % [self.name, self.next_pt_init])
				return false
			self.next_pt_init = local_path
		PointInit.PRIOR:
			if self.prior_pt_init:
				push_error("This RP's prior point is already set: %s:%s" % [self.name, self.prior_pt_init])
				return false
			self.prior_pt_init = local_path
	match target_direction:
		PointInit.NEXT:
			target_rp.next_pt_init = target_path
		PointInit.PRIOR:
			target_rp.prior_pt_init = target_path
	container._auto_refresh = refresh
	if not container._auto_refresh:
		container._needs_refresh = true
	self._is_internal_updating = false
	target_rp._is_internal_updating = false
	target_rp.container.on_point_update(target_rp, false)
	container.update_edges()
	return true
func disconnect_roadpoint(this_direction: int, target_direction: int) -> bool:
	var disconnect_from: Node
	var seg: RoadSegment
	match this_direction:
		PointInit.NEXT:
			if not self.next_pt_init:
				push_error("Failed to disconnect, not already connected to target RoadPoint in the Next direction")
				return false
			disconnect_from = get_node_or_null(next_pt_init)
			if not is_instance_valid(disconnect_from):
				push_warning("Invalid prior connection, need to clear %s's next_pt_init" % self.name)
				return false
			seg = self.next_seg
		PointInit.PRIOR:
			if not self.prior_pt_init:
				push_error("Failed to disconnect, not already connected to target RoadPoint in the Prior direction")
				return false
			disconnect_from = get_node_or_null(prior_pt_init)
			if not is_instance_valid(disconnect_from):
				push_warning("Invalid prior connection, need to clear %s's prior_pt_init" % self.name)
				return false
			seg = self.prior_seg
	if self.container != disconnect_from.container:
		push_warning("Wrong function: Disconnecting roadpoints from different RoadContainers, should use disconnect_container")
		return false
	self._is_internal_updating = true
	match this_direction:
		PointInit.NEXT:
			self.next_pt_init = ^""
			self.next_seg = null
		PointInit.PRIOR:
			self.prior_pt_init = ^""
			self.prior_seg = null
	self._is_internal_updating = false
	disconnect_from._is_internal_updating = true
	match target_direction:
		PointInit.NEXT:
			disconnect_from.next_pt_init = ^""
			disconnect_from.next_seg = null
		PointInit.PRIOR:
			disconnect_from.prior_pt_init = ^""
			disconnect_from.prior_seg = null
	disconnect_from._is_internal_updating = false
	self.container.remove_segment(seg)
	self.validate_junctions()
	disconnect_from.validate_junctions()
	container.update_edges()
	return true
func connect_container(this_direction: int, target_rp: RoadPoint, target_direction: int) -> bool:
	if not target_rp.has_method("is_road_point"):
		push_error("Second input must be a valid RoadPoint")
		return false
	if self.container == target_rp.container:
		push_error("Wrong function: Connecting roadpoints from same RoadContainers, should use connect_roadpoint")
		return false
	var target_ct = target_rp.container
	var this_idx = -1
	var target_idx = -1
	for idx in range(len(container.edge_rp_locals)):
		var _rp_local = container.edge_rp_locals[idx]
		var _rp_localdir = container.edge_rp_local_dirs[idx]
		if container.get_node_or_null(_rp_local) == self and _rp_localdir == this_direction:
			this_idx = idx
			break
	for idx in range(len(target_ct.edge_rp_locals)):
		var _rp_local = target_ct.edge_rp_locals[idx]
		var _rp_localdir = target_ct.edge_rp_local_dirs[idx]
		if target_ct.get_node_or_null(_rp_local) == target_rp and _rp_localdir == target_direction:
			target_idx = idx
			break
	if this_idx < 0:
		push_error("Local RP not at edge of RoadContainer: %s" % self.name)
		return false
	elif target_idx < 0:
		push_error("Target RP not at edge of RoadContainer: %s" %target_rp.name)
		return false
	container.edge_containers[this_idx] = container.get_path_to(target_ct)
	container.edge_rp_targets[this_idx] = target_ct.get_path_to(target_rp)
	container.edge_rp_target_dirs[this_idx] = target_direction
	target_ct.edge_containers[target_idx] = target_ct.get_path_to(container)
	target_ct.edge_rp_targets[target_idx] = container.get_path_to(self)
	target_ct.edge_rp_target_dirs[target_idx] = this_direction
	var same_origin = self.global_transform.origin == target_rp.global_transform.origin
	var same_basis = self.global_transform.basis.z == target_rp.global_transform.basis.z
	var same_basis_rev = self.global_transform.basis.z * -1 == target_rp.global_transform.basis.z
	if not same_origin or not (same_basis or same_basis_rev):
		if is_instance_valid(container) and container._drag_init_transform:
			pass
		else:
			push_warning("Newly connected RoadPoints don't have the same position/orientation")
	emit_transform()
	target_rp.emit_transform()
	return true
func disconnect_container(this_direction: int, target_direction: int) -> bool:
	var this_idx = -1
	var target_idx = -1
	for idx in range(len(container.edge_rp_locals)):
		var _rp_local = container.edge_rp_locals[idx]
		var _rp_localdir = container.edge_rp_local_dirs[idx]
		if container.get_node_or_null(_rp_local) == self and _rp_localdir == this_direction:
			this_idx = idx
			break
	if this_idx < 0:
		push_error("RoadPoint not found to be an edge RoadPoint for its container, cannot disconnect")
		return false
	var target_ct_path = container.edge_containers[this_idx]
	var target_pt_path = container.edge_rp_targets[this_idx]
	var target_ct
	var target_pt
	if not target_ct_path:
		push_error("Failed to disconnect container, empty path to target container")
		return false
	elif not target_pt_path:
		push_error("Failed to disconnect container, empty path to target point")
		return false
	else:
		target_ct = container.get_node_or_null(target_ct_path)
		target_pt = target_ct.get_node_or_null(target_pt_path)
		if not is_instance_valid(target_ct):
			push_error("Invalid target path %s on %s, can't disconnect" % [target_ct_path, container.name])
			return false
		if not is_instance_valid(target_pt):
			push_error("Invalid point %s on %s, can't disconnect" % [target_pt_path, container.name])
			return false
		for idx in range(len(target_ct.edge_rp_locals)):
			var _rp_local = target_ct.edge_rp_locals[idx]
			var _rp_localdir = target_ct.edge_rp_local_dirs[idx]
			if _rp_local == target_pt_path and _rp_localdir == target_direction:
				target_idx = idx
				break
	container.edge_containers[this_idx] = ^""
	container.edge_rp_targets[this_idx] = ^""
	container.edge_rp_target_dirs[this_idx] = -1
	if not target_ct:
		pass
	elif this_idx < 0:
		push_error("Target RoadContainer did not indicate being connected to this RoadPoint/container")
		return false
	else:
		target_ct.edge_containers[target_idx] = ^""
		target_ct.edge_rp_targets[target_idx] = ^""
		target_ct.edge_rp_target_dirs[target_idx] = -1
		if target_pt and is_instance_valid(target_pt):
			target_pt.emit_transform()
	emit_transform()
	return true
func set_internal_updating(state: bool) -> void:
	self._is_internal_updating = state
	container._auto_refresh = not state
func validate_junctions():
	var prior_point: RoadPoint
	var next_point: RoadPoint
	var _tmp_ref
	if not prior_pt_init.is_empty():
		_tmp_ref = get_node_or_null(prior_pt_init)
		if is_instance_valid(_tmp_ref) and _tmp_ref.has_method("is_road_point"):
			prior_point = _tmp_ref
	if not next_pt_init.is_empty():
		_tmp_ref = get_node_or_null(next_pt_init)
		if is_instance_valid(_tmp_ref) and _tmp_ref.has_method("is_road_point"):
			next_point = get_node_or_null(next_pt_init)
	if is_instance_valid(prior_point):
		if not _is_junction_valid(prior_point):
			prior_pt_init = ^""
	if is_instance_valid(next_point):
		if not _is_junction_valid(next_point):
			next_pt_init = ^""
func _is_junction_valid(point: RoadPoint) -> bool:
	var prior_point: RoadGraphNode = get_node_or_null(point.prior_pt_init)
	var next_point: RoadGraphNode = get_node_or_null(point.next_pt_init)
	if is_instance_valid(prior_point):
		if prior_point == self:
			return true
	if is_instance_valid(next_point):
		if next_point == self:
			return true
	return false
func _autofix_noncyclic_references(old_point_path: NodePath, new_point_path: NodePath, for_prior: bool) -> void:
	if _is_internal_updating:
		return
	var init_refresh = container._auto_refresh
	var point: RoadPoint
	var is_clearing: bool
	if old_point_path.is_empty() and new_point_path.is_empty():
		return
	elif old_point_path == new_point_path:
		return
	if not new_point_path.is_empty():
		is_clearing = false
		var connection = get_node_or_null(new_point_path)
		if not connection:
			return
		elif connection.has_method("is_road_container"):
			return
		elif connection.has_method("is_road_intersection"):
			return
		else:
			point = connection
	else:
		is_clearing = true
		var connection = get_node_or_null(old_point_path)
		if not connection:
			return
		elif connection.has_method("is_road_container"):
			return
		elif connection.has_method("is_road_intersection"):
			return
		point = connection
	if not is_instance_valid(point):
		push_warning("Instance not valid on point for cyclic check")
		return
	container._auto_refresh = false
	self._is_internal_updating = true
	if is_clearing:
		var seg
		if for_prior:
			point.next_pt_init = ^""
			seg = self.prior_seg
		else:
			point.prior_pt_init = ^""
			seg = self.next_seg
		container.remove_segment(seg)
	elif for_prior and not point.next_pt_init.is_empty():
		point.next_pt_init = point.get_path_to(self)
	elif not for_prior and point.prior_pt_init.is_empty():
		point.prior_pt_init = point.get_path_to(self)
	else:
		if container and is_instance_valid(container) and container.debug:
			print_debug("Cannot auto-fix cyclic reference")
	container._dirty = true
	container._auto_refresh = init_refresh
	container._dirty = false
	self._is_internal_updating = false
	container.update_edges()
func get_thickness():
	if underside_thickness != -1:
		return underside_thickness
	if is_instance_valid(container) and container.underside_thickness != -1.0:
		return container.underside_thickness
	if is_instance_valid(container.get_manager()) and container.get_manager().underside_thickness != -1.0:
		return container.get_manager().underside_thickness
	return -1.0
func get_width_without_shoulders():
	var total_width = lane_width * len(lanes)
	return total_width
func get_width_with_shoulders():
	var total_width = get_width_without_shoulders() + shoulder_width_l + shoulder_width_r
	return total_width
