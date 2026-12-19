@icon ("res://addons/road-generator/resources/road_lane_agent.png")
class_name RoadLaneAgent
extends Node
signal on_lane_changed(old_lane)
enum MoveDir
{FORWARD = 1, STOP = 0, BACKWARD = -1}
enum LaneChangeDir
{RIGHT = 1, CURRENT = 0, LEFT = -1}
@export var road_manager_path: NodePath
@export var auto_register: bool = true
@export var visualize_lane: bool = false
var actor: Node3D
var road_manager: RoadManager
var current_lane: RoadLane
var _did_make_lane_visible:= false
const DEBUG_OUT: bool = false
func _ready() -> void:
	var res = assign_actor()
	assert(res == OK)
	res = assign_manager()
	assert(res == OK)
	if DEBUG_OUT:
		print("Finished setup for road lane agent with: ", road_manager, " and ", current_lane)
func assign_lane(new_lane: RoadLane) -> void:
	if not is_instance_valid(new_lane):
		push_warning("Attempted moving to invalid lane via %s" % self)
		return
	if auto_register:
		new_lane.register_vehicle(actor)
	if not new_lane.draw_in_game and visualize_lane:
		new_lane.draw_in_game = true
		_did_make_lane_visible = true
	var _initial_lane = unassign_lane()
	current_lane = new_lane
	emit_signal("on_lane_changed", _initial_lane)
func unassign_lane() -> RoadLane:
	var prev_lane: RoadLane = null
	if is_instance_valid(current_lane) and current_lane is RoadLane:
		current_lane.unregister_vehicle(actor)
		if current_lane.draw_in_game and _did_make_lane_visible:
			current_lane.draw_in_game = false
		prev_lane = current_lane
		current_lane = null
	return prev_lane
func assign_actor() -> int:
	var par = get_parent()
	if not par is Node3D:
		push_error("RoadLaneAgent should be a child of a spatial")
		return FAILED
	actor = par
	return OK
func assign_manager() -> int:
	var _target_manager: Node
	if road_manager_path:
		_target_manager = get_node_or_null(road_manager_path)
		if not is_instance_valid(_target_manager):
			push_error("road_manager_path is invalid")
			return FAILED
		elif not _target_manager is RoadManager:
			push_error("road_manager_path is invalid")
			return FAILED
		road_manager = _target_manager
		return OK
	var _last_par = get_parent()
	while true:
		if _last_par == null:
			break
		if _last_par.get_path() == ^"/root":
			break
		if _last_par.has_method("is_road_manager"):
			_target_manager = _last_par
			break
		_last_par = _last_par.get_parent()
	if is_instance_valid(_target_manager) and _target_manager is RoadManager:
		road_manager = _target_manager
		return OK
	else:
		push_error("Could not find road manager parent for %s" % self)
		return FAILED
func get_closest_path_point(path: Path3D, pos: Vector3) -> Vector3:
	var interp_point = path.curve.get_closest_point(path.to_local(pos))
	return path.to_global(interp_point)
func assign_nearest_lane() -> int:
	var res = find_nearest_lane()
	if is_instance_valid(res) and res is RoadLane:
		assign_lane(res)
		if DEBUG_OUT:
			print("Assigned nearest lane: ", current_lane)
		return OK
	else:
		return FAILED
func find_nearest_lane(pos = null, distance: float = 50.0) -> RoadLane:
	if not is_instance_valid(actor) or not is_instance_valid(road_manager):
		return null
	if pos == null:
		pos = actor.global_transform.origin
	var closest_lane = null
	var closest_dist = distance
	var all_lanes: Array = []
	var groups_checked: Array = []
	var containers:= road_manager.get_containers() as Array
	if not road_manager.ai_lane_group in groups_checked:
		var new_lanes = get_tree().get_nodes_in_group(road_manager.ai_lane_group)
		all_lanes.append_array(new_lanes)
		groups_checked.append(road_manager.ai_lane_group)
	for _cont in containers:
		if _cont.ai_lane_group in groups_checked:
			continue
		var new_lanes = get_tree().get_nodes_in_group(_cont.ai_lane_group)
		all_lanes.append_array(new_lanes)
		groups_checked.append(_cont.ai_lane_group)
	for lane in all_lanes:
		if not lane is RoadLane or not is_instance_valid(lane):
			push_warning("Non RoadLane in lanes list (%s)" %lane)
			continue
		var this_lane_closest = get_closest_path_point(lane, pos)
		var this_lane_dist = pos.distance_to(this_lane_closest)
		if this_lane_dist < closest_dist:
			closest_lane = lane
			closest_dist = this_lane_dist
	return closest_lane
func move_along_lane(move_distance: float) -> Vector3:
	return _move_along_lane(move_distance, true)
