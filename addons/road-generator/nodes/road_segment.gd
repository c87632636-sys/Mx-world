extends Node3D
signal seg_ready(road_segment)
enum NearFar {NEAR, FAR}
enum LeftRight {LEFT, RIGHT}
const SegGeo:= preload("res://addons/road-generator/procgen/segment_geo.gd")
const LOWPOLY_FACTOR = 3.0
const RAD_NINETY_DEG = PI / 2
const EDGE_R_NAME = "edge_R"
const EDGE_F_NAME = "edge_F"
const EDGE_C_NAME = "edge_C"
const DEFAULT_DENSITY:= 4.0
const uv_mul = [7, 0, 1, 2, 3, 4, 5, 6, 7, 7]
@export var start_init: NodePath: get = _init_start_get, set = _init_start_set
@export var end_init: NodePath: get = _init_end_get, set = _init_end_set
var start_point: RoadPoint
var end_point: RoadPoint
var curve: Curve3D
var road_mesh: MeshInstance3D
var material: Material
var material_underside: Material
var density:= DEFAULT_DENSITY
var container: RoadContainer
var is_dirty:= true
var low_poly:= false
var smooth_amount:= -2.0
var _matched_lanes: Array = []
var _start_flip: bool = false
var _end_flip: bool = false
var _start_flip_mult: int = 1
var _end_flip_mult: int = 1
func _init(_container):
	if not _container:
		push_error("Invalid container assigned")
		return
	container = _container
	curve = Curve3D.new()
func _ready():
	do_roadmesh_creation()
	if container.debug_scene_visible and is_instance_valid(road_mesh):
		road_mesh.owner = container.get_owner()
func _enter_tree() -> void:
	pass
func _exit_tree() -> void:
	pass
func is_road_segment() -> bool:
	return true
func _is_mesh_generated() -> bool:
	if not is_instance_valid(road_mesh):
		return false
	if not road_mesh.mesh:
		return false
	var ref = road_mesh.mesh.get_faces()
	return len(ref) > 0
func _should_add_mesh() -> bool:
	var should_add_mesh = true
	var par = get_parent()
	if not is_instance_valid(par) or not par is RoadPoint:
		return should_add_mesh
	if par.create_geo == false:
		should_add_mesh = false
	if container.create_geo == false:
		should_add_mesh = false
	return should_add_mesh
func do_roadmesh_creation():
	var do_create:= _should_add_mesh()
	if do_create:
		_add_road_mesh()
	else:
		_remove_road_mesh()
func _add_road_mesh() -> void:
	if is_instance_valid(road_mesh):
		return
	road_mesh = MeshInstance3D.new()
	add_child(road_mesh)
	road_mesh.name = "road_mesh"
	road_mesh.layers = container.render_layers
	if container.debug_scene_visible and is_instance_valid(road_mesh):
		road_mesh.owner = container.get_owner()
func _remove_road_mesh():
	if road_mesh == null:
		return
	road_mesh.queue_free()
func get_id() -> String:
	name = get_id_for_points(start_point, end_point)
	return name
static func get_id_for_points(_start: RoadPoint, _end: RoadPoint) -> String:
	var id: String
	if _start and _end:
		var start_id = _start.get_instance_id()
		var end_id = _end.get_instance_id()
		if start_id < end_id:
			id = "%s-%s" % [start_id, end_id]
		else:
			id = "%s-%s" % [end_id, start_id]
	elif _start:
		id = "%s-x" %_start.get_instance_id()
	elif _end:
		id = "x-%s" %_end.get_instance_id()
	else:
		id = "x-x"
	return id
func _init_start_set(value):
	start_init = value
	is_dirty = true
func _init_start_get():
	return start_init
func _init_end_set(value):
	end_init = value
	is_dirty = true
func _init_end_get():
	return end_init
func check_rebuild() -> bool:
	if is_queued_for_deletion():
		return false
	if not is_instance_valid(container):
		return false
	if not is_instance_valid(start_point) or not is_instance_valid(end_point):
		return false
	if _start_flip:
		start_point.prior_seg = self
		_start_flip_mult = -1
	else:
		start_point.next_seg = self
		_start_flip_mult = 1
	if _end_flip:
		end_point.next_seg = self
		_end_flip_mult = -1
	else:
		end_point.prior_seg = self
		_end_flip_mult = 1
	_matched_lanes = _match_lanes()
	if not start_point or not is_instance_valid(start_point) or not start_point.visible:
		push_warning("Undirtied as node unready: start_point %s" %start_point)
		is_dirty = false
	if not end_point or not is_instance_valid(end_point) or not end_point.visible:
		push_warning("Undirtied as node unready: end_point %s" %end_point)
		is_dirty = false
	if is_dirty:
		_rebuild()
		is_dirty = false
		return true
	return false
