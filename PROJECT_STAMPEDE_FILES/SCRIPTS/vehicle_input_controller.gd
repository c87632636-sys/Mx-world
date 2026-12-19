extends Node
const MILE_CONVERSION = 0.000278
const AI_COMBAT_STEER_DISRUPT_TIME: float = 0.75
const AI_RESPAWN_TIME_LIMIT: float = 3.5
const MIN_AI_RESPAWN_SPEED: float = 15.0
const PUNCH_COOLDOWN_TIME: float = 0.5
const PUNCH_DURATION: float = 0.3
const PUNC_RECOIL_DELAY: float = 0.2
enum INPUT_TYPE {PLAYER, AI, NETWORK_PLAYER, NETWORK_AI, NO_INPUT}
@export var inputType: INPUT_TYPE
var steer_axis_raw: float
var throttle_axis_raw: float
var steering: float
var throttle: float
var pitch_input: float
var handbraking: bool
var boosting: bool
var stunting: bool
var AI_respawn_timer: float
var steer_disruption_timer: float
var target_steering: float
var parent_controller: VehicleController
var startingline_throttle_random_phase: float
var startingline_throttle_frequency_random_phase: float
func _ready() -> void:
	parent_controller = get_parent()
	startingline_throttle_random_phase = randf_range(-PI, PI)
	startingline_throttle_frequency_random_phase = randf_range(0.0005, 0.001)
	call_deferred("change_driver_model_gender")
func change_driver_model_gender():
	if inputType == INPUT_TYPE.PLAYER:
		parent_controller.switch_driver_model_gender(GlobalVariables.current_driver_male)