func test_move_along_lane(move_distance: float) -> Vector3:
	return _move_along_lane(move_distance, false)
func _move_along_lane(move_distance: float, update_lane: bool = true) -> Vector3:
	if not is_instance_valid(current_lane):
		current_lane = null
	var pos = actor.global_transform.origin
	var lane_pos: Vector3 = get_closest_path_point(current_lane, pos)
	var init_offset: float = current_lane.curve.get_closest_offset(current_lane.to_local(lane_pos))
	var check_next_offset: float = init_offset + move_distance
	var _update_lane = current_lane
	var lane_length = current_lane.curve.get_baked_length()
	var distance_left = 0
	if check_next_offset > lane_length:
		while check_next_offset > lane_length:
			var check_lane = _update_lane.get_node_or_null(_update_lane.lane_next)
			if !is_instance_valid(check_lane):
				distance_left = check_next_offset - lane_length
				check_next_offset = lane_length
				break
			check_next_offset -= lane_length
			_update_lane = check_lane
			lane_length = _update_lane.curve.get_baked_length()
	else:
		while check_next_offset < 0:
			var check_lane = _update_lane.get_node_or_null(_update_lane.lane_prior)
			if !is_instance_valid(check_lane):
				distance_left = check_next_offset - init_offset
				check_next_offset = 0
				break
			init_offset = 0
			_update_lane = check_lane
			check_next_offset += _update_lane.curve.get_baked_length()
	if update_lane && _update_lane != current_lane:
		assign_lane(_update_lane)
	var ref_local = _update_lane.curve.sample_baked(check_next_offset)
	var new_point: Vector3 = _update_lane.to_global(ref_local)
	if update_lane && distance_left != 0:
		_update_lane = find_nearest_lane(pos - actor.global_transform.basis.z * sign(move_distance), 1)
		if is_instance_valid(_update_lane) && _update_lane != current_lane:
			assign_lane(_update_lane)
	return new_point
func change_lane(direction: int) -> int:
	if !direction:
		return OK
	var _new_lane = current_lane
	var dec = sign(direction)
	while direction != 0:
		var _new_lane_path = _new_lane.lane_right if direction > 0 else _new_lane.lane_left
		if not _new_lane_path:
			return FAILED
		_new_lane = _new_lane.get_node_or_null(_new_lane_path)
		if not is_instance_valid(_new_lane):
			push_error("Invalid target lane change nodepath")
			return FAILED
		elif not _new_lane is RoadLane:
			push_error("Target to change lane to is not a RoadLane")
			return FAILED
		direction -= dec
	assign_lane(_new_lane)
	return OK
func close_to_lane_end(proximity: float, move_dir: MoveDir) -> bool:
	if !is_instance_valid(current_lane) || proximity == 0 || move_dir == MoveDir.STOP:
		return false
	var link_test = current_lane.lane_next if move_dir == MoveDir.FORWARD else current_lane.lane_prior
	if link_test:
		return false
	var pos = actor.global_transform.origin
	var lane_pos: Vector3 = get_closest_path_point(current_lane, pos)
	var offset: float = current_lane.curve.get_closest_offset(current_lane.to_local(lane_pos))
	var lane_len = current_lane.curve.get_baked_length()
	var dist: float
	if move_dir == MoveDir.FORWARD:
		dist = current_lane.curve.get_baked_length() - offset
	else:
		assert(move_dir == MoveDir.BACKWARD)
		dist = offset
	return dist < proximity
func find_continued_lane(lane_change_dir: LaneChangeDir, move_dir: MoveDir) -> int:
	assert(move_dir != MoveDir.STOP && (lane_change_dir == LaneChangeDir.LEFT || lane_change_dir == LaneChangeDir.RIGHT))
	var _new_lane = current_lane
	var count: int = 0
	while true:
		var _new_lane_path = _new_lane.lane_right if lane_change_dir == LaneChangeDir.RIGHT else _new_lane.lane_left
		_new_lane = _new_lane.get_node_or_null(_new_lane_path)
		if !_new_lane:
			return 0
		count += lane_change_dir
		var link_test = _new_lane.lane_next if move_dir == MoveDir.FORWARD else _new_lane.lane_prior
		if link_test:
			return count
	return 0
func cars_in_lane(lane_change_dir: LaneChangeDir) -> int:
	if !is_instance_valid(current_lane):
		return -1
	if lane_change_dir == LaneChangeDir.CURRENT:
		return len(current_lane.get_vehicles())
	var _lane_path = current_lane.lane_right if lane_change_dir == LaneChangeDir.RIGHT else current_lane.lane_left
	var _lane: RoadLane = current_lane.get_node_or_null(_lane_path)
	if !_lane:
		return -1;
	return len(_lane.get_vehicles())