func generate_edge_curves():
	if not is_instance_valid(container):
		return
	if not is_instance_valid(start_point) or not is_instance_valid(end_point):
		return
	if not container.create_edge_curves:
		clear_edge_curves()
		return
	if _matched_lanes == []:
		_matched_lanes = self._match_lanes()
	if len(_matched_lanes) == 0:
		return
	var _par = get_parent()
	var start_offset_R
	var start_offset_F
	var end_offset_R
	var end_offset_F
	if start_point.alignment == RoadPoint.Alignment.GEOMETRIC:
		var start_half_width: float = len(start_point.lanes) * start_point.lane_width * 0.5
		start_offset_R = start_half_width
		start_offset_F = start_half_width
	else:
		assert(start_point.alignment == RoadPoint.Alignment.DIVIDER)
		start_offset_R = start_point.get_rev_lane_count() * start_point.lane_width
		start_offset_F = start_point.get_fwd_lane_count() * start_point.lane_width
	if end_point.alignment == RoadPoint.Alignment.GEOMETRIC:
		var end_half_width: float = len(end_point.lanes) * end_point.lane_width * 0.5
		end_offset_R = end_half_width
		end_offset_F = end_half_width
	else:
		assert(end_point.alignment == RoadPoint.Alignment.DIVIDER)
		end_offset_R = end_point.get_rev_lane_count() * end_point.lane_width
		end_offset_F = end_point.get_fwd_lane_count() * end_point.lane_width
	var edge_R: Path3D = _par.get_node_or_null(EDGE_R_NAME)
	var edge_F: Path3D = _par.get_node_or_null(EDGE_F_NAME)
	var extra_offset: float = 0.0
	start_offset_R += start_point.shoulder_width_l + start_point.gutter_profile[0] + extra_offset
	start_offset_F += start_point.shoulder_width_r + start_point.gutter_profile[0] + extra_offset
	end_offset_R += end_point.shoulder_width_l + end_point.gutter_profile[0] + extra_offset
	end_offset_F += end_point.shoulder_width_r + end_point.gutter_profile[0] + extra_offset
	if edge_R == null or not is_instance_valid(edge_R):
		edge_R = Path3D.new()
		edge_R.name = EDGE_R_NAME
		_par.add_child(edge_R)
		edge_R.owner = _par.owner
		edge_R.set_meta("_edit_lock_", true)
	edge_R.curve = Curve3D.new()
	offset_curve(self, edge_R, -start_offset_R, -end_offset_R, start_point, end_point, false)
	if edge_F == null or not is_instance_valid(edge_F):
		edge_F = Path3D.new()
		edge_F.name = EDGE_F_NAME
		_par.add_child(edge_F)
		edge_F.owner = _par.owner
		edge_F.set_meta("_edit_lock_", true)
	edge_F.curve = Curve3D.new()
	offset_curve(self, edge_F, start_offset_F, end_offset_F, start_point, end_point, false)
	var edge_C: Path3D = _par.get_node_or_null(EDGE_C_NAME)
	var start_offset_C: float = 0
	var end_offset_C: float = 0
	if edge_C == null or not is_instance_valid(edge_C):
		edge_C = Path3D.new()
		edge_C.name = EDGE_C_NAME
		_par.add_child(edge_C)
		edge_C.owner = _par.owner
		edge_C.set_meta("_edit_lock_", true)
	edge_C.curve = Curve3D.new()
	offset_curve(self, edge_C, start_offset_C, end_offset_C, start_point, end_point, false)
func generate_lane_segments(_debug: bool = false) -> bool:
	if not is_instance_valid(container):
		return false
	if not is_instance_valid(start_point) or not is_instance_valid(end_point):
		return false
	if _matched_lanes == []:
		_matched_lanes = self._match_lanes()
	if len(_matched_lanes) == 0:
		return false
	var start_lane_offset
	var end_lane_offset
	if start_point.alignment == RoadPoint.Alignment.DIVIDER:
		start_lane_offset = start_point.get_rev_lane_count()
	else:
		assert(start_point.alignment == RoadPoint.Alignment.GEOMETRIC)
		start_lane_offset = len(start_point.lanes) / 2.0
	var manager: RoadManager = container.get_manager()
	if end_point.alignment == RoadPoint.Alignment.DIVIDER:
		end_lane_offset = end_point.get_rev_lane_count()
	else:
		assert(end_point.alignment == RoadPoint.Alignment.GEOMETRIC)
		end_lane_offset = len(end_point.lanes) / 2.0
	var start_offset = (start_lane_offset - 0.5) * start_point.lane_width
	var end_offset = (end_lane_offset - 0.5) * end_point.lane_width
	var lanes_added:= 0
	var last_ln = null
	var last_ln_reverse: bool
	var active_lanes = []
	var _par = get_parent()
	var lane_shift:= {"reverse": 0, "forward": 0}
	var _tmppar = _par.get_children()
	for this_match in _matched_lanes:
		var ln_name = "p%s_n%s" % [this_match[2], this_match[3]]
		var ln_type: int = this_match[0]
		var ln_dir: int = this_match[1]
		var ln_child = null
		ln_child = _par.get_node_or_null(ln_name)
		if not is_instance_valid(ln_child) or not ln_child is RoadLane:
			ln_child = RoadLane.new()
			_par.add_child(ln_child)
			if container.debug_scene_visible:
				ln_child.owner = container.get_owner()
			if container.ai_lane_group != "":
				ln_child.add_to_group(container.ai_lane_group)
			elif is_instance_valid(manager) and manager.ai_lane_group != "":
				ln_child.add_to_group(manager.ai_lane_group)
			ln_child.set_meta("_edit_lock_", true)
			ln_child.auto_free_vehicles = container.auto_free_vehicles
		else:
			ln_child.curve.clear_points()
		var new_ln: RoadLane = ln_child
		active_lanes.append(new_ln)
		new_ln.lane_prior_tag = this_match[2]
		new_ln.lane_next_tag = this_match[3]
		new_ln.name = ln_name
		var tmp = get_transition_offset(ln_type, ln_dir, lane_shift)
		var start_shift: float = tmp[0]
		var end_shift: float = tmp[1]
		var in_offset = lanes_added * start_point.lane_width - start_offset + start_shift
		var out_offset = lanes_added * end_point.lane_width - end_offset + end_shift
		var new_ln_reverse = true if ln_dir != RoadPoint.LaneDir.REVERSE else false
		if ln_type == RoadPoint.LaneType.TRANSITION_ADD || ln_type == RoadPoint.LaneType.TRANSITION_REM:
			new_ln.transition = true
		offset_curve(self, new_ln, in_offset, out_offset, start_point, end_point, new_ln_reverse)
		if low_poly:
			new_ln.draw_in_editor = false
		else:
			new_ln.draw_in_editor = container.draw_lanes_editor
		new_ln.draw_in_game = container.draw_lanes_game
		new_ln.refresh_geom = true
		new_ln.rebuild_geom()
		if not last_ln == null and last_ln_reverse == new_ln_reverse:
			if ln_dir == RoadPoint.LaneDir.FORWARD:
				last_ln.lane_right = last_ln.get_path_to(new_ln)
				new_ln.lane_left = new_ln.get_path_to(last_ln)
			else:
				last_ln.lane_left = last_ln.get_path_to(new_ln)
				new_ln.lane_right = new_ln.get_path_to(last_ln)
		lanes_added += 1
		last_ln = new_ln
		last_ln_reverse = new_ln_reverse
	clear_lane_segments(active_lanes)
	return lanes_added > 0
