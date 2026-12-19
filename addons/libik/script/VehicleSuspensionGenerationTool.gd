@tool
extends Node
enum SuspensionType {INDEPENDENT, SOLID_AXLE}
@export var skeleton: Skeleton3D
@export var vehicleController: VehicleController
var wheelFL: WheelCollider
var wheelFR: WheelCollider
var wheelRL: WheelCollider
var wheelRR: WheelCollider
@export_enum ("Independent", "Solid Axle")
var FrontSuspensionType: int = SuspensionType.INDEPENDENT
@export_enum ("Independent", "Solid Axle")
var RearSuspensionType: int = SuspensionType.SOLID_AXLE
@export var pole_constraint_script_path: String = "res://addons/libik/script/pole_bone_constraint.gd"
@export var generate: bool = false:
	set(value):
		if value:
			generate = false
			call_deferred("_generate_suspension")
@export var generate_deformation_handles: bool = false:
	set(value):
		if value:
			call_deferred("_generate_deformation_handles")
			generate_deformation_handles = false
const FRONT_INDEPENDENT_STRUCTURE: Dictionary = {"uprighthandleF_L": ["tierodF_L", "lcahandleF_L", "wheelboneF_L"], "uprighthandleF_R": ["tierodF_R", "lcahandleF_R", "wheelboneF_R"], "shockbodyF_L": [], "shockbodyF_R": [], "springF_L": [], "springF_R": []}
const FRONT_SOLID_AXLE_STRUCTURE: Dictionary = {"uprightF_L": ["trailarmhandleF_L", "wheelboneF_L", "uppertrailingarmhandleF_L"], "uprightF_R": ["trailarmhandleF_R", "wheelboneF_R", "uppertrailingarmhandleF_R"], "axlebone_F": [], "shockbodyF_L": [], "shockbodyF_R": [], "springF_L": [], "springF_R": []}
const REAR_INDEPENDENT_STRUCTURE: Dictionary = {"uprighthandleR_L": ["lcahandleR_L", "wheelboneR_L", "tierodR_L"], "uprighthandleR_R": ["lcahandleR_R", "wheelboneR_R", "tierodR_R"], "shockbodyR_L": [], "shockbodyR_R": [], "springR_L": [], "springR_R": []}
const REAR_SOLID_AXLE_STRUCTURE: Dictionary = {"uprightR_L": ["trailarmhandleR_L", "wheelboneR_L", "uppertrailingarmhandleR_L"], "uprightR_R": ["trailarmhandleR_R", "wheelboneR_R", "uppertrailingarmhandleR_R"], "axlebone_R": [], "shockbodyR_L": [], "shockbodyR_R": [], "springR_L": [], "springR_R": [],}
const SHOCK_SHAFT_ATTACHMENTS: Array[String] = ["shockshaftF_L", "shockshaftF_R", "shockshaftR_L", "shockshaftR_R"]
func _generate_suspension() -> void:
	if not is_instance_valid(skeleton):
		push_error("Skeleton3D not assigned.")
		return
	if vehicleController == null:
		push_error("You must assign a VehicleCOntroller in the inspector!")
		return
	wheelFL = vehicleController.FL
	wheelFR = vehicleController.FR
	wheelRL = vehicleController.RL
	wheelRR = vehicleController.RR
	var existing_ik: Node = skeleton.get_node_or_null("GodotIK")
	if existing_ik:
		push_warning("GodotIK already exists. Generation aborted.")
		return
	call_deferred("_deferred_generate")
var shock_shaft_FL: Node3D
var shock_shaft_FR: Node3D
var shock_shaft_RL: Node3D
var shock_shaft_RR: Node3D
func create_container_node(_name: String, _parent: Node) -> Node3D:
	var container: Node3D = Node3D.new()
	container.name = _name
	_parent.add_child(container)
	container.owner = get_tree().edited_scene_root
	return container
