extends Camera3D
const CAM_ROT_SPEED: float = 200.0
const SHAKE_AMPLITUDE: float = 0.035
const SHAKE_FREQUENCY: float = 100.0
const SPEED_SHAKE_AMPLITUDE: float = 0.0
const SPEED_SHAKE_FREQUENCY: float = 0.0
const CUTSCENE_CAM_HEIGHT_OFFSET: float = 3.0
const SHIFT_MULTIPLIER: float = 2.5
const ALT_MULTIPLIER: float = 1.0 / SHIFT_MULTIPLIER
const speed_zoom_factor: float = 0.02
const camer_zoom_smoothing_factor_pull: float = 3.5
const camer_zoom_smoothing_factor_return: float = 5.0
const SLOPE_CAMERA_HEIGHT_ADJUST_FACTOR: float = -200.0
const CAMERA_SHOCK_ACCELERATION_FACTOR: float = 5000.0
const SLOPE_CAMERA_HEIGHT_ADJUST_FACTOR_SMOOTHING: float = 5.0
const CAMERA_SHOCK_SMOOTHING_FACTOR: float = 5.0
var sway_amount: float = 0.0
const SWAY_STRENGTH: float = 2.0
const SWAY_SMOOTH: float = 3.0
const SWAY_SLIP_THRESHOLD: float = 0.2
const CAM_TILT_FACTOR: float = 0.1
@export var speedLines: GPUParticles3D
@export var positionAdjust: Vector3
@export var min_distance: float = 3.5
@export var max_distance: float = 3.5
@export var angle_v_adjust: float = 0.89
@export var minFOV: float = 55.0
@export var maxFOV: float = 70.0
@export var height: float = 1.225
@export var gearshift_camera_pull: float = -0.2
@export var boost_zoom_factor: float = 1.25
@export var boosting_camera_pull: float = 0.1
var collision_exception = []
var parentBody: RigidBody3D
var parentController: VehicleController
var sensitivity: float = 0.25
var _mouse_position = Vector2(0.0, 0.0)
var _total_pitch: float = 0.0
var _total_roll: float = 0.0
var _direction: Vector3 = Vector3(0.0, 0.0, 0.0)
var _velocity: Vector3 = Vector3(0.0, 0.0, 0.0)
var _acceleration: float = 30.0
var _deceleration: float = -10.0
var _vel_multiplier: float = 4.0
var _w: bool = false
var _s: bool = false
var _a: bool = false
var _d: bool = false
var _q: bool = false
var _e: bool = false
var _shift: bool = false
var _alt: bool = false
var speed_lines_particles: Resource = preload("res://PROJECT_STAMPEDE_FILES/PREFABS/PARTICLES/motionBlur.tscn")
func _ready():
	Engine.time_scale = 1.0
	GlobalVariables.takedownCutsceneActive = false
	boost_zoom_factor *= GlobalVariables.camera_boost_FOV_factor
	boosting_camera_pull *= GlobalVariables.camera_boost_distance_pull_amount
	self.process_mode = Node.PROCESS_MODE_ALWAYS
	var node = self
	instantiate_particle_resource(speed_lines_particles)
	GlobalVariables.game_paused = false
	get_tree().paused = false
	while (node):
		if (node is RigidBody3D):
			collision_exception.append(node.get_rid())
			break
		else:
			node = node.get_parent()
	parentBody = get_parent()
	set_as_top_level(true)
	parentController = parentBody as VehicleController