func offset_curve(road_seg: Node3D, road_lane: Path3D, in_offset: float, out_offset: float, start_point: Node3D, end_point: Node3D, reverse: bool) -> void:
	var src: Curve3D = road_seg.curve
	var dst: Curve3D = Curve3D.new()
	var a_transform:= road_lane.global_transform.inverse() * start_point.global_transform
	var d_transform:= road_lane.global_transform.inverse() * end_point.global_transform
	var a_gbasis:= a_transform.basis
	var d_gbasis:= d_transform.basis
	var in_pos:= a_transform.origin + (a_gbasis.x * in_offset * _start_flip_mult)
	var out_pos:= d_transform.origin + (d_gbasis.x * out_offset * _end_flip_mult)
	var pt_a:= src.get_point_position(0)
	var pt_b:= src.get_point_position(0) + src.get_point_out(0)
	var pt_c:= src.get_point_position(1) + src.get_point_in(1)
	var pt_d:= src.get_point_position(1)
	var pt_e:= a_transform.origin + (a_gbasis.x * in_offset)
	var pt_i:= pt_b + (a_gbasis.x * in_offset)
	var pt_h:= d_transform.origin + (d_gbasis.x * out_offset)
	var pt_j:= pt_c + (d_gbasis.x * out_offset)
	var vec_ab:= pt_b - pt_a
	var vec_bc:= pt_c - pt_b
	var vec_cd:= pt_d - pt_c
	var angle_q:= -vec_ab.signed_angle_to(vec_bc, a_gbasis.y) * 0.5
	var angle_s:= vec_cd.signed_angle_to(vec_bc, d_gbasis.y) * 0.5
	var offset_q:= tan(angle_q) * in_offset
	var offset_s:= tan(angle_s) * out_offset
	var pt_f:= a_gbasis.z * (vec_ab.length() + offset_q)
	var pt_g:= -d_gbasis.z * (vec_cd.length() + offset_s)
	var margin:= 0.1745329
	var in_pt_in:= pt_a
	var in_pt_out: Vector3
	var out_pt_in: Vector3
	var out_pt_out:= pt_d
	in_pos = pt_e
	out_pos = pt_h
	if abs(angle_q) > RAD_NINETY_DEG - margin and abs(angle_q) < RAD_NINETY_DEG + margin:
		in_pt_out = pt_b
	else:
		in_pt_out = pt_f
	if abs(angle_s) > RAD_NINETY_DEG - margin and abs(angle_s) < RAD_NINETY_DEG + margin:
		out_pt_in = pt_c
	else:
		out_pt_in = pt_g
	var start_pt_trans: Transform3D
	var end_pt_trans: Transform3D
	var start_ang: float
	var end_ang: float
	if reverse:
		dst.add_point(out_pos, out_pt_out, out_pt_in)
		dst.add_point(in_pos, in_pt_out, in_pt_in)
		start_pt_trans = dst.sample_baked_with_rotation(0)
		end_pt_trans = dst.sample_baked_with_rotation(dst.get_baked_length())
		end_ang = start_pt_trans.basis.y.angle_to(d_gbasis.y)
		start_ang = end_pt_trans.basis.y.angle_to(a_gbasis.y)
		var tilt_dir: float = 1.0 if start_pt_trans.basis.x.dot(a_gbasis.y) > 0 else -1.0
		dst.set_point_tilt(1, start_ang * tilt_dir)
		tilt_dir = 1.0 if end_pt_trans.basis.x.dot(d_gbasis.y) > 0 else -1.0
		dst.set_point_tilt(0, end_ang * tilt_dir)
	else:
		dst.add_point(in_pos, in_pt_in, in_pt_out)
		dst.add_point(out_pos, out_pt_in, out_pt_out)
		start_pt_trans = dst.sample_baked_with_rotation(0)
		end_pt_trans = dst.sample_baked_with_rotation(dst.get_baked_length())
		start_ang = start_pt_trans.basis.y.angle_to(a_gbasis.y)
		end_ang = end_pt_trans.basis.y.angle_to(d_gbasis.y)
		var tilt_dir: float = 1.0 if start_pt_trans.basis.x.dot(a_gbasis.y) > 0 else -1.0
		dst.set_point_tilt(0, start_ang * tilt_dir)
		tilt_dir = 1.0 if end_pt_trans.basis.x.dot(d_gbasis.y) > 0 else -1.0
		dst.set_point_tilt(1, end_ang * tilt_dir)
	road_lane.curve = dst
func get_transition_offset(ln_type: int, ln_dir: int, lane_shift: Dictionary) -> Array:
	var start_shift: float = 0
	var end_shift: float = 0
	start_shift = min(lane_shift.reverse, 0)
	end_shift = -max(lane_shift.reverse, 0)
	if ln_dir == RoadPoint.LaneDir.FORWARD:
		if ln_type == RoadPoint.LaneType.TRANSITION_ADD:
			assert(lane_shift.forward <= 0)
			lane_shift.forward -= 1
			start_shift += lane_shift.forward
		if ln_type == RoadPoint.LaneType.TRANSITION_REM:
			assert(lane_shift.forward >= 0)
			lane_shift.forward += 1
			end_shift -= lane_shift.forward
	elif ln_dir == RoadPoint.LaneDir.REVERSE:
		if ln_type == RoadPoint.LaneType.TRANSITION_ADD:
			assert(lane_shift.reverse <= 0)
			start_shift = lane_shift.reverse
			lane_shift.reverse -= 1
		elif ln_type == RoadPoint.LaneType.TRANSITION_REM:
			assert(lane_shift.reverse >= 0)
			end_shift = -lane_shift.reverse
			lane_shift.reverse += 1
	start_shift *= start_point.lane_width
	end_shift *= end_point.lane_width
	return [start_shift, end_shift]
