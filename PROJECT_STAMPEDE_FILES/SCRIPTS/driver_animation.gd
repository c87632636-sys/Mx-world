extends Node3D
class_name driverAnimation
const ANIMATION_LERP_DELTA: float = 3.0
@export var bypassCharacterSwitching: bool = false
@export var auto_switch_garage_idle_animations: bool
@export var driver_outfit_meshes: Array[MeshInstance3D]
@export var male_driver: Node3D
@export var fem_driver: Node3D
@export var anim_tree: AnimationTree
@export var trick_animation_names: Array[String]
@onready var animation_player: AnimationPlayer = $TOTAL_DRIVER_RIG/AnimationPlayer
@export var auto_initialize_simulation: bool
@export var child_bones: Array[PhysicalBone3D]
@onready var physical_bone_simulator_3d: PhysicalBoneSimulator3D = $TOTAL_DRIVER_RIG/driver_skeleton/Skeleton3D/PhysicalBoneSimulator3D
var OG_parent: Node3D
var OG_position: Vector3
var OG_basis: Basis
var male: bool
var currentOutfitMaterialReference: Material
var parentController: VehicleController
func _ready() -> void:
	male = GlobalVariables.current_driver_male
	call_deferred("setup_parent")
	visibility_changed.connect(handle_character_model_visibility_change)
	OG_parent = get_parent_node_3d()
	OG_position = position
	OG_basis = basis
	if !physical_bone_simulator_3d: return
	physical_bone_simulator_3d.influence = 0.0
	physical_bone_simulator_3d.physical_bones_stop_simulation()
	call_deferred("initialize_ragdoll")
func _apply_custom_outfit(target_outfit: Texture2D, enable_shadows: bool = true):
	if driver_outfit_meshes.size() <= 0:
		return
	currentOutfitMaterialReference = driver_outfit_meshes[0].mesh.surface_get_material(0).duplicate()
	if !currentOutfitMaterialReference is ShaderMaterial: return
	currentOutfitMaterialReference.set_shader_parameter("albedo_texture", target_outfit)
	for driver_body_mesh: MeshInstance3D in driver_outfit_meshes:
		driver_body_mesh.set_surface_override_material(0, currentOutfitMaterialReference)
		driver_body_mesh.set_instance_shader_parameter("dirtiness", 0.0)
		driver_body_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if enable_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func handle_character_model_visibility_change() -> void:
	if visible and parentController.character_model_disable_override:
		visible = false
func setup_parent() -> void:
	parentController = find_VC_ancestor(self)
	if parentController == null: return
	parentController.stunting_triggered.connect(play_random_stunt)
	parentController.switch_driver_gender.connect(switch_driver_gender)
	parentController.switch_driver_outfit.connect(_apply_custom_outfit)
	if !auto_switch_garage_idle_animations:
		anim_tree.advance_expression_base_node = parentController.get_path()
func switch_driver_gender(_male: bool) -> void:
	if bypassCharacterSwitching: return
	male = _male
	male_driver.visible = male
	fem_driver.visible = not male
var steer_move_delta: float
var airborne_leaning_map: Vector2
func play_random_stunt() -> void:
	if trick_animation_names.is_empty(): return
	var chosen_trick_str: int = (randi() %trick_animation_names.size())
	parentController.trick_name_performed.emit(trick_animation_names[chosen_trick_str])
	print("you performed a %s" %trick_animation_names[chosen_trick_str])
	if parentController.atv_enabled:
		anim_tree.set("parameters/ATV_ANIMATIONS/TRICKS_LIBRARY/TrickPicker/blend_position", chosen_trick_str as float)
	else:
		anim_tree.set("parameters/TRICKS_LIBRARY/TrickPicker/blend_position", chosen_trick_str as float)
func _process(delta: float) -> void:
	if parentController == null: return
	steer_move_delta = lerp(steer_move_delta, parentController.steering, delta * parentController.airborne_steer_column_rot_speed)
	var airborne_pitch: float = Input.get_axis("pitch_down", "pitch_up")
	airborne_leaning_map.x = steer_move_delta
	airborne_leaning_map.y = airborne_pitch
	anim_tree.set("parameters/leaning_airborne/blend_position", airborne_leaning_map)
	anim_tree.set("parameters/leaning_high_speed/blend_position", steer_move_delta)
	anim_tree.set("parameters/leaning_low_speed/blend_position", steer_move_delta)
	anim_tree.set("parameters/ATV_ANIMATIONS/leaning_airborne/blend_position", airborne_leaning_map)
	anim_tree.set("parameters/ATV_ANIMATIONS/leaning_low_speed/blend_position", steer_move_delta)
	anim_tree.set("parameters/ATV_ANIMATIONS/leaning_high_speed/blend_position", steer_move_delta)
	anim_tree.set("parameters/ATV_ANIMATIONS/reverse_steering/blend_position", steer_move_delta)
	anim_tree.set("parameters/cockpit_steer/blend_position", steer_move_delta)
	anim_tree.set("parameters/cockpit_steer_reverse/blend_position", steer_move_delta)
func find_VC_ancestor(node: Node) -> VehicleController:
	while node != null:
		if node is VehicleController:
			return node
		node = node.get_parent()
	return null
func initialize_ragdoll() -> void:
	if auto_initialize_simulation:
		physical_bone_simulator_3d.call_deferred("physical_bones_start_simulation")
func apply_velocity_to_bones(_vel: Vector3, _ang_vel: Vector3 = Vector3.ZERO, _impulse: Vector3 = Vector3.ZERO) -> void:
	for bone: PhysicalBone3D in child_bones:
		bone.linear_velocity = _vel
		bone.angular_velocity = _ang_vel
		bone.apply_central_impulse(_impulse)
func activate_ragdoll_mode() -> void:
	position = OG_position
	basis = OG_basis
	reparent(get_tree().current_scene)
	physical_bone_simulator_3d.call_deferred("physical_bones_start_simulation")
	physical_bone_simulator_3d.influence = 1.0
func reset_ragdoll() -> void:
	reparent(OG_parent)
	position = OG_position
	basis = OG_basis
	physical_bone_simulator_3d.influence = 0.0
	physical_bone_simulator_3d.physical_bones_stop_simulation()