func _generate_deformation_handles() -> void:
	var crush_bone_container: Node3D = create_container_node("DeformationBones", _godot_ik)
	var crush_bone_container_front: Node3D = create_container_node("DeformationBonesFront", crush_bone_container)
	var crush_bone_container_left: Node3D = create_container_node("DeformationBonesLeft", crush_bone_container)
	var crush_bone_container_right: Node3D = create_container_node("DeformationBonesRight", crush_bone_container)
	var crush_bone_container_rear: Node3D = create_container_node("DeformationBonesRear", crush_bone_container)
	var crush_bone_container_top: Node3D = create_container_node("DeformationBonesTop", crush_bone_container)
	var crush_bone_container_bottom: Node3D = create_container_node("DeformationBonesBottom", crush_bone_container)
	var hinge_bone_container: Node3D = create_container_node("HingeBones", _godot_ik)
	var hinge_bone_container_front: Node3D = create_container_node("HingeBonesFront", hinge_bone_container)
	var hinge_bone_container_left: Node3D = create_container_node("HingeBonesLeft", hinge_bone_container)
	var hinge_bone_container_right: Node3D = create_container_node("HingeBonesRight", hinge_bone_container)
	var hinge_bone_container_rear: Node3D = create_container_node("HingeBonesRear", hinge_bone_container)
	var hinge_bone_container_top: Node3D = create_container_node("HingeBonesTop", hinge_bone_container)
	var hinge_bone_container_bottom: Node3D = create_container_node("HingeBonesBottom", hinge_bone_container)
	for i: int in range(skeleton.get_bone_count()):
		var bone_name: String = skeleton.get_bone_name(i)
		var bone_property_dictionary: Dictionary = {}
		if skeleton.has_bone_meta(i, "extras"):
			print("bone %s HAS a valid extras dictionary!" %bone_name)
			bone_property_dictionary = skeleton.get_bone_meta(i, "extras") as Dictionary
		else:
			print("bone %s does NOT have extras dictionary!" %bone_name)
			continue
		for bone_type_key: String in bone_property_dictionary.keys():
			match bone_type_key:
				"crush_handle":
					var crush_handle: GodotIKEffector = _create_effector(bone_name)
					var handle_location: String = bone_property_dictionary[bone_type_key]
					match handle_location:
						"left":
							crush_bone_container_left.add_child(crush_handle)
							crush_handle.owner = get_tree().edited_scene_root
						"right":
							crush_bone_container_right.add_child(crush_handle)
							crush_handle.owner = get_tree().edited_scene_root
						"front":
							crush_bone_container_front.add_child(crush_handle)
							crush_handle.owner = get_tree().edited_scene_root
						"rear":
							crush_bone_container_rear.add_child(crush_handle)
							crush_handle.owner = get_tree().edited_scene_root
						"top":
							crush_bone_container_top.add_child(crush_handle)
							crush_handle.owner = get_tree().edited_scene_root
						"bottom":
							crush_bone_container_bottom.add_child(crush_handle)
							crush_handle.owner = get_tree().edited_scene_root
				"hinge":
					var hinge_handle: GodotIKEffector = _create_effector(bone_name)
					hinge_handle.rigidbody = vehicleController
					var handle_location: String = bone_property_dictionary[bone_type_key]
					match handle_location:
						"left":
							hinge_bone_container_left.add_child(hinge_handle)
							hinge_handle.owner = get_tree().edited_scene_root
							hinge_handle.max_rotation_degrees = 0.0
							hinge_handle.min_rotation_degrees = -50.0
							hinge_handle.rotation_multiplier = 100.0
							hinge_handle.acceleration_axis = Vector3(3.0, 1.0, 1.0)
							hinge_handle.rotation_axis = Vector3.UP
						"right":
							hinge_bone_container_right.add_child(hinge_handle)
							hinge_handle.owner = get_tree().edited_scene_root
							hinge_handle.max_rotation_degrees = 50.0
							hinge_handle.rotation_multiplier = 100.0
							hinge_handle.acceleration_axis = Vector3(3.0, 1.0, 1.0)
							hinge_handle.rotation_axis = Vector3.UP
						"front":
							hinge_bone_container_front.add_child(hinge_handle)
							hinge_handle.owner = get_tree().edited_scene_root
							hinge_handle.min_rotation_degrees = -80.0
							hinge_handle.rotation_multiplier = 100.0
							hinge_handle.acceleration_axis = Vector3(0.0, -3.0, -1.0)
							hinge_handle.rotation_axis = Vector3.RIGHT
						"rear":
							hinge_bone_container_rear.add_child(hinge_handle)
							hinge_handle.owner = get_tree().edited_scene_root
							hinge_handle.min_rotation_degrees = -80.0
							hinge_handle.rotation_multiplier = 100.0
							hinge_handle.acceleration_axis = Vector3(0.0, -3.0, -2.0)
							hinge_handle.rotation_axis = Vector3.RIGHT
						"top":
							hinge_bone_container_top.add_child(hinge_handle)
							hinge_handle.owner = get_tree().edited_scene_root
						"bottom":
							hinge_bone_container_bottom.add_child(hinge_handle)
							hinge_handle.owner = get_tree().edited_scene_root
				_:
					continue
	vehicleController.front_crush_bone_container = crush_bone_container_front
	vehicleController.rear_crush_bone_container = crush_bone_container_rear
	vehicleController.left_crush_bone_container = crush_bone_container_left
	vehicleController.right_crush_bone_container = crush_bone_container_right
	vehicleController.top_crush_bone_container = crush_bone_container_top
	vehicleController.front_hinge_bone_container = hinge_bone_container_front
	vehicleController.rear_hinge_bone_container = hinge_bone_container_rear
	vehicleController.left_hinge_bone_container = hinge_bone_container_left
	vehicleController.right_hinge_bone_container = hinge_bone_container_right
	vehicleController.top_hinge_bone_container = hinge_bone_container_top
	pass