func get_lanes() -> Array:
	var lanes = []
	var _par = get_parent()
	for ch in _par.get_children():
		if not is_instance_valid(ch):
			continue
		elif not ch is RoadLane:
			continue
		lanes.append(ch)
	return lanes
func clear_lane_segments(ignore_list: Array = []) -> void:
	for l: RoadLane in self.get_lanes():
		if l in ignore_list:
			return
		var ln: RoadLane = l.get_node_or_null(l.lane_next)
		if ln && ln.lane_prior == ln.get_path_to(l):
			ln.lane_prior = NodePath("")
		var lp: RoadLane = l.get_node_or_null(l.lane_prior)
		if lp && lp.lane_next == lp.get_path_to(l):
			lp.lane_next = NodePath("")
		l.queue_free()
func clear_edge_curves():
	var _par = get_parent()
	for ch in _par.get_children():
		if ch is Path3D and ch.name in [EDGE_R_NAME, EDGE_F_NAME, EDGE_C_NAME]:
			for gch in ch.get_children():
				ch.remove_child(gch)
				gch.queue_free()
			_par.remove_child(ch)
			ch.queue_free()
func hide_edge_curves(hide_edge: bool = false):
	var _par = get_parent()
	for ch in _par.get_children():
		if ch is Path3D and (ch.name == "edge_R" or ch.name == "edge_F"):
			ch.visible = not hide_edge
func update_lane_visibility():
	for lane in get_lanes():
		lane.draw_in_editor = container.draw_lanes_editor
		lane.draw_in_game = container.draw_lanes_game
func _rebuild():
	if is_queued_for_deletion():
		return
	get_id()
	density = container.effective_density()
	var tr = get_parent().transform
	transform = tr.inverse()
	global_transform.origin = (start_point.global_transform.origin + start_point.global_transform.origin) / 2.0
	_update_curve()
	_build_geo()
	if container.create_edge_curves:
		generate_edge_curves()
	else:
		clear_edge_curves()
	if container.generate_ai_lanes:
		generate_lane_segments()
	else:
		clear_lane_segments()
func _update_curve():
	curve.clear_points()
	curve.bake_interval = density
	var start_mag = start_point.next_mag if _start_flip == false else start_point.prior_mag
	_set_curve_point(curve, start_point, start_mag, _start_flip_mult)
	var end_mag = end_point.prior_mag if _end_flip == false else end_point.next_mag
	_set_curve_point(curve, end_point, end_mag, _end_flip_mult)
	if container.debug_scene_visible:
		var found_path = false
		var path_node: Path3D
		for ch in self.get_children():
			if not ch is Path3D:
				continue
			found_path = true
			path_node = ch
			break
		if not found_path:
			path_node = Path3D.new()
			self.add_child(path_node)
			path_node.owner = container.get_owner()
			path_node.name = "RoadSeg primary curve"
		path_node.curve = curve
func _set_curve_point(_curve: Curve3D, rp: RoadPoint, mag_val: float, flip_fac: int) -> void:
	var pos_g = rp.global_transform.origin
	var pos = to_local(pos_g)
	var handle_in = rp.global_transform.basis.z * -mag_val * flip_fac
	var handle_out = rp.global_transform.basis.z * mag_val * flip_fac
	var handle_in_l = to_local(handle_in + pos_g)
	var handle_out_l = to_local(handle_out + pos_g)
	_curve.add_point(pos, handle_in_l - pos, handle_out_l - pos)
func _normal_for_offset(curve: Curve3D, sample_position: float) -> Vector3:
	return _normal_for_offset_eased(curve, sample_position)
func _normal_for_offset_legacy(curve: Curve3D, sample_position: float) -> Vector3:
	var loop_point: Transform3D
	var _smooth_amount:= -1.5
	var interp_amount: float = ease(sample_position, _smooth_amount)
	loop_point.basis = start_point.global_transform.basis
	loop_point.basis = loop_point.interpolate_with(end_point.global_transform.basis, interp_amount).basis
	return loop_point.basis.x
func _normal_for_offset_eased(curve: Curve3D, sample_position: float) -> Vector3:
	var offset_amount = 0.002
	var start_offset: float
	var end_offset: float
	if sample_position <= 0.0 + offset_amount:
		return start_point.transform.basis.x * _start_flip_mult
	elif sample_position >= 1.0 - offset_amount * 0.5:
		return end_point.transform.basis.x * _end_flip_mult
	else:
		start_offset = sample_position - offset_amount * 0.5
		end_offset = sample_position + offset_amount * 0.5
	var pt1: Vector3 = curve.sample_baked(start_offset * curve.get_baked_length())
	var pt2: Vector3 = curve.sample_baked(end_offset * curve.get_baked_length())
	var tangent_l: Vector3 = pt2 - pt1
	var start_up = start_point.transform.basis.y
	var end_up = end_point.transform.basis.y
	var sample_eased = ease(sample_position, smooth_amount)
	var up_vec_l: Vector3 = lerp(start_up.normalized(), end_up.normalized(), sample_eased)
	var normal_l = up_vec_l.cross(tangent_l)
	return normal_l.normalized()
func _top_side_normal_for_offset_eased(curve: Curve3D, sample_position: float) -> Vector3:
	var offset_amount = 0.002
	var start_offset: float
	var end_offset: float
	if sample_position <= 0.0 + offset_amount:
		return start_point.transform.basis.y
	elif sample_position >= 1.0 - offset_amount * 0.5:
		return end_point.transform.basis.y
	else:
		start_offset = sample_position - offset_amount * 0.5
		end_offset = sample_position + offset_amount * 0.5
	var pt1: Vector3 = curve.sample_baked(start_offset * curve.get_baked_length())
	var pt2: Vector3 = curve.sample_baked(end_offset * curve.get_baked_length())
	var tangent_l: Vector3 = pt2 - pt1
	var start_up = start_point.transform.basis.y
	var end_up = end_point.transform.basis.y
	var up_vec_l: Vector3 = lerp(start_up.normalized(), end_up.normalized(), sample_position)
	var curve_plane: Plane = Plane(tangent_l)
	var up_vec_projected: Vector3 = curve_plane.project(up_vec_l)
	return up_vec_l.normalized()
