@tool
extends Node3D
class_name CinematicCameraSettingsController
signal cinematic_animations_finished
signal ready_to_start_event
@export var autoplay: bool = false
@export var manual_control_overrride: bool
@export var nextCinematicCameraTarget: CinematicCameraSettingsController
@export var target_camera: Camera3D
@export var camera_positions: Array[CinematicCameraSettingsElement]
var playing_animation: bool
var last_used_cam: Camera3D
var current: bool = false
func _ready() -> void:
	if target_camera and autoplay:
		start_camera_animation(target_camera)
	pass
var active_tween: Tween
func start_camera_animation(current_cam: Camera3D) -> void:
	current = (nextCinematicCameraTarget != null)
	last_used_cam = current_cam
	playing_animation = true
	for cam_pos: CinematicCameraSettingsElement in camera_positions:
		var tween: Tween = self.create_tween()
		active_tween = tween
		var cam_pos_transform: Node3D = get_node(cam_pos.cameraPosition)
		print("Moving camera to position | %s" %cam_pos_transform.name)
		tween.set_parallel(true)
		tween.tween_property(current_cam, "position", cam_pos_transform.global_position, cam_pos.movementSpeed).set_trans(cam_pos.trans_type).set_ease(cam_pos.ease_type).set_delay(cam_pos.dwellTime)
		tween.tween_property(current_cam, "global_basis", cam_pos_transform.global_basis, cam_pos.movementSpeed).set_trans(cam_pos.trans_type).set_ease(cam_pos.ease_type).set_delay(cam_pos.dwellTime)
		tween.tween_property(current_cam, "fov", cam_pos.targetFOV, cam_pos.movementSpeed).set_trans(cam_pos.trans_type).set_ease(cam_pos.ease_type).set_delay(cam_pos.dwellTime)
		await tween.finished
		continue
	cinematic_animations_finished.emit()
	playing_animation = false
	pass
func _input(event: InputEvent) -> void:
	if !manual_control_overrride or !GlobalVariables.awaitingCountdown:
		return
	if event.is_action_pressed("ui_accept") and current:
		if nextCinematicCameraTarget:
			ready_to_start_event.emit()
			nextCinematicCameraTarget.start_camera_animation(last_used_cam)
			active_tween.kill()
		current = false
func _process(delta: float) -> void:
	if !Engine.is_editor_hint(): return
	if camera_positions.is_empty(): return
	if Engine.get_process_frames() % 3 == 0:
		for cam_pos: CinematicCameraSettingsElement in camera_positions:
			var cam_pos_transform: Node3D = get_node(cam_pos.cameraPosition)
			DebugDraw3D.draw_sphere(cam_pos_transform.global_position, 0.1, Color.DARK_VIOLET)
	pass
