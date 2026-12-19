extends Node
@export var active: bool = true
@export var local_animators: Array[propAnimationManagerLocal]
@export var displaceable_props: Array[propAnimationManagerLocal]
@export var prop_displacement_paths: Array[Path3D]
@export var npc_vehicle_paths: Array[Path3D]
var displaceable_prop_data: Dictionary = {}
func _ready() -> void:
	call_deferred("initialize_animators")
func initialize_animators() -> void:
	if local_animators.is_empty(): return
	for anim: propAnimationManagerLocal in local_animators:
		if anim.play_on_awake and anim.target_animator != null:
			anim.play_animator()
		else:
			continue
	if displaceable_props.is_empty(): return
	for prop: propAnimationManagerLocal in displaceable_props:
		assign_new_path(prop)
func _process(delta: float) -> void:
	if not active: return
	if (Engine.get_process_frames() % 2 != 0) or local_animators.is_empty(): return
	for anim: propAnimationManagerLocal in local_animators:
		if anim.target_transform:
			anim.target_transform.rotate_object_local(anim.rotationAxis, anim.rotationSpeed * 2.0)
		else: continue
	handle_drone_path_following(delta)
func handle_drone_path_following(delta: float) -> void:
	if displaceable_prop_data.is_empty(): return
	for prop_key: propAnimationManagerLocal in displaceable_prop_data.keys():
		var data: Dictionary = displaceable_prop_data[prop_key]
		var follower: PathFollow3D = data["follower"]
		var speed: float = data["speed"]
		follower.progress += speed * delta
		prop_key.global_transform = follower.global_transform
		prop_key.look_at(prop_key.global_position + follower.transform.basis.z, Vector3.UP)
		if follower.progress_ratio > 0.99:
			assign_new_path(prop_key)
var path: Path3D
func assign_new_path(prop: propAnimationManagerLocal):
	if displaceable_props.is_empty(): return
	if displaceable_prop_data.has(prop):
		var old_follower: PathFollow3D = displaceable_prop_data[prop]["follower"]
		if is_instance_valid(old_follower):
			old_follower.queue_free()
	if not prop.NPC_vehicle:
		path = prop_displacement_paths.pick_random()
	else:
		path = npc_vehicle_paths.pick_random()
	var follower: PathFollow3D = PathFollow3D.new()
	follower.loop = false
	follower.rotation_mode = PathFollow3D.ROTATION_ORIENTED
	path.add_child(follower)
	var speed: float = randf_range(prop.min_displacement_speed, prop.max_displacement_speed)
	follower.progress_ratio = 0.0
	displaceable_prop_data[prop] = {"follower": follower, "speed": speed}