func _build_geo():
	if not is_instance_valid(road_mesh):
		return
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lane_count:= len(_matched_lanes)
	if lane_count == 0:
		road_mesh.mesh = st.commit()
		return
	var clength = curve.get_baked_length()
	var loops: int
	if low_poly:
		loops = int(max(floor(clength / density / LOWPOLY_FACTOR), 1.0))
	else:
		loops = int(max(floor(clength / density), 1.0))
	var lane_uvs_length:= []
	for ln in range(lane_count):
		lane_uvs_length.append(0)
	var min_road_width: float = min(start_point.lane_width, end_point.lane_width)
	var single_uv_height: float = min_road_width * 4.0
	var target_uv_tiles: int = int(clength / single_uv_height)
	var per_loop_uv_size: float = float(target_uv_tiles) / float(loops)
	var uv_width:= 0.125
	var loops_info: Array[GeoLoopInfo] = []
	for loop in range(loops):
		loops_info.append(GeoLoopInfo.create(self, st, loop, loops, _matched_lanes, lane_count, clength, lane_uvs_length, per_loop_uv_size, uv_width))
	for loop_info in loops_info:
		loop_info.insert_geo_loop()
	st.index()
	if material:
		st.set_material(material)
	st.generate_normals()
	road_mesh.mesh = st.commit()
	road_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var underside_generated: bool = false
	for loop_info in loops_info:
		var result: bool = loop_info.insert_underside_geo_loop()
		if result:
			underside_generated = true
	if underside_generated:
		st.index()
		if material_underside:
			st.set_material(material_underside)
		st.generate_normals()
		st.commit(road_mesh.mesh)
		road_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	container._create_collisions(road_mesh)
