class_name frontEndCameraOrbitController extends Node3D
@export var cam_orbit_mode_enabled: bool = false
@export var min_distance: float = 1.0
@export var sensitivity: float = 0.8
@export var min_vertical_angle: float = deg_to_rad(-80)
@export var max_vertical_angle: float = deg_to_rad(70)
var yaw: float = 0.0
var pitch: float = 0.0
var zoom: float = 0.0
var dragging: bool = false
var original_rotation: Vector3
@onready var camera: Camera3D = $MainCamera
func _physics_process(delta: float) -> void:
	if not cam_orbit_mode_enabled:
		reset_cam_rot()
		return
	var cam_pan_input_X: float = Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
	var cam_pan_input_Y: float = Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	var cam_zoom_input: float = Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
	pitch += cam_pan_input_Y * sensitivity * 0.3
	yaw += cam_pan_input_X * sensitivity * 0.3
	zoom += cam_zoom_input * sensitivity
	camera.position = lerp(camera.position, Vector3(0, 0, zoom), delta * 5.0)
	camera.look_at(global_position)
	pitch = clamp(pitch, min_vertical_angle, max_vertical_angle)
	zoom = clamp(zoom, min_distance, 6.5)
	update_orbit()
func reset_cam_rot() -> void:
	rotation = Vector3.ZERO
func _input(event: InputEvent) -> void:
	if not cam_orbit_mode_enabled or event is InputEventJoypadMotion:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT or event.button_index == MOUSE_BUTTON_RIGHT:
			dragging = event.pressed
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom += sensitivity
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom -= sensitivity
	elif event is InputEventMouseMotion and dragging:
		yaw = lerp(yaw, yaw - event.relative.x * sensitivity, get_process_delta_time() * 2.0)
		pitch = lerp(pitch, pitch - event.relative.y * sensitivity, get_process_delta_time() * 2.0)
func update_orbit():
	rotation.y = yaw
	rotation.x = pitch