var from_target: Vector3
var current_look_offset: Vector3
var smoothed_look_offset: Vector3
var shakeOffset: Vector3
var crashCamActive: bool
var currentFOV: float
var curr_target: Vector3
var camera_move_delta: float
var distance_modifiier: float = 0.0
var current_takedown_rival_pos: Vector3
var takedown_rival_chosen: bool
var current_Y_pos: float = 0.0
var prev_Y_pos: float = 0.0
var prev_vertical: float = 0.0
var vertical_velocity: float
var previous_vertical_velocity: float
var vertical_shock_acceleration: float
var final_look_pos: Vector3
func _physics_process(_delta: float):
	current_Y_pos = parentController.global_position.y
	if (GlobalVariables.game_paused == false):
		var pos: Vector3 = global_transform.origin
		if not parentController.vehicleWrecked and not GlobalVariables.current_event_finished and not GlobalVariables.takedownCutsceneActive and not GlobalVariables.awaitingCountdown:
			curr_target = parentBody.get_global_transform().origin
			var speedDelta: float = parentController.current_speed() * speed_zoom_factor
			currentFOV = min(179.0, lerp(minFOV, maxFOV, speedDelta))
			speedLines.amount_ratio = pow(parentController.current_speed() / parentController.topSpeed, 3.0)
			if parentController.boosting:
				var boostingDelta: float = lerp(0.0, 1.0, parentController.boostTemp / 100.0)
				shakeOffset = global_transform.basis.x * SHAKE_AMPLITUDE * sin(SHAKE_FREQUENCY * Time.get_ticks_msec() / 1000.0) * boostingDelta * boostingDelta
			else:
				var speedShakeDelta: float = lerp(0.0, 1.0, parentController.current_speed() / parentController.topSpeed)
				shakeOffset = global_transform.basis.x * SPEED_SHAKE_AMPLITUDE * sin(SPEED_SHAKE_FREQUENCY * Time.get_ticks_msec() / 1000.0) * speedShakeDelta * speedShakeDelta
			if not GlobalVariables.awaitingCountdown:
				from_target = lerp(from_target, pos - curr_target, _delta * CAM_ROT_SPEED)
			if parentController.shiftingGears and not parentController.boosting:
				distance_modifiier = lerp(distance_modifiier, gearshift_camera_pull, _delta * camer_zoom_smoothing_factor_pull)
			elif parentController.boosting:
				distance_modifiier = lerp(distance_modifiier, boosting_camera_pull, _delta * camer_zoom_smoothing_factor_pull)
			else:
				distance_modifiier = lerp(distance_modifiier, 0.0, _delta * camer_zoom_smoothing_factor_return)
			if from_target.length_squared() < pow(min_distance + distance_modifiier, 2.0):
				from_target = from_target.normalized() * (min_distance + distance_modifiier)
			if from_target.length_squared() > pow(max_distance + distance_modifiier, 2.0):
				from_target = from_target.normalized() * (max_distance + distance_modifiier)
			vertical_velocity = lerp(vertical_velocity, current_Y_pos - prev_Y_pos, _delta * SLOPE_CAMERA_HEIGHT_ADJUST_FACTOR_SMOOTHING)
			vertical_shock_acceleration = lerp(vertical_shock_acceleration, vertical_velocity - previous_vertical_velocity, _delta * CAMERA_SHOCK_SMOOTHING_FACTOR)
			from_target.y = height + (vertical_velocity * _delta * SLOPE_CAMERA_HEIGHT_ADJUST_FACTOR) - (_delta * vertical_shock_acceleration * CAMERA_SHOCK_ACCELERATION_FACTOR)
			var vel: Vector3 = parentBody.linear_velocity.normalized()
			var right_dir: Vector3 = parentBody.global_transform.basis.x.normalized()
			var side_speed: float = vel.dot(right_dir)
			var target_sway: float = clamp(side_speed, -1.0, 1.0) * SWAY_STRENGTH
			if abs(side_speed) > SWAY_SLIP_THRESHOLD and (parentController.FL.grounded or parentController.FR.grounded) and parentController.current_speed() > 1.0:
				sway_amount = lerp(sway_amount, target_sway, _delta * SWAY_SMOOTH)
			else:
				sway_amount = lerp(sway_amount, 0.0, _delta * SWAY_SMOOTH)
			var heighAdjust: Basis = parentBody.basis * (angle_v_adjust - (_delta * vertical_shock_acceleration * CAMERA_SHOCK_ACCELERATION_FACTOR) - (_delta * vertical_velocity * SLOPE_CAMERA_HEIGHT_ADJUST_FACTOR))
			var heightAdjustCondensed: Vector3 = heighAdjust.y
			if (Input.is_action_pressed("cam_look_L")):
				speedLines.emitting = false
				current_look_offset = lerp(current_look_offset, -parentBody.global_transform.basis.x.normalized() * max_distance, _delta * 10.0)
				current_look_offset.y = height
			elif (Input.is_action_pressed("cam_look_r")):
				speedLines.emitting = false
				current_look_offset = lerp(current_look_offset, parentBody.global_transform.basis.x.normalized() * max_distance, _delta * 10.0)
				current_look_offset.y = height
			elif (Input.is_action_pressed("cam_look_behind")):
				speedLines.emitting = false
				current_look_offset = parentBody.global_transform.basis.z.normalized() * max_distance
				current_look_offset.y = height
			else:
				speedLines.emitting = true
				current_look_offset = from_target
			pos = curr_target + current_look_offset
			var cam_look_vector: Vector3 = curr_target + heightAdjustCondensed
			var tilt: float = -sway_amount * CAM_TILT_FACTOR
			if !GlobalVariables.awaitingCountdown:
				if parentController.boosting:
					currentFOV *= boost_zoom_factor
					fov = lerp(fov, currentFOV, _delta * camer_zoom_smoothing_factor_pull)
				else:
					fov = lerp(fov, currentFOV, _delta * camer_zoom_smoothing_factor_return)
				look_at_from_position(pos - shakeOffset, cam_look_vector - shakeOffset + global_transform.basis.x.normalized() * sway_amount, Vector3.UP)
				rotate_object_local(Vector3.FORWARD, tilt)
		else:
			speedLines.emitting = false
			if not GlobalVariables.takedownCutsceneActive:
				curr_target = parentBody.get_global_transform().origin
			elif parentController.most_recent_takedown_rival and not GlobalVariables.current_event_finished:
				curr_target = parentController.most_recent_takedown_rival.global_position
			if GlobalVariables.current_event_finished:
				camera_move_delta = _delta * 5.0
			else:
				camera_move_delta = _delta
			var distance_offset = clamp( (curr_target - pos).length_squared() / pow(max_distance * 2.5, 3.0), 0.0, 1.0)
			pos = lerp(pos, parentController.myRacePathFollower.global_position + Vector3.UP * CUTSCENE_CAM_HEIGHT_OFFSET, camera_move_delta)
			if !GlobalVariables.awaitingCountdown:
				fov = lerp(fov, lerp(70.0, 15.0, distance_offset), _delta)
				look_at_from_position(pos, curr_target, Vector3.UP)
	else:
		speedLines.emitting = false
		_update_mouselook()
		_update_movement(_delta)
	prev_Y_pos = current_Y_pos
	previous_vertical_velocity = vertical_velocity
	pass