class GeoLoopInfo:
	var segment: Node3D
	var st: SurfaceTool
	var loop: int
	var loops: int
	var lanes: Array
	var lane_count: int
	var clength: float
	var lane_uvs_length: Array
	var per_loop_uv_size: float
	var uv_width: float
	var offset: Array[float]
	var point: Array[RoadPoint]
	var lane_offset: Array
	var nf_loop: Array
	var nf_basis: Array
	var nf_width: Array
	var add_width: Array
	var rem_width: Array
	var nf_top: Array
	var nf_thickness: Array
	var has_thickness: bool
	var width_offset: Array
	var gutr_x: Array
	var gutr_y: Array
	var w_shoulder: Array
	static func create(segment: Node3D, st: SurfaceTool, loop: int, loops: int, lanes: Array, lane_count: int, clength: float, lane_uvs_length: Array, per_loop_uv_size: float, uv_width: float) -> GeoLoopInfo:
		var info = GeoLoopInfo.new()
		info.segment = segment
		info.st = st
		info.loop = loop
		info.loops = loops
		info.lanes = lanes
		info.lane_count = lane_count
		info.clength = clength
		info.lane_uvs_length = lane_uvs_length
		info.per_loop_uv_size = per_loop_uv_size
		info.uv_width = uv_width
		info._generate_geo_loop_info()
		return info
	func _generate_geo_loop_info():
		assert(loop < loops)
		offset = [float(loop) / float(loops), float(loop + 1) / float(loops)]
		point = [segment.start_point, segment.end_point]
		lane_offset = []
		for nf in NearFar.values():
			lane_offset.append(len(point[nf].lanes) / 2.0)
		if segment.start_point.alignment == RoadPoint.Alignment.DIVIDER || segment.end_point.alignment == RoadPoint.Alignment.DIVIDER:
			var nf_reverse = [0, 0]
			for l in lanes:
				if l[1] == RoadPoint.LaneDir.REVERSE:
					if l[0] == RoadPoint.LaneType.TRANSITION_ADD:
						nf_reverse[NearFar.FAR] += 1
					elif l[0] == RoadPoint.LaneType.TRANSITION_REM:
						nf_reverse[NearFar.NEAR] += 1
					elif l[0] != RoadPoint.LaneType.SHOULDER:
						nf_reverse[NearFar.NEAR] += 1
						nf_reverse[NearFar.FAR] += 1
				else:
					assert(l[1] == RoadPoint.LaneDir.FORWARD)
			for nf in NearFar.values():
				if point[nf].alignment == RoadPoint.Alignment.DIVIDER:
					lane_offset[nf] = nf_reverse[nf]
		nf_loop = [null, null]
		nf_basis = [null, null]
		nf_width = [null, null]
		add_width = [null, null]
		rem_width = [null, null]
		nf_top = [null, null]
		nf_thickness = [1, 1]
		has_thickness = segment.start_point.get_thickness() >= 0 and segment.end_point.get_thickness() >= 0
		width_offset = [ [null, null], [null, null]]
		for nf in NearFar.values():
			var offset_ease = ease(offset[nf], segment.smooth_amount)
			nf_loop[nf] = segment.curve.sample_baked(offset[nf] * clength)
			nf_basis[nf] = segment._normal_for_offset(segment.curve, offset[nf])
			nf_top[nf] = segment._top_side_normal_for_offset_eased(segment.curve, offset[nf])
			nf_thickness[nf] = lerp(segment.start_point.get_thickness(), segment.end_point.get_thickness(), offset_ease)
			nf_width[nf] = lerp(segment.start_point.lane_width, segment.end_point.lane_width, offset_ease)
			add_width[nf] = lerp(0.0, segment.end_point.lane_width, offset_ease)
			rem_width[nf] = lerp(segment.start_point.lane_width, 0.0, offset_ease)
			width_offset[LeftRight.LEFT][nf] = lerp(lane_offset[NearFar.NEAR] * segment.start_point.lane_width, lane_offset[NearFar.FAR] * segment.end_point.lane_width, offset_ease)
			width_offset[LeftRight.RIGHT][nf] = -width_offset[LeftRight.LEFT][nf]
		gutr_x = [null, null]
		gutr_y = [null, null]
		w_shoulder = [ [null, null], [null, null]]
		for nf in NearFar.values():
			w_shoulder[LeftRight.LEFT][nf] = lerp(segment.start_point.shoulder_width_l, segment.end_point.shoulder_width_l, offset[nf])
			w_shoulder[LeftRight.RIGHT][nf] = lerp(segment.start_point.shoulder_width_r, segment.end_point.shoulder_width_r, offset[nf])
			gutr_x[nf] = lerp(segment.start_point.gutter_profile.x, segment.end_point.gutter_profile.x, offset[nf])
			gutr_y[nf] = lerp(segment.start_point.gutter_profile.y, segment.end_point.gutter_profile.y, offset[nf])
	func insert_geo_loop():
		for i in range(lane_count):
			var lane_offset_nf = [0, 0]
			var lane_width = [0, 0]
			for nf in NearFar.values():
				lane_offset_nf[nf] = width_offset[LeftRight.RIGHT][nf] * nf_basis[nf]
				if lanes[i][0] == RoadPoint.LaneType.TRANSITION_ADD:
					lane_width[nf] = add_width[nf]
				elif lanes[i][0] == RoadPoint.LaneType.TRANSITION_REM:
					lane_width[nf] = rem_width[nf]
				else:
					lane_width[nf] = nf_width[nf]
			var uv_l: float
			var uv_r: float
			assert(len(uv_mul) == len(RoadPoint.LaneType.values()))
			uv_l = uv_width * uv_mul[lanes[i][0]]
			uv_r = uv_l + uv_width
			if lanes[i][0] == RoadPoint.LaneType.TRANSITION_ADD || lanes[i][0] == RoadPoint.LaneType.TRANSITION_REM:
				uv_r -= 0.002
			var flipped = (lanes[i][0] == RoadPoint.LaneType.TWO_WAY || lanes[i][0] == RoadPoint.LaneType.ONE_WAY)
			if (lanes[i][1] == RoadPoint.LaneDir.REVERSE) != flipped:
				var tmp = uv_r
				uv_r = uv_l
				uv_l = tmp
			var uv_y = [lane_uvs_length[i], lane_uvs_length[i] + per_loop_uv_size]
			lane_uvs_length[i] = uv_y[NearFar.FAR]
			SegGeo.quad(st, SegGeo.uv_square(uv_l, uv_r, uv_y), SegGeo.pts_square(nf_loop, nf_basis, [ (width_offset[LeftRight.RIGHT][NearFar.FAR] + lane_width[NearFar.FAR]), width_offset[LeftRight.RIGHT][NearFar.FAR], width_offset[LeftRight.RIGHT][NearFar.NEAR], (width_offset[LeftRight.RIGHT][NearFar.NEAR] + lane_width[NearFar.NEAR])]))
			for nf in NearFar.values():
				width_offset[LeftRight.RIGHT][nf] += lane_width[nf]
		for lr in LeftRight.values():
			var dir = -1 if lr == 0 else 1
			var uv_y = [null, null]
			var lane_uvx_ix = dir
			if len(lane_uvs_length) == 1:
				lane_uvx_ix = 0
			uv_y = [lane_uvs_length[lane_uvx_ix], lane_uvs_length[lane_uvx_ix] + per_loop_uv_size]
			var pos_l = [dir, dir]
			var pos_r = [dir, dir]
			for nf in NearFar.values():
				var pos_gutter = width_offset[lr][nf] + w_shoulder[lr][nf]
				if lr == LeftRight.RIGHT:
					pos_l[nf] *= pos_gutter
					pos_r[nf] *= width_offset[lr][nf]
				else:
					pos_l[nf] *= width_offset[lr][nf]
					pos_r[nf] *= pos_gutter
			var uv_m = SegGeo.UV_MID_SHOULDER * uv_width
			SegGeo.quad(st, SegGeo.uv_square(uv_m, uv_width, uv_y) if lr == LeftRight.RIGHT else SegGeo.uv_square(uv_width, uv_m, uv_y), SegGeo.pts_square(nf_loop, nf_basis, [pos_l[NearFar.FAR], pos_r[NearFar.FAR], pos_r[NearFar.NEAR], pos_l[NearFar.NEAR]]))
			if lr == LeftRight.RIGHT:
				SegGeo.quad(st, SegGeo.uv_square(0, uv_m, uv_y), SegGeo.pts_square(nf_loop, nf_basis, [pos_l[NearFar.FAR] + gutr_x[NearFar.FAR] * dir, pos_l[NearFar.FAR], pos_l[NearFar.NEAR], pos_l[NearFar.NEAR] + gutr_x[NearFar.NEAR] * dir], [gutr_y[NearFar.FAR], 0, 0, gutr_y[NearFar.NEAR]], nf_top))
			else:
				SegGeo.quad(st, SegGeo.uv_square(uv_m, 0, uv_y), SegGeo.pts_square(nf_loop, nf_basis, [pos_r[NearFar.FAR], pos_r[NearFar.FAR] + gutr_x[NearFar.FAR] * dir, pos_r[NearFar.NEAR] + gutr_x[NearFar.NEAR] * dir, pos_r[NearFar.NEAR]], [0, gutr_y[NearFar.FAR], gutr_y[NearFar.NEAR], 0], nf_top))
	func insert_underside_geo_loop() -> bool:
		if not has_thickness:
			return false
		const min_thickness = 0.001
		for nf in NearFar.values():
			if nf_thickness[nf] <= 0:
				nf_thickness[nf] = min_thickness
		const UNDERSIDE_GUTTER_SMOOTHING_GROUP = 1
		var rwidth_start:= lerp(segment.start_point.lane_width, segment.start_point.lane_width, offset[NearFar.NEAR])
		var rwidth_end:= lerp(segment.start_point.lane_width, segment.start_point.lane_width, offset[NearFar.FAR])
		var uv_unit_width_start: float = width_offset[LeftRight.LEFT][NearFar.NEAR] + width_offset[LeftRight.RIGHT][NearFar.NEAR]
		var uv_unit_width_end: float = width_offset[LeftRight.LEFT][NearFar.FAR] + width_offset[LeftRight.RIGHT][NearFar.FAR]
		const UNIT_LANE_COUNT:= 4.0
		var ufac_mult_start = uv_unit_width_start / UNIT_LANE_COUNT / rwidth_start / 2.0
		var ufac_mult_end = uv_unit_width_end / UNIT_LANE_COUNT / rwidth_end / 2.0
		var uv_start_v: float = per_loop_uv_size * float(loop)
		var uv_end_v: float = per_loop_uv_size * float(loop + 1)
		var uvs_center = [Vector2(-ufac_mult_end, uv_end_v), Vector2(ufac_mult_end, uv_end_v), Vector2(ufac_mult_start, uv_start_v), Vector2(-ufac_mult_start, uv_start_v)]
		var sp: RoadPoint = point[0]
		var ep: RoadPoint = point[1]
		var gutter_start_len: float = Vector2(lerp(sp.gutter_profile.x, ep.gutter_profile.x, offset[NearFar.NEAR]), lerp(sp.gutter_profile.y + nf_thickness[NearFar.NEAR], ep.gutter_profile.y + nf_thickness[NearFar.FAR], offset[0])).length() / UNIT_LANE_COUNT / rwidth_start
		var gutter_end_len: float = Vector2(lerp(segment.start_point.gutter_profile.x, segment.end_point.gutter_profile.x, offset[NearFar.FAR]), lerp(sp.gutter_profile.y + nf_thickness[NearFar.NEAR], ep.gutter_profile.y + nf_thickness[NearFar.FAR], offset[1])).length() / UNIT_LANE_COUNT / rwidth_end
		var uvs_right = [Vector2(ufac_mult_end + gutter_end_len, uv_end_v), Vector2(ufac_mult_end, uv_end_v), Vector2(ufac_mult_start, uv_start_v), Vector2(ufac_mult_start + gutter_start_len, uv_start_v)]
		var uvs_left = [Vector2(ufac_mult_end, uv_end_v), Vector2(ufac_mult_end + gutter_end_len, uv_end_v), Vector2(ufac_mult_start + gutter_start_len, uv_start_v), Vector2(ufac_mult_start, uv_start_v)]
		SegGeo.inverse_quad(st, uvs_center, SegGeo.pts_square(nf_loop, nf_basis, [ (width_offset[LeftRight.RIGHT][NearFar.FAR] + w_shoulder[LeftRight.RIGHT][NearFar.FAR]), - (width_offset[LeftRight.LEFT][NearFar.FAR] + w_shoulder[LeftRight.LEFT][NearFar.FAR]), - (width_offset[LeftRight.LEFT][NearFar.NEAR] + w_shoulder[LeftRight.LEFT][NearFar.NEAR]), (width_offset[LeftRight.RIGHT][NearFar.NEAR] + w_shoulder[LeftRight.RIGHT][NearFar.NEAR])], [-nf_thickness[NearFar.FAR], -nf_thickness[NearFar.FAR], -nf_thickness[NearFar.NEAR], -nf_thickness[NearFar.NEAR]], nf_top))
		SegGeo.inverse_quad(st, uvs_left, SegGeo.pts_square(nf_loop, nf_basis, [- (width_offset[LeftRight.LEFT][NearFar.FAR] + w_shoulder[LeftRight.LEFT][NearFar.FAR]), - (width_offset[LeftRight.LEFT][NearFar.FAR] + w_shoulder[LeftRight.LEFT][NearFar.FAR] + gutr_x[NearFar.FAR]), - (width_offset[LeftRight.LEFT][NearFar.NEAR] + w_shoulder[LeftRight.LEFT][NearFar.NEAR] + gutr_x[NearFar.NEAR]), - (width_offset[LeftRight.LEFT][NearFar.NEAR] + w_shoulder[LeftRight.LEFT][NearFar.NEAR])], [-nf_thickness[NearFar.FAR], gutr_y[NearFar.FAR], gutr_y[NearFar.NEAR], -nf_thickness[NearFar.NEAR],], nf_top), UNDERSIDE_GUTTER_SMOOTHING_GROUP)
		SegGeo.inverse_quad(st, uvs_right, SegGeo.pts_square(nf_loop, nf_basis, [ (width_offset[LeftRight.RIGHT][NearFar.FAR] + w_shoulder[LeftRight.RIGHT][NearFar.FAR] + gutr_x[NearFar.FAR]), (width_offset[LeftRight.RIGHT][NearFar.FAR] + w_shoulder[LeftRight.RIGHT][NearFar.FAR]), (width_offset[LeftRight.RIGHT][NearFar.NEAR] + w_shoulder[LeftRight.RIGHT][NearFar.NEAR]), (width_offset[LeftRight.RIGHT][NearFar.NEAR] + w_shoulder[LeftRight.RIGHT][NearFar.NEAR] + gutr_x[NearFar.NEAR])], [gutr_y[NearFar.FAR], -nf_thickness[NearFar.FAR], -nf_thickness[NearFar.NEAR], gutr_y[NearFar.NEAR],], nf_top), UNDERSIDE_GUTTER_SMOOTHING_GROUP)
		return true
