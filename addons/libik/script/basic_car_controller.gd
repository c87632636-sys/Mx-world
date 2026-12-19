extends RigidBody3D
@export var engine_force: float = 35.0
@export var max_speed: float = 25.0
@export var steering_torque: float = 8.0
@export var lateral_grip: float = 6.0
@export var vertical_speed: float = 8.0
@export var rotation_speed: float = 1.5
var frozen: bool = false
@export_category ("Crush Bones")
@export var front_crush_bone_container: Node3D
@export var rear_crush_bone_container: Node3D
@export var left_crush_bone_container: Node3D
@export var right_crush_bone_container: Node3D
@export var top_crush_bone_container: Node3D
@export var bottom_crush_bone_container: Node3D
var original_positions_front: Dictionary[Node3D, Vector3]
var original_positions_rear: Dictionary[Node3D, Vector3]
var original_positions_left: Dictionary[Node3D, Vector3]
var original_positions_right: Dictionary[Node3D, Vector3]
var original_positions_top: Dictionary[Node3D, Vector3]
var original_positions_bottom: Dictionary[Node3D, Vector3]
@export_category ("Deformation Settings")
@export var deform_radius: float = 1
@export var deform_strength: float = 0.5
@export var front_impact_deform_thresh = -0.5
@export var passenger_impact_deform_thresh = -0.5
@export var top_impact_deform_thresh = -0.5
func _ready() -> void:
	for point: Node3D in front_crush_bone_container.get_children():
		original_positions_front[point] = point.position
	for point: Node3D in rear_crush_bone_container.get_children():
		original_positions_rear[point] = point.position
	for point: Node3D in left_crush_bone_container.get_children():
		original_positions_left[point] = point.position
	for point: Node3D in right_crush_bone_container.get_children():
		original_positions_right[point] = point.position
	for point: Node3D in top_crush_bone_container.get_children():
		original_positions_top[point] = point.position
	for point: Node3D in bottom_crush_bone_container.get_children():
		original_positions_bottom[point] = point.position
var current_vel: float
var prev_vel: float
func _physics_process(delta: float) -> void:
	if Input.is_key_pressed(KEY_CTRL):
		if not frozen:
			enter_freeze_mode()
	else:
		if frozen:
			exit_freeze_mode()
	if frozen:
		var move: Vector3 = Vector3.ZERO
		if Input.is_key_pressed(KEY_U):
			move.y += vertical_speed * delta
		if Input.is_key_pressed(KEY_J):
			move.y -= vertical_speed * delta
		global_position += move
		var pitch_input: float = 0.0
		if Input.is_key_pressed(KEY_I):
			pitch_input += 1.0
		if Input.is_key_pressed(KEY_O):
			pitch_input -= 1.0
		if pitch_input != 0.0:
			rotate_object_local(Vector3.RIGHT, pitch_input * rotation_speed * delta)
		var roll_input: float = 0.0
		if Input.is_key_pressed(KEY_K):
			roll_input += 1.0
		if Input.is_key_pressed(KEY_L):
			roll_input -= 1.0
		if roll_input != 0.0:
			rotate_object_local(Vector3.BACK, roll_input * rotation_speed * delta)
		return
	current_vel = linear_velocity.length()
	var throttle: float = Input.get_axis("ui_down", "ui_up")
	var steer: float = Input.get_axis("ui_right", "ui_left")
	var forward: Vector3 = global_transform.basis.z
	var right: Vector3 = global_transform.basis.x
	var forward_speed: float = linear_velocity.dot(forward)
	var lateral_speed: float = linear_velocity.dot(right)
	if linear_velocity.normalized().dot(forward) < -0.5:
		steer *= -1.0
	if abs(forward_speed) < max_speed or sign(throttle) != sign(forward_speed):
		apply_central_force(forward * throttle * engine_force)
	if abs(forward_speed) > 0.5:
		apply_torque(Vector3.UP * steer * steering_torque)
	var grip_force: Vector3 = -right * lateral_speed * lateral_grip
	if contact_count > 0:
		apply_central_force(grip_force)
	await get_tree().physics_frame
	prev_vel = current_vel
func enter_freeze_mode() -> void:
	frozen = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	freeze = true
func exit_freeze_mode() -> void:
	frozen = false
	freeze = false
var contact_count: int
func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	contact_count = state.get_contact_count()
	if contact_count <= 0: return
	var hit_pos: Vector3 = state.get_contact_local_position(0)
	var hit_normal: Vector3 = state.get_contact_local_normal(0).normalized()
	var global_hit_pos: Vector3 = global_transform * hit_pos
	var long_dot_contribution: float = global_basis.z.dot(-hit_normal)
	var latereal_dot_contribution: float = global_basis.x.dot(-hit_normal)
	var vertical_dot_contribution: float = global_basis.y.dot(-hit_normal)
	if long_dot_contribution >= front_impact_deform_thresh:
		apply_deformation(original_positions_front.keys(), global_hit_pos, hit_normal)
		if contact_count > 0:
			print("front impact")
	if long_dot_contribution < -front_impact_deform_thresh:
		apply_deformation(original_positions_rear.keys(), global_hit_pos, hit_normal)
		if contact_count > 0:
			print("rear impact")
	if latereal_dot_contribution >= latereal_dot_contribution:
		apply_deformation(original_positions_right.keys(), global_hit_pos, hit_normal)
		if contact_count > 0:
			print("passenger side impact")
	if latereal_dot_contribution < -latereal_dot_contribution:
		apply_deformation(original_positions_left.keys(), global_hit_pos, hit_normal)
		if contact_count > 0:
			print("driver side impact")
	if vertical_dot_contribution < top_impact_deform_thresh:
		apply_deformation(original_positions_bottom.keys(), global_hit_pos, hit_normal)
		if contact_count > 0:
			print("bottom side impact")
	if vertical_dot_contribution >= -front_impact_deform_thresh:
		apply_deformation(original_positions_top.keys(), global_hit_pos, hit_normal)
		if contact_count > 0:
			print("top side impact")
func apply_deformation(deform_bones: Array[Node3D], hit_pos: Vector3, hit_normal: Vector3) -> void:
	if deform_bones.is_empty(): return
	for point: Node3D in deform_bones:
		if not point is Node3D: continue
		var point_global: Vector3 = point.global_position
		var dist: float = (hit_pos - point_global).length_squared()
		var falloff: float = exp(-dist / deform_radius)
		var push: Vector3 = hit_normal * deform_strength * falloff * abs(current_vel - prev_vel)
		point.global_position += push