var rollCamMode = false
func _input(event):
	if not GlobalVariables.game_paused or GlobalVariables.awaitingCountdown: return
	if event is InputEventMouseMotion:
		_mouse_position = event.relative
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_RIGHT:
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED if event.pressed else Input.MOUSE_MODE_VISIBLE)
			MOUSE_BUTTON_WHEEL_UP:
				_vel_multiplier = clamp(_vel_multiplier * 1.1, 0.2, 20)
				fov += 1
			MOUSE_BUTTON_WHEEL_DOWN:
				_vel_multiplier = clamp(_vel_multiplier / 1.1, 0.2, 20)
				fov -= 1
	if event is InputEventKey:
		match event.keycode:
			KEY_W:
				_w = event.pressed
			KEY_S:
				_s = event.pressed
			KEY_A:
				_a = event.pressed
			KEY_D:
				_d = event.pressed
			KEY_Q:
				_q = event.pressed
			KEY_E:
				_e = event.pressed
			KEY_SHIFT:
				_shift = event.pressed
			KEY_ALT:
				_alt = event.pressed
	if event is InputEventJoypadMotion:
		match event.axis:
			JOY_AXIS_RIGHT_Y:
				if (event.axis_value > 0.1):
					_w = false
					_s = not _w
				elif (event.axis_value < -0.1):
					_w = true
					_s = not _w
				else:
					_w = false
					_s = false
			JOY_AXIS_RIGHT_X:
				if (event.axis_value > 0.1):
					_a = false
					_d = not _a
				elif (event.axis_value < -0.1):
					_a = true
					_d = not _a
				else:
					_a = false
					_d = false
			JOY_AXIS_TRIGGER_RIGHT:
				if (event.axis_value > 0.01):
					_e = true
					_q = false
				else:
					_e = false
					_q = false
			JOY_AXIS_TRIGGER_LEFT:
				if (event.axis_value > 0.01):
					_e = false
					_q = true
				else:
					_e = false
					_q = false
			JOY_AXIS_LEFT_X:
				if (abs(event.axis_value) > 0.1):
					yaw += event.axis_value / 10.0
				else:
					yaw = 0.0
				roll = yaw
			JOY_AXIS_LEFT_Y:
				if (abs(event.axis_value) > 0.1):
					pitch += event.axis_value / 10.0
				else:
					pitch = 0.0
	rollCamMode = _alt
	if event is InputEventJoypadButton:
		match event.button_index:
			JOY_BUTTON_X:
				_alt = event.pressed
			JOY_BUTTON_RIGHT_STICK:
				_shift = event.pressed
			JOY_BUTTON_RIGHT_SHOULDER:
				fov += 1
			JOY_BUTTON_LEFT_SHOULDER:
				fov -= 1