var _godot_ik: GodotIK
func _deferred_generate() -> void:
	_godot_ik = GodotIK.new()
	_godot_ik.name = "GodotIK"
	_godot_ik.iteration_count = 1
	skeleton.add_child(_godot_ik)
	_godot_ik.owner = get_tree().edited_scene_root
	shock_shaft_FL = _generate_shockshaft_attachment("shockshaftF_L")
	shock_shaft_FR = _generate_shockshaft_attachment("shockshaftF_R")
	shock_shaft_RL = _generate_shockshaft_attachment("shockshaftR_L")
	shock_shaft_RR = _generate_shockshaft_attachment("shockshaftR_R")
	match FrontSuspensionType:
		SuspensionType.INDEPENDENT:
			_generate_independent_front(_godot_ik)
		SuspensionType.SOLID_AXLE:
			_generate_solid_axle_front(_godot_ik)
	match RearSuspensionType:
		SuspensionType.INDEPENDENT:
			_generate_independent_rear(_godot_ik)
		SuspensionType.SOLID_AXLE:
			_generate_solid_axle_rear(_godot_ik)
func _generate_independent_front(godot_ik: Node) -> void:
	var container: Node3D = Node3D.new()
	container.name = "FrontSuspension_Independent"
	godot_ik.add_child(container)
	container.owner = get_tree().edited_scene_root
	for bone_name in FRONT_INDEPENDENT_STRUCTURE.keys():
		var effector: GodotIKEffector = null
		match bone_name:
			"shockbodyF_L":
				effector = _create_effector(bone_name, true, shock_shaft_FL)
			"springF_L":
				effector = _create_effector(bone_name, false, shock_shaft_FL, true, shock_shaft_FL)
			"shockbodyF_R":
				effector = _create_effector(bone_name, true, shock_shaft_FR)
			"springF_R":
				effector = _create_effector(bone_name, false, shock_shaft_FR, true, shock_shaft_FR)
			_:
				effector = _create_effector(bone_name)
		container.add_child(effector)
		effector.owner = get_tree().edited_scene_root
		for child_bone in FRONT_INDEPENDENT_STRUCTURE[bone_name]:
			var child_effector: GodotIKEffector = null
			match child_bone:
				"wheelboneF_L":
					child_effector = _create_effector(child_bone, false, null, false, null, 3, 1)
					wheelFL.WheelModelChild = child_effector as Node3D
				"wheelboneF_R":
					child_effector = _create_effector(child_bone, false, null, false, null, 3, 1)
					wheelFR.WheelModelChild = child_effector as Node3D
				"tierodF_L":
					child_effector = _create_effector(child_bone, false, null, false, null, 0, 1)
				"tierodF_R":
					child_effector = _create_effector(child_bone, false, null, false, null, 0, 1)
				"lcahandleF_L":
					child_effector = _create_effector(child_bone, false, null, false, null, 0, 2)
				"lcahandleF_R":
					child_effector = _create_effector(child_bone, false, null, false, null, 0, 2)
				_:
					child_effector = _create_effector(child_bone)
			effector.add_child(child_effector)
			child_effector.owner = get_tree().edited_scene_root
		if bone_name == "uprighthandleF_L":
			effector.transform_mode = 0
			wheelFL.WheelModel = effector as Node3D
			_create_constraint(effector, "uprightdummyF_L")
		elif bone_name == "uprighthandleF_R":
			effector.transform_mode = 0
			wheelFR.WheelModel = effector as Node3D
			_create_constraint(effector, "uprightdummyF_R")
