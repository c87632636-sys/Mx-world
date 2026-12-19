extends Node3D
class_name DriverRagdollMaster
@export var auto_initialize_simulation: bool
@export var child_bones: Array[PhysicalBone3D]
@onready var physical_bone_simulator_3d: PhysicalBoneSimulator3D = $TOTAL_DRIVER_RAGDOLL/ragdoll_skeleton/Skeleton3D/PhysicalBoneSimulator3D
var OG_parent: Node3D
var OG_position: Vector3
var OG_basis: Basis
func _ready() -> void:
	OG_parent = get_parent_node_3d()
	OG_position = position
	OG_basis = basis
	call_deferred("initialize_ragdoll")
func initialize_ragdoll() -> void:
	visibility_changed.connect(reset_ragdoll)
	if auto_initialize_simulation:
		physical_bone_simulator_3d.call_deferred("physical_bones_start_simulation")
func apply_velocity_to_bones(_vel: Vector3, _ang_vel: Vector3 = Vector3.ZERO, _impulse: Vector3 = Vector3.ZERO) -> void:
	for bone: PhysicalBone3D in child_bones:
		bone.linear_velocity = _vel
		bone.angular_velocity = _ang_vel
		bone.apply_central_impulse(_impulse)
func reset_ragdoll() -> void:
	if visible:
		position = OG_position
		basis = OG_basis
		reparent(get_tree().current_scene)
		physical_bone_simulator_3d.call_deferred("physical_bones_start_simulation")
	else:
		reparent(OG_parent)
		position = OG_position
		basis = OG_basis
		for bone: PhysicalBone3D in child_bones:
			bone.linear_velocity = Vector3.ZERO
			bone.angular_velocity = Vector3.ZERO
		physical_bone_simulator_3d.physical_bones_stop_simulation()
