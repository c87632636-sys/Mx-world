extends Node
@export var directional_light_3d: DirectionalLight3D
@onready var world_environment: WorldEnvironment = $WorldEnvironment
func _ready() -> void:
	call_deferred("initialize")
func initialize() -> void:
	directional_light_3d.directional_shadow_max_distance = GlobalVariables.shadow_distance
	if world_environment.compositor != null:
		var motion_blur: GuertinMotionBlur = world_environment.compositor.compositor_effects[0] as GuertinMotionBlur
		if motion_blur == null:
			print("No GuertinMotionBlur found on %s" %world_environment.name)
			return
		motion_blur.enabled = GlobalVariables.enable_motion_blur