func _generate_solid_axle_front(godot_ik: Node) -> void:
	var container: Node3D = Node3D.new()
	container.name = "FrontSuspension_SolidAxle"
	godot_ik.add_child(container)
	container.owner = get_tree().edited_scene_root
	for bone_name in FRONT_SOLID_AXLE_STRUCTURE.keys():
		var effector: GodotIKEffector = null
		match bone_name:
			"shockbodyF_L":
				effector = _create_effector(bone_name, true, shock_shaft_FL)
			"springF_L":
				effector = _create_effector(bone_name, false, shock_shaft_FL, true, shock_shaft_FL)
			"shockbodyF_R":
				effector = _create_effector(bone_name, true, shock_shaft_FR)
			"springF_R":
				effector = _create_effector(bone_name, false, shock_shaft_FR, true, shock_shaft_FR)
			_:
				effector = _create_effector(bone_name)
		container.add_child(effector)
		effector.owner = get_tree().edited_scene_root
		for child_bone in FRONT_SOLID_AXLE_STRUCTURE[bone_name]:
			var child_effector: GodotIKEffector = null
			match child_bone:
				"wheelboneF_L":
					child_effector = _create_effector(child_bone, false, null, false, null, 3, 1)
					wheelFL.WheelModelChild = child_effector as Node3D
				"wheelboneF_R":
					child_effector = _create_effector(child_bone, false, null, false, null, 3, 1)
					wheelFR.WheelModelChild = child_effector as Node3D
				"tierodF_L":
					child_effector = _create_effector(child_bone, false, null, false, null, 0, 1)
				"tierodF_R":
					child_effector = _create_effector(child_bone, false, null, false, null, 0, 1)
				_:
					child_effector = _create_effector(child_bone)
			effector.add_child(child_effector)
			child_effector.owner = get_tree().edited_scene_root
		if bone_name == "uprightF_L":
			effector.transform_mode = 1
			wheelFL.WheelModel = effector as Node3D
		elif bone_name == "uprightF_R":
			effector.transform_mode = 1
			wheelFR.WheelModel = effector as Node3D