func _match_lanes() -> Array:
	if len(start_point.traffic_dir) == 0 or len(end_point.traffic_dir) == 0:
		return []
	var sp_traffic_dir: Array = start_point.traffic_dir
	var ep_traffic_dir: Array = end_point.traffic_dir
	var anyflip:= false
	if _start_flip:
		sp_traffic_dir = SegGeo._flip_traffic_dir(sp_traffic_dir)
		anyflip = true
	if _end_flip:
		ep_traffic_dir = SegGeo._flip_traffic_dir(ep_traffic_dir)
		anyflip = true
	if ( (sp_traffic_dir[0] == RoadPoint.LaneDir.REVERSE and ep_traffic_dir[0] == RoadPoint.LaneDir.FORWARD) or (sp_traffic_dir[0] == RoadPoint.LaneDir.FORWARD and ep_traffic_dir[0] == RoadPoint.LaneDir.REVERSE)):
		push_warning("Warning: Unable to match lanes on start_point %s (parent: %s)" % [start_point, start_point.get_parent()])
		return []
	var start_flip_data = SegGeo._get_lane_flip_data(sp_traffic_dir)
	var start_flip_offset = start_flip_data[0]
	var start_traffic_dir = start_flip_data[1]
	var end_flip_data = SegGeo._get_lane_flip_data(ep_traffic_dir)
	var end_flip_offset = end_flip_data[0]
	var end_traffic_dir = end_flip_data[1]
	if start_flip_offset == -1 or end_flip_offset == -1:
		return []
	if ( (start_traffic_dir == RoadPoint.LaneDir.REVERSE and end_traffic_dir == RoadPoint.LaneDir.BOTH) or (start_traffic_dir == RoadPoint.LaneDir.FORWARD and end_traffic_dir == RoadPoint.LaneDir.BOTH) or (start_traffic_dir == RoadPoint.LaneDir.BOTH and end_traffic_dir == RoadPoint.LaneDir.REVERSE) or (start_traffic_dir == RoadPoint.LaneDir.BOTH and end_traffic_dir == RoadPoint.LaneDir.FORWARD)):
		push_warning("Warning: Unable to match lanes on start_point %s (parent: %s)" % [start_point, start_point.get_parent()])
		return []
	var lanes: Array
	var range_to_check = max(len(sp_traffic_dir), len(ep_traffic_dir))
	if (start_traffic_dir == RoadPoint.LaneDir.FORWARD and end_traffic_dir == RoadPoint.LaneDir.FORWARD):
		var last_same_i = 0
		for i in range(range_to_check):
			if i < len(sp_traffic_dir) and i < len(ep_traffic_dir):
				var lni = -1 - i if _start_flip else i
				lanes.append( [start_point.lanes[lni], RoadPoint.LaneDir.FORWARD, "F%s" %i, "F%s" %i])
				last_same_i = i
			elif i > len(sp_traffic_dir) - 1:
				lanes.append( [RoadPoint.LaneType.TRANSITION_ADD, RoadPoint.LaneDir.FORWARD, "F%sa" %last_same_i, "F%s" %i])
			elif i > len(ep_traffic_dir) - 1:
				lanes.append( [RoadPoint.LaneType.TRANSITION_REM, RoadPoint.LaneDir.FORWARD, "F%s" %i, "F%sr" %last_same_i])
	elif (start_traffic_dir == RoadPoint.LaneDir.REVERSE and end_traffic_dir == RoadPoint.LaneDir.REVERSE):
		var last_same_i = 0
		for i in range(range_to_check):
			if i < len(sp_traffic_dir) and i < len(ep_traffic_dir):
				var lni = i if _start_flip else -1 - i
				lanes.push_front( [start_point.lanes[lni], RoadPoint.LaneDir.REVERSE, "R%s" %i, "R%s" %i])
				last_same_i = i
			elif i > len(ep_traffic_dir) - 1:
				lanes.push_front( [RoadPoint.LaneType.TRANSITION_REM, RoadPoint.LaneDir.REVERSE, "R%s" %i, "R%sr" %last_same_i])
			elif i > len(sp_traffic_dir) - 1:
				lanes.push_front( [RoadPoint.LaneType.TRANSITION_ADD, RoadPoint.LaneDir.REVERSE, "R%sa" %last_same_i, "R%s" %i])
	else:
		var start_end_offset_diff = start_flip_offset - end_flip_offset
		range_to_check = start_flip_offset - max(start_flip_offset, end_flip_offset) - 1
		var last_same_i = -1
		var curr_i = -1
		for i in range(start_flip_offset - 1, range_to_check, -1):
			curr_i += 1
			if i < 0:
				lanes.push_front( [RoadPoint.LaneType.TRANSITION_ADD, RoadPoint.LaneDir.REVERSE, "R%sa" %last_same_i, "R%s" %curr_i])
			elif i > -1 and i - start_end_offset_diff < 0:
				lanes.push_front( [RoadPoint.LaneType.TRANSITION_REM, RoadPoint.LaneDir.REVERSE, "R%s" %curr_i, "R%sr" %last_same_i])
			else:
				last_same_i += 1
				var lni = -1 - i if _start_flip else i
				lanes.push_front( [start_point.lanes[lni], RoadPoint.LaneDir.REVERSE, "R%s" %curr_i, "R%s" %curr_i])
		range_to_check = max(len(sp_traffic_dir), len(ep_traffic_dir) + start_end_offset_diff)
		last_same_i = 0
		for i in range(start_flip_offset, range_to_check):
			if i > len(sp_traffic_dir) - 1:
				lanes.append( [RoadPoint.LaneType.TRANSITION_ADD, RoadPoint.LaneDir.FORWARD, "F%sa" %last_same_i, "F%s" % (i - start_flip_offset)])
			elif i < len(sp_traffic_dir) and i - start_end_offset_diff > len(ep_traffic_dir) - 1:
				lanes.append( [RoadPoint.LaneType.TRANSITION_REM, RoadPoint.LaneDir.FORWARD, "F%s" % (i - start_flip_offset), "F%sr" %last_same_i])
			elif i < len(start_point.lanes):
				var lni = -1 - i if _start_flip else i
				lanes.append( [start_point.lanes[lni], RoadPoint.LaneDir.FORWARD, "F%s" % (i - start_flip_offset), "F%s" % (i - start_flip_offset)])
				last_same_i = (i - start_flip_offset)
	return lanes
