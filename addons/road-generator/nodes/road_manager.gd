@tool
@icon ("res://addons/road-generator/resources/road_manager.png")
class_name RoadManager
extends Node3D
signal on_road_updated(updated_segments: Array[Node3D])
signal on_container_transformed(updated_segments: RoadContainer)
const RoadSegment = preload("res://addons/road-generator/nodes/road_segment.gd")
const RoadMaterial = preload("res://addons/road-generator/resources/road_texture.material")
@export_group ("Road Generation")
@export
var material_resource: Material = RoadMaterial:
	set(value):
		material_resource = value
		if auto_refresh:
			rebuild_all_containers(true)
@export
var material_underside: Material:
	set(value):
		material_underside = value
		rebuild_all_containers()
@export
var density: float = RoadSegment.DEFAULT_DENSITY:
	set(value):
		density = value
		if auto_refresh:
			rebuild_all_containers(true)
@export var underside_thickness: float = -1.0:
	set(value):
		underside_thickness = value
		rebuild_all_containers()
@export_group ("Collision")
@export
var physics_material: PhysicsMaterial:
	set(value):
		physics_material = value
		if auto_refresh:
			rebuild_all_containers(true)
@export
var collider_group_name:= "":
	set(value):
		collider_group_name = value
		if auto_refresh:
			rebuild_all_containers(true)
@export
var collider_meta_name:= "":
	set(value):
		collider_meta_name = value
		if auto_refresh:
			rebuild_all_containers(true)
@export_flags_3d_physics var collision_layer: int = 1:
	set(value):
		collision_layer = value
		if auto_refresh:
			rebuild_all_containers(true)
@export_flags_3d_physics var collision_mask: int = 1:
	set(value):
		collision_mask = value
		if auto_refresh:
			rebuild_all_containers(true)
@export_group ("Lanes and AI")
@export
var ai_lane_group:= "road_lanes":
	set(value):
		ai_lane_group = value
		if auto_refresh:
			rebuild_all_containers(true)
@export_group ("Editor settings")
@export
var auto_refresh: bool = true: set = _ui_refresh_set
var _skip_warn_found_rc_child:= false
func _ready():
	_ui_refresh_set(auto_refresh)
	rebuild_all_containers(true)
func _enter_tree() -> void:
	pass
func _exit_tree() -> void:
	pass
func _get_configuration_warnings() -> PackedStringArray:
	if _skip_warn_found_rc_child:
		return []
	var any_containers:= false
	for ch in get_children():
		if ch.has_method("is_road_container"):
			any_containers = true
			break
	if any_containers:
		return []
	else:
		return ["No RoadContainer children. Start creating a road by activating the + mode and clicking in the 3D view"]
func is_road_manager() -> bool:
	return true
func get_containers() -> Array[RoadContainer]:
	var res: Array[RoadContainer] = []
	for ch in get_children():
		if ch is RoadContainer:
			res.append(ch)
		else:
			for subch in ch.get_children():
				if subch is RoadContainer:
					res.append(subch)
	return res
func rebuild_all_containers(clear_existing:= false) -> void:
	for ch in get_containers():
		ch.rebuild_segments(clear_existing)
func rebuild_all_containers_deferred() -> void:
	for ch in get_containers():
		ch._dirty = true
		ch._dirty_rebuild_deferred()
func on_container_update(updated_segments: Array) -> void:
	on_road_updated.emit(updated_segments)
func _ui_refresh_set(value: bool) -> void:
	if value:
		call_deferred("rebuild_all_containers")
	auto_refresh = value
	for ch in get_containers():
		ch._auto_refresh = value