func _generate_independent_rear(godot_ik: Node) -> void:
	var container: Node3D = Node3D.new()
	container.name = "RearSuspension_Independent"
	godot_ik.add_child(container)
	container.owner = get_tree().edited_scene_root
	for bone_name in REAR_INDEPENDENT_STRUCTURE.keys():
		var effector: GodotIKEffector = null
		match bone_name:
			"shockbodyR_L":
				effector = _create_effector(bone_name, true, shock_shaft_RL)
			"springR_L":
				effector = _create_effector(bone_name, false, shock_shaft_RL, true, shock_shaft_RL)
			"shockbodyR_R":
				effector = _create_effector(bone_name, true, shock_shaft_RR)
			"springR_R":
				effector = _create_effector(bone_name, false, shock_shaft_RR, true, shock_shaft_RR)
			_:
				effector = _create_effector(bone_name)
		container.add_child(effector)
		effector.owner = get_tree().edited_scene_root
		for child_bone in REAR_INDEPENDENT_STRUCTURE[bone_name]:
			var child_effector: GodotIKEffector = null
			match child_bone:
				"wheelboneR_L":
					child_effector = _create_effector(child_bone, false, null, false, null, 3, 1)
					wheelRL.WheelModelChild = child_effector as Node3D
				"wheelboneR_R":
					child_effector = _create_effector(child_bone, false, null, false, null, 3, 1)
					wheelRR.WheelModelChild = child_effector as Node3D
				"tierodR_L":
					child_effector = _create_effector(child_bone, false, null, false, null, 0, 1)
				"tierodR_R":
					child_effector = _create_effector(child_bone, false, null, false, null, 0, 1)
				"lcahandleR_L":
					child_effector = _create_effector(child_bone, false, null, false, null, 0, 3)
				"lcahandleR_R":
					child_effector = _create_effector(child_bone, false, null, false, null, 0, 3)
				_:
					child_effector = _create_effector(child_bone)
			effector.add_child(child_effector)
			child_effector.owner = get_tree().edited_scene_root
		if bone_name == "uprighthandleR_L":
			wheelRL.WheelModel = effector as Node3D
			effector.transform_mode = 0
			_create_constraint(effector, "uprightdummyR_L")
		elif bone_name == "uprighthandleR_R":
			wheelRR.WheelModel = effector as Node3D
			effector.transform_mode = 0
			_create_constraint(effector, "uprightdummyR_R")
func _generate_solid_axle_rear(godot_ik: Node) -> void:
	var container: Node3D = Node3D.new()
	container.name = "RearSuspension_SolidAxle"
	godot_ik.add_child(container)
	container.owner = get_tree().edited_scene_root
	for bone_name: String in REAR_SOLID_AXLE_STRUCTURE.keys():
		var effector: Node3D = null
		match bone_name:
			"shockbodyR_L":
				effector = _create_effector(bone_name, true, shock_shaft_RL)
			"springR_L":
				effector = _create_effector(bone_name, false, shock_shaft_RL, true, shock_shaft_RL)
			"shockbodyR_R":
				effector = _create_effector(bone_name, true, shock_shaft_RR)
			"springR_R":
				effector = _create_effector(bone_name, false, shock_shaft_RR, true, shock_shaft_RR)
			_:
				effector = _create_effector(bone_name)
		container.add_child(effector)
		effector.owner = get_tree().edited_scene_root
		for child_bone in REAR_SOLID_AXLE_STRUCTURE[bone_name]:
			var child_effector: GodotIKEffector = null
			match child_bone:
				"wheelboneR_L":
					child_effector = _create_effector(child_bone, false, null, false, null, 3, 1)
					wheelRL.WheelModelChild = child_effector as Node3D
				"wheelboneR_R":
					child_effector = _create_effector(child_bone, false, null, false, null, 3, 1)
					wheelRR.WheelModelChild = child_effector as Node3D
				"tierodR_L":
					child_effector = _create_effector(child_bone, false, null, false, null, 0, 1)
				"tierodR_R":
					child_effector = _create_effector(child_bone, false, null, false, null, 0, 1)
				_:
					child_effector = _create_effector(child_bone)
			effector.add_child(child_effector)
			child_effector.owner = get_tree().edited_scene_root
		if bone_name == "uprightR_L":
			effector.transform_mode = 1
			wheelRL.WheelModel = effector as Node3D
		elif bone_name == "uprightR_R":
			effector.transform_mode = 1
			wheelRR.WheelModel = effector as Node3D