var punch_duration_timer: float = 0.0
var punch_cooldown_timer: float = 0.0
var punch_direction_int: int = 0
var punch_L: bool
var punch_R: bool
var punch_called: bool
var punch_recoil_timer: float = 0.0
func _physics_process(delta: float) -> void:
	match inputType:
		INPUT_TYPE.PLAYER:
			parent_controller.AI_vehicle = false
			steer_axis_raw = Input.get_axis("turn_left", "turn_right")
			throttle_axis_raw = Input.get_axis("brake_input", "gas_input")
			pitch_input = Input.get_axis("pitch_down", "pitch_up")
			steering = lerp(steering, steer_axis_raw, parent_controller.steerSpeed)
			throttle = throttle_axis_raw
			boosting = parent_controller.boostChargingTimer <= 0.0 and Input.is_action_pressed("Boost") as bool
			handbraking = Input.is_action_pressed("Handbrake")
			if !GlobalVariables.current_event_finished:
				stunting = Input.is_action_just_pressed("bike_stunt") and (parent_controller.bike_enabled or parent_controller.atv_enabled)
			parent_controller.blare_vehicle_horn(Input.is_action_pressed("vehicle_horn") and !parent_controller.disabledForCountdown)
			if parent_controller.punch_controller:
				if Input.is_action_just_pressed("attack_L") and punch_cooldown_timer <= 0.0:
					punch_L = true
					punch_R = false
					punch_cooldown_timer = PUNCH_COOLDOWN_TIME
					punch_duration_timer = PUNCH_DURATION
					punch_direction_int = -1
					punch_called = true
				elif Input.is_action_just_pressed("attack_R") and punch_cooldown_timer <= 0.0:
					punch_L = false
					punch_R = true
					punch_cooldown_timer = PUNCH_COOLDOWN_TIME
					punch_duration_timer = PUNCH_DURATION
					punch_direction_int = 1
					punch_called = true
				else:
					punch_L = false
					punch_R = false
				if punch_called:
					punch_recoil_timer += delta
				else:
					punch_recoil_timer = 0.0
					punch_cooldown_timer -= delta
				if punch_recoil_timer >= PUNC_RECOIL_DELAY:
					if punch_duration_timer >= 0.0:
						punch_duration_timer -= delta
						var ray_origin: Node3D = parent_controller.punch_controller
						if punch_direction_int >= 0:
							ray_origin.fire_punch(ray_origin.global_position, ray_origin.global_position - ray_origin.global_transform.basis.x)
						elif punch_direction_int < 0:
							ray_origin.fire_punch(ray_origin.global_position, ray_origin.global_position + ray_origin.global_transform.basis.x)
						if punch_duration_timer <= 0.0:
							punch_called = false
			if Input.is_action_just_released("Handbrake"):
				parent_controller.start_drift_mode_trigger_cooldown()
			if not GlobalVariables.game_paused:
				if boosting:
					GlobalVariables.distance_boosted += parent_controller.current_speed() * delta * MILE_CONVERSION
				if parent_controller.drift_mode:
					var current_drift_distance: float = delta * parent_controller.current_speed() * MILE_CONVERSION
					GlobalVariables.current_player_XP += 1
					GlobalVariables.distance_drifted += current_drift_distance
					parent_controller.total_distance_drifted += current_drift_distance
			if Input.is_action_just_pressed("Respawn"):
				if parent_controller.current_speed() < 30 and not parent_controller.vehicleWrecked:
					if parent_controller.bikeBody:
						parent_controller.characterModel.visible = true
					if (parent_controller.lastWaypoint):
						print("PLAYER chose to respawn without wrecking!")
						parent_controller.respawn_and_align_vehicle()
					if (parent_controller.explodeSound):
						parent_controller.explosionFlames.emitting = false
						parent_controller.explodeSound.playing = false
				elif parent_controller.vehicleWrecked and GlobalVariables.player_respawn_wait_complete:
					if parent_controller.vehicleWrecked:
						parent_controller.lives_left -= 1
					parent_controller.respawn_and_align_vehicle()
					parent_controller.boostTemp = 0
					print("PLAYER respawned after wrecking themselves!")
					parent_controller.vehicleWrecked = false
					parent_controller.vulnerable = false
					if (parent_controller.explodeSound):
						parent_controller.explosionFlames.emitting = false
						parent_controller.explodeSound.playing = false
		INPUT_TYPE.AI:
			pitch_input = 0.0
			parent_controller.AI_vehicle = true
			if parent_controller.nextWaypoint == null: return
			if parent_controller.bikeBody:
				parent_controller.characterModel.visible = true
			if (parent_controller.current_speed() < MIN_AI_RESPAWN_SPEED and not parent_controller.vehicleWrecked and not parent_controller.disabledForCountdown and not parent_controller.disableInputs and not parent_controller.eliminated_from_race):
				if (AI_respawn_timer <= AI_RESPAWN_TIME_LIMIT):
					AI_respawn_timer += delta
				else:
					print("%s respawned because they were stuck!" %parent_controller.driverNickame)
					parent_controller.respawn_and_align_vehicle()
					parent_controller.boostTemp = 0
					if (parent_controller.explodeSound):
						parent_controller.explosionFlames.emitting = false
						parent_controller.explodeSound.playing = false
					AI_respawn_timer = 0.0
			elif parent_controller.eliminated_from_race:
				parent_controller.vehicleWrecked = true
			else:
				AI_respawn_timer = 0.0
			var dir_to_waypoint: Vector3 = (parent_controller.nextWaypoint.global_transform.origin - parent_controller.global_transform.origin)
			dir_to_waypoint.y = 0.0
			var local_forward_dir: Vector3 = parent_controller.global_transform.basis.z.normalized()
			var angle_to_target: float = local_forward_dir.signed_angle_to(dir_to_waypoint.normalized(), Vector3.UP)
			var alignment_dot: float = local_forward_dir.dot(dir_to_waypoint.normalized())
			var alignment_factor: float = max(0, alignment_dot)
			if parent_controller.vulnerability_forcing_timer >= 0.01 and parent_controller.rival_racer and not parent_controller.rival_racer.AI_vehicle:
				steer_disruption_timer = AI_COMBAT_STEER_DISRUPT_TIME
				if (parent_controller.side_collision_dot <= -0.15):
					target_steering = -1.0 / parent_controller.rival_push_resistance_factor
				elif (parent_controller.side_collision_dot >= 0.15):
					target_steering = 1.0 / parent_controller.rival_push_resistance_factor
				else:
					target_steering = -clamp(angle_to_target * (1.01 - alignment_factor) * parent_controller.nextWaypoint.AI_STEERING_INTENSITY_FACTOR, -1.0, 1.0)
			else:
				steer_disruption_timer -= delta
				if steer_disruption_timer <= 0.0:
					target_steering = -clamp(angle_to_target * (1.01 - alignment_factor) * parent_controller.nextWaypoint.AI_STEERING_INTENSITY_FACTOR, -1.0, 1.0)
			steering = lerp(steering, target_steering, delta * parent_controller.nextWaypoint.AI_STEERING_SENSITIVITY)
			handbraking = parent_controller.current_speed() > parent_controller.nextWaypoint.targetSpeed * 0.8 and abs(angle_to_target) > deg_to_rad(parent_controller.min_AI_handbraking_angle)
			if !GlobalVariables.awaitingCountdown:
				if (parent_controller.nextWaypoint.waypoint_type == 0):
					boosting = false
					if parent_controller.current_speed() < parent_controller.nextWaypoint.targetSpeed:
						if not GlobalVariables.current_event_finished and !GlobalVariables.player_vehicle_in_scene.AI_vehicle:
							if GlobalVariables.player_race_pos < parent_controller.my_race_pos:
								throttle = parent_controller.current_rubberbandingPowerMultBehind
							else:
								if not GlobalVariables.current_gamemode == 5:
									throttle = parent_controller.current_rubberbandingPowerMultAhead
								else:
									throttle = parent_controller.current_rubberbandingPowerMultAhead
						else:
							throttle = 1.0
					else:
						if parent_controller.current_speed() > 10.0:
							throttle = -1.0
				elif (parent_controller.nextWaypoint.waypoint_type == 1):
					if parent_controller.current_speed() < parent_controller.nextWaypoint.targetSpeed:
						if not GlobalVariables.current_event_finished and !GlobalVariables.player_vehicle_in_scene.AI_vehicle:
							if GlobalVariables.player_race_pos < parent_controller.my_race_pos:
								throttle = parent_controller.current_rubberbandingPowerMultBehind
							else:
								if not GlobalVariables.current_gamemode == 5:
									throttle = parent_controller.current_rubberbandingPowerMultAhead
								else:
									throttle = parent_controller.current_rubberbandingPowerMultAhead
						else:
							throttle = 1.0
					else:
						throttle = 0.1
						boosting = false
				elif (parent_controller.nextWaypoint.waypoint_type == 2):
					if alignment_dot >= 0.8:
						if not GlobalVariables.current_event_finished and !GlobalVariables.player_vehicle_in_scene.AI_vehicle:
							if GlobalVariables.player_race_pos < parent_controller.my_race_pos:
								throttle = parent_controller.current_rubberbandingPowerMultBehind
							else:
								if not GlobalVariables.current_gamemode == 5:
									throttle = parent_controller.current_rubberbandingPowerMultAhead
								else:
									throttle = parent_controller.current_rubberbandingPowerMultAhead
						else:
							throttle = 1.0
						if parent_controller.current_speed() > 10.0:
							boosting = parent_controller.boostTemp < 97 and parent_controller.boostChargingTimer <= 0.1 and parent_controller.FL.grounded
					else:
						boosting = false
						throttle = 0.0
				else:
					throttle = 0.0
					boosting = false
			else:
				var throttle_modulation: float = sin( (Time.get_ticks_msec() * startingline_throttle_frequency_random_phase * 8.0) + startingline_throttle_random_phase) + 1
				if throttle_modulation >= 0.5:
					throttle = 1.0
				else:
					throttle = 0.0
				boosting = false
	if not parent_controller.vehicleWrecked:
		parent_controller.punch_L = punch_L
		parent_controller.punch_R = punch_R
		parent_controller.throttle = throttle
		parent_controller.steering = steering
		parent_controller.handbraking = handbraking
		parent_controller.boosting = boosting
		parent_controller.stunting = stunting
		parent_controller.pitch_input = pitch_input