func _update_movement(delta):
	_direction = Vector3( (_d as float) - (_a as float), (_e as float) - (_q as float), (_s as float) - (_w as float))
	var offset = _direction.normalized() * _acceleration * _vel_multiplier * delta + _velocity.normalized() * _deceleration * _vel_multiplier * delta
	var speed_multi = 1
	if _shift: speed_multi *= SHIFT_MULTIPLIER
	if _alt: speed_multi *= ALT_MULTIPLIER
	if _direction == Vector3.ZERO and offset.length_squared() > _velocity.length_squared():
		_velocity = Vector3.ZERO
	else:
		_velocity.x = clamp(_velocity.x + offset.x, -_vel_multiplier, _vel_multiplier)
		_velocity.y = clamp(_velocity.y + offset.y, -_vel_multiplier, _vel_multiplier)
		_velocity.z = clamp(_velocity.z + offset.z, -_vel_multiplier, _vel_multiplier)
		translate(_velocity * delta * speed_multi)
var yaw = 0.0
var pitch = 0.0
var roll = 0.0
func _update_mouselook():
	if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		_mouse_position *= sensitivity
		yaw = _mouse_position.x
		pitch = _mouse_position.y
		roll = yaw
		_mouse_position = Vector2(0, 0)
	pitch = clamp(pitch, -90 - _total_pitch, 90 - _total_pitch)
	if (rollCamMode):
		_total_roll += roll
	else:
		_total_pitch += pitch
	if (not rollCamMode):
		rotate_y(deg_to_rad(-yaw))
		rotate_object_local(Vector3(1, 0, 0), deg_to_rad(-pitch))
	else:
		rotate_object_local(Vector3(0, 0, 1), deg_to_rad(-roll))
func instantiate_particle_resource(res: Resource) -> void:
	var spawned: Node3D = res.instantiate() as Node3D
	add_child(spawned)
	spawned.global_transform.origin = global_transform.origin
	spawned.rotation_degrees.x = 90.0
	spawned.position = Vector3(0.0, 0.0, -3.0)
	var particles: GPUParticles3D = spawned as GPUParticles3D
	particles.emitting = false
	particles.visible = true
	speedLines = particles
