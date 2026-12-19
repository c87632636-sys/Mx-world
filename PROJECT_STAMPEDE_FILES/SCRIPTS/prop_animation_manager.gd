extends Node3D
class_name propAnimationManagerLocal
@export var target_animator: AnimationPlayer
@export var play_on_awake: bool = true
@export var target_animation_name: String = &""
@export var anim_speed: float = 1.0
@export_category ("Prop Rotation Settings")
@export var target_transform: Node3D
@export var rotationSpeed = 0.0
@export var rotationAxis: Vector3 = Vector3.UP
@export var lookAxis: Vector3 = Vector3.FORWARD
@export_category ("NPC Movement Settings")
@export var NPC_vehicle: bool = false
@export var min_displacement_speed: float = 3.0
@export var max_displacement_speed: float = 4.0
func play_animator() -> void:
	if not target_animator:
		push_error("%s has no target_animator assigned!" %name)
		return
	target_animator.play(target_animation_name, -1.0, anim_speed)
