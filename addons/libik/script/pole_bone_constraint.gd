@tool
class_name PoleBoneConstraint extends GodotIKConstraint
@export var active: bool = true
@export var pole_direction: Vector3
@export var forward: bool = true
@export var backward: bool = true
var update_interval: int
var parent_transform: Node3D
func _ready() -> void:
	parent_transform = get_parent() as Node3D
var prev_result: PackedVector3Array
func apply(pos_parent_bone: Vector3, pos_bone: Vector3, pos_child_bone: Vector3, chain_dir: Dir) -> PackedVector3Array:
	var result: PackedVector3Array = [pos_parent_bone, pos_bone, pos_child_bone]
	if not active:
		return result
	if chain_dir == Dir.FORWARD and not forward:
		return result
	if chain_dir == Dir.BACKWARD and not backward:
		return result
	if not Engine.is_editor_hint():
		if GlobalVariables.currentActiveCamera:
			var dist_to_active_camera: float = (GlobalVariables.currentActiveCamera.global_position - parent_transform.global_position).length_squared()
			if dist_to_active_camera <= 81:
				update_interval = 2
			elif dist_to_active_camera >= 81 and dist_to_active_camera <= 900:
				update_interval = 8
			else:
				update_interval = 32
		else:
			update_interval = 1
		if Engine.get_physics_frames() %update_interval != 0:
			return prev_result
	var dir: Vector3 = (pos_child_bone - pos_parent_bone).normalized()
	var pole_direction_normalized: Vector3 = pole_direction.normalized()
	var pole_direction_projected: Vector3 = pole_direction_normalized - pole_direction_normalized.dot(dir) * dir
	if pole_direction_projected.length_squared() < 0.002:
		return result
	pole_direction_projected = pole_direction_projected.normalized()
	var mid_point: Vector3 = foot_of_the_perpendicular(pos_bone, pos_parent_bone, pos_child_bone)
	var mid_to_bone: Vector3 = pos_bone - mid_point
	var bone_length: float = mid_to_bone.length()
	result[1] = mid_point + pole_direction_projected * bone_length
	prev_result = result
	return result
func foot_of_the_perpendicular(point_tip: Vector3, point_line1: Vector3, point_line2: Vector3) -> Vector3:
	var bc: Vector3 = point_line2 - point_line1
	var t: float = (point_tip - point_line1).dot(bc) / bc.length_squared()
	return point_line1 + t * bc