func _create_effector(bone_name: String, lookat_enabled: bool = false, look_at_target: Node3D = null, stretch_enabled: bool = false, stretch_target: Node3D = null, transform_mode: int = 3, bone_chain_length: int = 3) -> GodotIKEffector:
	var effector: GodotIKEffector = GodotIKEffector.new()
	effector.name = bone_name
	effector.bone_name = bone_name
	effector.bone_idx = skeleton.find_bone(bone_name)
	effector.look_at_enabled = lookat_enabled
	effector.stretch_enabled = stretch_enabled
	effector.look_at_target = look_at_target
	effector.stretch_target = stretch_target
	effector.transform_mode = transform_mode
	effector.chain_length = bone_chain_length
	effector.stretch_axis = Vector3.RIGHT * 2.77
	call_deferred("_deferred_place_effector", effector, bone_name)
	return effector
func _deferred_place_effector(effector: Node3D, bone_name: String) -> void:
	if not is_instance_valid(skeleton):
		push_error("Skelton3D not valid when placing effector % on bone %s" % [effector.name, bone_name])
		return
	var bone_idx: int = skeleton.find_bone(bone_name)
	if bone_idx == -1:
		push_warning("Bone not found: %s" %bone_name)
		return
	var bone_global: Transform3D = (skeleton.global_transform * skeleton.get_bone_global_pose(bone_idx))
	var bone_basis: Basis = skeleton.global_basis * skeleton.get_bone_global_pose(bone_idx).basis
	effector.global_transform.origin = bone_global.origin
	effector.global_basis = bone_basis
func _create_constraint(parent_node: Node, target_bone_name: String) -> void:
	var constraint: GodotIKConstraint = GodotIKConstraint.new()
	constraint.name = target_bone_name + "_pole_constraint"
	constraint.bone_name = target_bone_name
	constraint.bone_idx = skeleton.find_bone(target_bone_name)
	if pole_constraint_script_path != "":
		var script_resource: Resource = load(pole_constraint_script_path)
		if script_resource:
			constraint.set_script(script_resource)
	parent_node.add_child(constraint)
	constraint.owner = get_tree().edited_scene_root
	var pole_bone: PoleBoneConstraint = constraint
	pole_bone.pole_direction = Vector3.UP
func _generate_shockshaft_attachment(attach_bone_name: String) -> Node3D:
	var attachment: BoneAttachment3D = BoneAttachment3D.new()
	attachment.name = attach_bone_name
	attachment.bone_name = attach_bone_name
	attachment.bone_idx = skeleton.find_bone(attach_bone_name)
	attachment.override_pose = false
	attachment.use_external_skeleton = false
	skeleton.add_child(attachment)
	attachment.owner = get_tree().edited_scene_root
	call_deferred("_deferred_place_attachment", attachment, attach_bone_name)
	return attachment as Node3D
func _deferred_place_attachment(attachment: BoneAttachment3D, bone_name: String) -> void:
	if not is_instance_valid(skeleton):
		return
	var bone_idx: int = skeleton.find_bone(bone_name)
	if bone_idx == -1:
		push_warning("BoneAttachment bone not found: %s" %bone_name)
		return
	var bone_global: Transform3D = (skeleton.global_transform * skeleton.get_bone_global_pose(bone_idx))
	attachment.global_transform.origin = bone_global.origin
