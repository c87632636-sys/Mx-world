extends RigidBody3D
class_name VehicleController
signal takedown_scored(takedown_message)
signal revenge_rival(takedown_message)
signal seeking_revenge(takedown_message)
signal my_race_progress(current_prog)
signal crossed_finish_line(target_racer: VehicleController, racer_lap: int, racer_name: String, racer_crew: String)
signal gate_chase_time_added(time_added)
signal entered_boost_cooling
signal entered_air_cooling
signal entered_boost_heating
signal exited_boost_temp_modifier_zone
signal vehicleWreckedSignal
signal vehicleRespawnedSignal
signal charging_boost(chargeTimeRemaining: float)
signal boostAvailable
signal activate_takedown_cutscene
signal final_lap
signal impact_detected(impact_impulse: float)
signal reaching_critical_boost(temperature: float)
signal switch_driver_gender(male: bool)
signal stunting_triggered
signal trick_name_performed(trick_name: String)
signal switch_driver_outfit(_outfit_texture: Texture2D)
signal drift_mode_active
signal drift_mode_exited
var drift_score_timer: float
const DIRT_ACCUMULATION_FACTOR: float = 0.05
const BOOST_AIR_COOLING_FACTOR = 0.3
const BOOST_COOLING_FACTOR = 0.2
const BOOST_HEATING_FACTOR = 1.5
const rival_push_resistance_factor: float = 3.0
const GHOST_MODE_COOLDOWN: float = 1.5
const EXPLOSION_BOOST_FACTOR: float = 2.2
const rubberbandingPowerMultAhead: float = 0.65
const rubberbandingPowerMultBehind_EASY: float = 1.2
const rubberbandingPowerMultBehind_MEDIUM: float = 1.3
const rubberbandingPowerMultBehind_HARD: float = 1.45
const rubberbandingPowerMultBehind_BOSS: float = 1.7
const AI_RESPAWN_TIME_LIMIT: float = 3.5
const MIN_AI_RESPAWN_SPEED: float = 15.0
const WRECK_DECEL_THRESHOLD: float = 25.0
const VERTICAL_TAKEDOWN_DOT: float = -0.85
const STEP: float = 10.0
const BOOST_CHARGING_DELAY: float = 10.0
const WHEEL_LATERAL_SLIP_PARTICLE_THRESHOLD: float = 0.95
const WHEEL_RADIAL_SLIP_PARTICLE_THRESHOLD: float = 0.3
const WHEELS_ON_GROUND_BUFFER_TIME: float = 1.5
const AIRTIME_CONTINUOUS_COLLISION_MONTITOR_WAIT_TIME: float = 2.0
const RACE_POSITION_UPDATE_INTERVAL: float = 0.05
const VULNERABILITY_COUNTDOWN_TIME: float = 3.0
const GEAR_SHIFT_DELAY: float = 0.4
const RPM_SMOOTHNESS_FACTOR: float = 5.0
const GEARSHIFT_ENGINE_VOLUME_ROLLOFF_FACTOR: float = 50.0
const CONTACT_VULNERABILITY_TIMER: float = 0.5
const RPM_DROP_FACTOR: float = 3
const MIN_DRIFTING_SPEED = 20.0
const DRIFT_DOT_THRESHOLD = 0.99
@export var overboostTimeLimit: float = 1.2
@export_group ("Vehicle Customization Settings")
@export var bypass_livery_changing: bool = false
@export var livery_meshes: Array[MeshInstance3D]
@export var bodykit_presets: Array[VehicleBodykitEntry]
@export_group ("Racer Settings")
var racePathSpline: Node3D
var myRacePathFollower: PathFollow3D
@export var override_livery: Texture2D
@export var nextWaypoint: AI_Waypoint
var lastWaypoint: AI_Waypoint
@export var nextGateChaseWaypoint: Gate_chaser_waypoint
@export var driverName: String = "Competitor"
@export var driverNickame: String = "Comp"
@export var special_character_model_used: bool
var disableInputs: bool = false
var disabledForCountdown: bool = false:
	set(value):
		disabledForCountdown = value
		axis_lock_linear_x = disabledForCountdown
		axis_lock_linear_z = disabledForCountdown
		angular_damp = (15.0 if disabledForCountdown else OG_angular_drag)
var vehicleWrecked: bool:
	set(value):
		vehicleWrecked = value
		if vehicleWrecked == true:
			vehicleWreckedSignal.emit()
			damage_repair_eligible = vehicleWrecked
		else:
			vehicleRespawnedSignal.emit()
var AI_vehicle: bool = false
@export var DestroyChaseCameraWhenAI: bool = false
var driverNametag: Resource = preload("res://PROJECT_STAMPEDE_FILES/PREFABS/opponentNametag.tscn")
@export var favoriteColor: Color = Color.DODGER_BLUE
@export var racerClan: String
@export var driver_gender: int = 0
@onready var input_controller: Node = $VehicleInputController
@onready var vehiclecountdowncameras: CinematicCameraSettingsController = $vehiclecountdowncameras
@export var rubberbanding: bool = false
var player_vehicle: VehicleController
@export var rubberbanding_teleport_dist_squared: float = 2500
@export var min_AI_handbraking_angle: float = 50.0
@export_group ("Wheel Colliders")
@export var FL: WheelCollider
@export var FR: WheelCollider
@export var RL: WheelCollider
@export var RR: WheelCollider
@export var axlebone_front: GodotIKEffector
@export var axlebone_rear: GodotIKEffector
@export_group ("Vehicle Audio")
@export var engineAudioRevLimiter: AudioStreamPlayer3D
@export var engineAudioHigh: AudioStreamPlayer3D
@export var engineAudioLow: AudioStreamPlayer3D
@export var boostSound: AudioStreamPlayer3D
@export var boostAlarm: AudioStreamPlayer3D
@export var boostStart: AudioStreamPlayer3D
@export var explodeSound: AudioStreamPlayer3D
@export var crashSound: AudioStreamPlayer3D
@export var dirtSkidSound: AudioStreamPlayer3D
@export var exhaustBackfireSound: AudioStreamPlayer3D
@export var gearshiftSound: AudioStreamPlayer3D
@export var asphaltSkidSound: AudioStreamPlayer3D
@export var takedownParticles = GPUParticles3D
@export var wreckedParticles = GPUParticles3D
var td_particles: Resource
var wreck_particles: Resource
@export_group ("Performance Parameters")
@export var FourWD: bool = false
@export var reversingTorqueRatio = 1.0
@export var topSpeed: float = 130
@export var maxTorque: float = 2800
@export var maxBrakeForce: float = 6500
@export var Downforce: float = 500
@export var turnTorqueAssist: float = 500
@export var boostPowerMultiplier: float = 0.15
@export var maxSteerAngle: float = 25
@export var minSteerAngle: float = 10
@export var speedSteerFactor: float = 1.0
@export var steerSpeed: float = 1.2
@export_range (0, 1.0, 0.01) var differentialFactor = 0.5
@export_range (0, 1.0, 0.01) var offThrottleGripFactor: float = 0.65
@export var idleRPM: float = 1000.0
@export var maxRPM: float = 8000.0
@export var gearRatios = [20, 40, 60, 80, 100, 500]
@export var GyroscopeStrength: float = 800
@export var pitch_strength: float = 1.5
@export var driftForwardBoost: float = 3500
@export var driftingTireFrictionForceF: float = 700
@export var driftingTireFrictionForceR: float = 400
@export var driftingForwardFrictionCoefficient: float = 0.1
@export var mudFrictionModificationFactor = 0.5
@export var groundedAngularDrag = 1.3
@export var airborneAngularDrag = 0.25
@export var deep_mud_snow_drag: float = 0.5
@export_range (0, 5.0, 0.01) var collisionEnergyFactor: float = 1.0
@export var handbrakeSidewaysFrictionRecoveryRate: float = 1.0
@export var handbrakeSidewaysGripCoefficient: float = 2.0
@export_group ("GFX Parameters")
@export var brakeLightMesh: Node3D
@export var BoostFlame1: GPUParticles3D
@export var BoostFlame2: GPUParticles3D
@export var idleEngineSoundVolumeCurve: Curve
@export var highEngineSoundVolumeCurve: Curve
@export var idleEngineAudioPitch = 1.0
@export var engineRPMFactor = 5.0
@export var minPitch = 0.3
@export var maxPitch = 2.2
@export var boostNoiseMinPitch = 1.0
@export var boostNoiseMaxPitch = 2.5
@export var idleEngineVolume = 0.3
@export var WOTEngineVolume = 1.0
@export var boosting_engine_pitch_increase: float = 0.25
@export var OverboostWarningFlames: GPUParticles3D
@export var explosionFlames: GPUParticles3D
@export var waterSplashParticles: GPUParticles3D
@export var spinner1: Node3D
@export var spinner2: Node3D
@export_group ("Combat Settings")
@export var VULNERABLE_RAM_TAKEDOWN_ENERGY_THRESHOLD: float = 2.5
@export var RAM_TAKEDOWN_ENERGY_THRESHOLD: float = 10
@export var STAMPEDE_MODE_RAM_TAKEDOWN_ENERGY_THRESHOLD: float = 5.0
@export_group ("Bike Only Parameters")
@export var atv_enabled: bool
@export var regular_collision_shape: CollisionShape3D
@export var wrecked_collision_shape: CollisionShape3D
@export var punch_controller: PunchController
@export var bikeBody: Node3D
@export var bikeSteeringColumn: Node3D
@export var characterModel: Node3D
@export_range (0.0, 1.0, 0.01) var bike_steer_column_rotation_adjust: float = 0.5
@export var steer_column_max_angle: float = 20.0
@export var steer_column_max_angle_airborne: float = 30.0
@export var airborne_steer_column_rot_speed = 3.0
@export var steer_column_rot_speed = 1.5
@export var max_lean_deg: float = 30.0
@export var lean_lerp_speed: float = 6.0
@export var slope_upright_bias: float = 0.8
@export var leaning_intensity_factor_curve: Curve
@export var OG_COM: Vector3
@export_category ("Deformation Settings")
@export var vehicleSkeletonController: GodotIK
@export var deform_radius: float = 0.35
@export var deform_strength: float = 0.015
@export var front_impact_deform_thresh = 0.5
@export var passenger_impact_deform_thresh = 0.8
@export var top_impact_deform_thresh = 0.8
var front_hinge_hit_counter: int
var rear_hinge_hit_counter: int
var left_hinge_hit_counter: int
var right_hinge_hit_counter: int
var top_hinge_hit_counter: int
@export_category ("Crush Bones")
@export var front_crush_bone_container: Node3D
@export var front_crush_bones_additional: Array[Node3D]
@export var rear_crush_bone_container: Node3D
@export var rear_crush_bones_additional: Array[Node3D]
@export var left_crush_bone_container: Node3D
@export var left_crush_bones_additional: Array[Node3D]
@export var right_crush_bone_container: Node3D
@export var right_crush_bones_additional: Array[Node3D]
@export var top_crush_bone_container: Node3D
@export var top_crush_bones_additional: Array[Node3D]
@export_category ("Detachables and Hinges")
@export var front_hinge_bone_container: Node3D
@export var rear_hinge_bone_container: Node3D
@export var left_hinge_bone_container: Node3D
@export var right_hinge_bone_container: Node3D
@export var top_hinge_bone_container: Node3D
var original_positions_front: Dictionary[Node3D, Vector3]
var original_positions_rear: Dictionary[Node3D, Vector3]
var original_positions_left: Dictionary[Node3D, Vector3]
var original_positions_right: Dictionary[Node3D, Vector3]
var original_positions_top: Dictionary[Node3D, Vector3]
var original_positions_bottom: Dictionary[Node3D, Vector3]
var original_hinge_rotations_front: Dictionary[GodotIKEffector, Vector3]
var original_hinge_rotations_rear: Dictionary[GodotIKEffector, Vector3]
var original_hinge_rotations_left: Dictionary[GodotIKEffector, Vector3]
var original_hinge_rotations_right: Dictionary[GodotIKEffector, Vector3]
var original_hinge_rotations_top: Dictionary[GodotIKEffector, Vector3]
var original_hinge_rotations_bottom: Dictionary[GodotIKEffector, Vector3]
@export_group ("Debugging Parameters")
@export var rb: RigidBody3D
@export var nextCPName: String
@export var vulnerable = false
@export var takedowns = 0
@export var boostTempFactor: float
@export var boostAirCoolingFactor: float
@export var boostTemp: float
@export var engineRPM: float
@export var currentGear: int
@export var current_race_progress: float = 0.0
@export var current_race_position: int = 1
@export var eliminated_from_race: bool = false
@export var no_gates_passed: int
@export var lives_left: int
@export var my_race_pos: int
@export var driving_in_slippery: bool
@export var driving_in_slowdown: bool
@export var driving_in_particle_override: bool
@export var currentMudFrictionModifier: float
@onready var vehicle_sounds: VehicleSoundsManager = $VehicleSounds
var engine_idle: VehicleSoundEffect
var engine_high: VehicleSoundEffect
var rev_limiter: VehicleSoundEffect
var boost_start: VehicleSoundEffect
var boost_loop: VehicleSoundEffect
var boost_alarm: VehicleSoundEffect
var dirt_skid: VehicleSoundEffect
var asphalt_skid: VehicleSoundEffect
var snow_skid: VehicleSoundEffect
var exhaust_crackle: VehicleSoundEffect
var gearshift_sound: VehicleSoundEffect
var crash_sound: VehicleSoundEffect
var explode_sound: VehicleSoundEffect
var water_splash_sound: VehicleSoundEffect
var horn_sound: VehicleSoundEffect
var punch_L: bool
var punch_R: bool
var reversing: bool
var airborne: bool
var idle_to_low_speed: bool
var low_speed_to_high_speed: bool
var stunting: bool:
	set(value):
		stunting = value
		if stunting == true:
			print("you performed a stunt/taunt; signal emitted")
			stunting_triggered.emit()
var bike_enabled: bool
var racePatchCurve: Curve3D
var backfired: bool = false
var engineRPM_last_frame: float
var desired_engine_high_volume: float
var desired_engine_low_volume: float
var total_distance_drifted: float
var total_times_wrecked: int
var throttle: float
var pitch_input: float
var steering: float
var boosting: bool = false
var handbraking: bool
var overBoosting: bool
var boost_charged_flag: bool
var originalSidewaysGripRear: float
var originalSidewaysGripFront: float
var OG_fwd_friction_front: float
var OG_fwd_friction_rear: float
var OG_maxGrip_front: float
var OG_maxGrip_rear: float
var OG_linear_drag: float
var OG_angular_drag: float
var current_vulnerability_time: float
var boostChargingTimer: float = 0.0
var airtime_monitor_timer: float = 0.0
var switched_to_continuous_CD: bool
var currentTree: SceneTree
var local_vehicle_pos: Vector3
var nameTagRef: driver_nametag
var axlebone_F_OG_pos: Vector3
var axlebone_R_OG_pos: Vector3
var numCPHit: int = 0
var curr_lap: int = 0:
	set(value):
		curr_lap = value
		if curr_lap == GlobalVariables.num_laps_race - 1 and not final_lap_triggered:
			final_lap.emit()
			final_lap_triggered = true
var race_pos_update_timer: float
var lap_score: float = 0.0
var cp_score: float = 0.0
var current_AI_difficulty: int
var current_rubberbandingPowerMultBehind: float
var current_rubberbandingPowerMultAhead: float
var character_model_disable_override: bool
var track_length: float
var new_roll: float
var new_roll_fork: float
var target_fork_angle: float
var bike_wrecked: bool
var bikeSteerColumnInitialBasis: Basis
var bikeSteerColumnInitialRot: Vector3
var bikeSteerColumnSteer: float
var currentVehicleMaterialReference: ShaderMaterial
var final_lap_triggered: bool
func switch_driver_model_gender(male: bool) -> void:
	if characterModel != null: characterModel.switch_driver_gender(male)
	switch_driver_gender.emit(male)
func destroy_chase_camera() -> void:
	if $Camera3D:
		$Camera3D.queue_free()
func blare_vehicle_horn(_horn_input: bool, _horn_volume: float = 1.5) -> void:
	if !horn_sound: return
	var horn_volume: float = _horn_volume if _horn_input else -100.0
	vehicle_sounds.set_looping_audio_volume(horn_sound, horn_volume)
func cache_all_vehicle_audio() -> void:
	vehicle_sounds._initialize_audio_player()
	engine_idle = vehicle_sounds.get_audio_file_from_library("engine_idle")
	engine_high = vehicle_sounds.get_audio_file_from_library("engine_high")
	rev_limiter = vehicle_sounds.get_audio_file_from_library("rev_limiter")
	boost_start = vehicle_sounds.get_audio_file_from_library("boost_start")
	boost_loop = vehicle_sounds.get_audio_file_from_library("boost_loop")
	boost_alarm = vehicle_sounds.get_audio_file_from_library("boost_alarm")
	dirt_skid = vehicle_sounds.get_audio_file_from_library("dirt_skid")
	asphalt_skid = vehicle_sounds.get_audio_file_from_library("asphalt_skid")
	snow_skid = vehicle_sounds.get_audio_file_from_library("snow_skid")
	exhaust_crackle = vehicle_sounds.get_audio_file_from_library("exhaust_crackle")
	gearshift_sound = vehicle_sounds.get_audio_file_from_library("gearshift_sound")
	crash_sound = vehicle_sounds.get_audio_file_from_library("crash_sound")
	explode_sound = vehicle_sounds.get_audio_file_from_library("explode_sound")
	water_splash_sound = vehicle_sounds.get_audio_file_from_library("water_splash")
	horn_sound = vehicle_sounds.get_audio_file_from_library("horn")
	vehicle_sounds.intitialize_audio_file(engine_high, -100.0)
	vehicle_sounds.intitialize_audio_file(engine_idle, -100.0)
	vehicle_sounds.intitialize_audio_file(rev_limiter, -100.0)
	vehicle_sounds.intitialize_audio_file(boost_loop, -100.0)
	vehicle_sounds.intitialize_audio_file(dirt_skid, -100.0)
	vehicle_sounds.intitialize_audio_file(asphalt_skid, -100.0)
	vehicle_sounds.intitialize_audio_file(horn_sound, -100.0)
func set_active_scene_camera3D() -> void:
	GlobalVariables.currentActiveCamera = get_viewport().get_camera_3d()
	print("CURRENT SCENE CAMERA ASSIGNED TO %s OWNED BY %s" % [GlobalVariables.currentActiveCamera.name, GlobalVariables.currentActiveCamera.editor_description])
func get_crush_bone_nodes() -> void:
	if characterModel: characterModel.visible = !character_model_disable_override
	if !front_crush_bone_container: return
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
	for point: Node3D in front_crush_bones_additional:
		original_positions_front[point] = point.position
	for point: Node3D in rear_crush_bones_additional:
		original_positions_rear[point] = point.position
	for point: Node3D in left_crush_bones_additional:
		original_positions_left[point] = point.position
	for point: Node3D in right_crush_bones_additional:
		original_positions_right[point] = point.position
	for point: Node3D in top_crush_bones_additional:
		original_positions_top[point] = point.position
	for hinge: GodotIKEffector in front_hinge_bone_container.get_children():
		hinge.hinge_enabled = false
		original_hinge_rotations_front[hinge] = hinge.rotation_degrees
	for hinge: GodotIKEffector in rear_hinge_bone_container.get_children():
		hinge.hinge_enabled = false
		original_hinge_rotations_rear[hinge] = hinge.rotation_degrees
	for hinge: GodotIKEffector in left_hinge_bone_container.get_children():
		hinge.hinge_enabled = false
		original_hinge_rotations_left[hinge] = hinge.rotation_degrees
	for hinge: GodotIKEffector in right_hinge_bone_container.get_children():
		hinge.hinge_enabled = false
		original_hinge_rotations_right[hinge] = hinge.rotation_degrees
	for hinge: GodotIKEffector in top_hinge_bone_container.get_children():
		hinge.hinge_enabled = false
		original_hinge_rotations_top[hinge] = hinge.rotation_degrees
func _change_driver_outfit(_outfit: Texture2D) -> void:
	if characterModel != null: characterModel._apply_custom_outfit(_outfit, (bike_enabled or atv_enabled))
	switch_driver_outfit.emit(_outfit)
func _apply_custom_livery(target_livery: Texture2D):
	if livery_meshes.size() <= 0:
		return
	if !bypass_livery_changing:
		currentVehicleMaterialReference = livery_meshes[0].mesh.surface_get_material(0).duplicate()
		currentVehicleMaterialReference.set_shader_parameter("albedo_texture", target_livery)
		for paintable_mesh: MeshInstance3D in livery_meshes:
			paintable_mesh.set_surface_override_material(0, currentVehicleMaterialReference)
			paintable_mesh.set_instance_shader_parameter("dirtiness", 0.0)
	if !characterModel: return
	if (!bike_enabled and !atv_enabled): return
	var all_children_driver_model: Array[Node] = GlobalVariables.get_all_children_recursive(characterModel as Node)
	if all_children_driver_model.size() <= 0: return
	for child: Node in all_children_driver_model:
		if child is MeshInstance3D:
			if child.mesh.surface_get_material(0) != null and child.mesh.surface_get_material(0) is ShaderMaterial:
				livery_meshes.append(child as MeshInstance3D)
				child.set_instance_shader_parameter("dirtiness", 0.0)
			else: continue
func apply_bodykit_preset(selected_bodykit_name: String):
	if bodykit_presets.is_empty():
		push_warning("%s has no bodykits assigned!")
		return
	for entry: VehicleBodykitEntry in bodykit_presets:
		var enabled: bool = entry.bodykit_ID == selected_bodykit_name
		for nodepath: NodePath in entry.bodykit_objects:
			var bodykit_object: Node3D = get_node(nodepath)
			bodykit_object.visible = enabled
func disable_character_model_visibility_override() -> void:
	character_model_disable_override = true;
func _bike_leaning(delta: float, speed_factor: float) -> void:
	var parent_up: Vector3 = global_transform.basis.y.normalized()
	if parent_up.dot(Vector3.UP) < 0.85 and parent_up.dot(Vector3.UP) >= 0.5 and not airborne and current_speed() >= 10.0:
		var forward: Vector3 = global_transform.basis.z.normalized()
		var up_proj: Vector3 = parent_up - forward * parent_up.dot(forward)
		var world_up_proj: Vector3 = Vector3.UP - forward * Vector3.UP.dot(forward)
		if up_proj.length_squared() > 0.01 and world_up_proj.length_squared() > 0.01:
			up_proj = up_proj.normalized()
			world_up_proj = world_up_proj.normalized()
			var angle:= atan2(forward.dot(up_proj.cross(world_up_proj)), up_proj.dot(world_up_proj))
			bikeBody.rotation.z = lerp_angle(bikeBody.rotation.z, angle, delta * slope_upright_bias)
	elif parent_up.dot(Vector3.UP) < 0.01 and (current_speed() < 10.0 or airborne) and not vehicleWrecked:
		if last_rival_racer:
			last_rival_racer._handle_takedown_notification_emission(last_rival_racer, self, "YOU WRECKED " + driverNickame + "! +1000 XP", "VENGEANCE IS YOURS! +1000 XP", last_rival_racer.driverNickame + "TOOK YOU DOWN!", 1000, "GET BACK AT EM'!")
		wreck_this_vehicle()
	elif speed_factor >= 0.01 and global_transform.basis.z.dot(linear_velocity.normalized()) > 0.01:
		var slidingVelocityFactor: float = global_transform.basis.x.normalized().dot(linear_velocity.normalized())
		var target_lean: float = deg_to_rad(max_lean_deg) * (steering + slidingVelocityFactor) * leaning_intensity_factor_curve.sample(speed_factor)
		new_roll = lerp_angle(bikeBody.rotation.z, target_lean, delta * lean_lerp_speed)
		_set_roll(new_roll, bikeBody, max_lean_deg)
	else:
		_set_roll(lerp_angle(bikeBody.rotation.z, 0.0, delta * lean_lerp_speed), bikeBody, max_lean_deg)
func _set_roll(z_roll: float, _transform: Node3D, maxAngle: float) -> void:
	_transform.rotation.z = clamp(z_roll, deg_to_rad(-maxAngle), deg_to_rad(maxAngle))
func _set_roll_y(y_roll: float, _transform: Node3D, maxAngle: float) -> void:
	_transform.rotation.y = clamp(y_roll, deg_to_rad(-maxAngle), deg_to_rad(maxAngle))
func vulnerability_trigger():
	current_vulnerability_time = VULNERABILITY_COUNTDOWN_TIME
	vulnerable = true
func get_livery_meshes() -> void:
	var all_children: Array[Node] = GlobalVariables.get_all_children_recursive(self as Node)
	if all_children.size() <= 0:
		push_warning("no children found on vehicle %s" %name)
		return
	for child: Node in all_children:
		if child is Node3D:
			if characterModel and child == characterModel: break
		if child is MeshInstance3D:
			if child.mesh.surface_get_material(0) != null and child.mesh.surface_get_material(0) is ShaderMaterial:
				livery_meshes.append(child as MeshInstance3D)
				child.set_instance_shader_parameter("dirtiness", 0.0)
			else:
				continue
func _ready():
	switched_to_continuous_CD = false
	boost_charged_flag = false
	boostChargingTimer = BOOST_CHARGING_DELAY
	boostAirCoolingFactor = 1.0
	boostTempFactor = 1.0
	OG_linear_drag = linear_damp
	OG_angular_drag = angular_damp
	final_lap_triggered = false
	total_times_wrecked = 0
	slingshot_used = true
	contact_monitor = true
	max_contacts_reported = 4
	OG_COM = center_of_mass
	disabledForCountdown = true
	$Camera3D.editor_description = "this camera belongs to %s" %driverName
	advance_path_follower_offset(5)
	race_pos_update_timer = RACE_POSITION_UPDATE_INTERVAL * randf()
	if (is_inside_tree()):
		currentTree = get_tree()
		rb = self
		racePathSpline = currentTree.get_first_node_in_group("TrackPath")
		var pre_load = preload("res://PROJECT_STAMPEDE_FILES/PREFABS/racer_path_follower_instance.tscn")
		var pathFollowInstance: PathFollow3D = pre_load.instantiate()
		pathFollowInstance.name += "_" + name;
		racePathSpline.add_child(pathFollowInstance)
		myRacePathFollower = pathFollowInstance
		local_vehicle_pos = (racePathSpline as Path3D).to_local(global_position)
		racePatchCurve = racePathSpline.get_curve()
		my_pos = racePatchCurve.get_closest_offset(local_vehicle_pos)
		my_pos_last_frame = my_pos
		td_particles = preload("res://PROJECT_STAMPEDE_FILES/PREFABS/PARTICLES/takedown_sparks.tscn")
		wreck_particles = preload("res://PROJECT_STAMPEDE_FILES/PREFABS/PARTICLES/heavy_impact_sparks.tscn")
		takedownParticles = td_particles.instantiate() as GPUParticles3D
		wreckedParticles = wreck_particles.instantiate() as GPUParticles3D
		add_child(takedownParticles)
		add_child(wreckedParticles)
		takedownParticles.global_position = global_position
		wreckedParticles.global_position = global_position
		takedownParticles.emitting = false
		wreckedParticles.emitting = false
		if AI_vehicle and override_livery:
			call_deferred("_apply_custom_livery", override_livery)
	else:
		print(name + " is not inside the current scene tree!")
	if waterSplashParticles: waterSplashParticles.visible = false
	configure_desired_layer_and_col_mask(GlobalVariables.environmentGeometryLayer, false, true)
	configure_desired_layer_and_col_mask(GlobalVariables.dynamicRigidbodyLayer, true, true)
	configure_desired_layer_and_col_mask(GlobalVariables.ghostObjectLayer, false, false)
	$Camera3D.current = not DestroyChaseCameraWhenAI
	originalSidewaysGripRear = RR.gripCoefficient
	originalSidewaysGripFront = FR.gripCoefficient
	OG_fwd_friction_front = FR.forwardGripCoefficient
	OG_fwd_friction_rear = RR.forwardGripCoefficient
	OG_maxGrip_front = FL.MaxGrip
	OG_maxGrip_rear = RR.MaxGrip
	currentGear = 0
	BoostFlame1.emitting = false
	BoostFlame2.emitting = false
	OverboostWarningFlames.emitting = false
	explosionFlames.emitting = false
	if axlebone_front:
		axlebone_F_OG_pos = axlebone_front.position
	if axlebone_rear:
		axlebone_R_OG_pos = axlebone_rear.position
	cache_all_vehicle_audio()
	if bikeBody or atv_enabled:
		bikeSteerColumnInitialBasis = bikeSteeringColumn.transform.basis
		bikeSteerColumnInitialRot = bikeSteeringColumn.rotation
		bike_enabled = (bikeBody != null) and !atv_enabled
		if punch_controller:
			punch_controller.punch_takedown_landed.connect(handle_punching_takedowns)
	initialize_trigger_detector_layers()
	$Area3D.connect("ai_waypoint_detected", handle_ai_waypoint_detection)
	$Area3D.connect("race_checkpoint_detected", handle_race_checkpoint_detection)
	$Area3D.connect("gate_chaser_waypoint_detected", handle_gate_chaser_waypoint_detection)
	$Area3D.connect("finishLineDetected", handle_lap_count_incrementing)
	$Area3D.connect("OOBzoneDetected", OOB_respawn)
	$Area3D.connect("driving_in_slippery", slippery_friction_modifier)
	$Area3D.connect("exited_slippery", exit_slippery_friction_modifier)
	$Area3D.connect("driving_in_slowdown", handle_entering_slowdown)
	$Area3D.connect("exited_slowdown", handle_exit_slowdown)
	$Area3D.connect("driving_in_boostcool", handle_entering_boostcool)
	$Area3D.connect("exited_boostcool", handle_exit_boostcool)
	$Area3D.connect("driving_in_boostheat", handle_entering_boostheat)
	$Area3D.connect("exited_boostheat", handle_exit_boostheat)
	$Area3D.connect("driving_in_particle_override", handle_enter_wheel_particle_override)
	$Area3D.connect("exited_particle_override", handle_exit_wheel_particle_override)
	$Area3D.body_entered.connect(start_ghost_mode_clipping)
	$Area3D.body_exited.connect(exit_ghost_mode_clipping)
	get_livery_meshes()
	call_deferred("get_crush_bone_nodes")
	numCPHit = 0
	curr_lap = 0
	lap_score = 0.0
	cp_score = 0.0
	track_length = racePatchCurve.get_baked_length()
	if not AI_vehicle:
		lives_left = GlobalVariables.startingLives
		if GlobalVariables.gate_chase_first_waypoint_in_scene:
			nextGateChaseWaypoint = GlobalVariables.gate_chase_first_waypoint_in_scene
	current_AI_difficulty = GlobalVariables.AI_difficulty
	if not GlobalVariables.current_gamemode == 5:
		if current_AI_difficulty < 1:
			current_rubberbandingPowerMultBehind = rubberbandingPowerMultBehind_EASY
			current_rubberbandingPowerMultAhead = rubberbandingPowerMultAhead
		elif current_AI_difficulty == 1:
			current_rubberbandingPowerMultBehind = rubberbandingPowerMultBehind_MEDIUM
			current_rubberbandingPowerMultAhead = rubberbandingPowerMultAhead * 1.25
		elif current_AI_difficulty == 2:
			current_rubberbandingPowerMultBehind = rubberbandingPowerMultBehind_HARD * 0.85
			current_rubberbandingPowerMultAhead = rubberbandingPowerMultAhead * 1.5
		elif current_AI_difficulty > 2:
			current_rubberbandingPowerMultBehind = rubberbandingPowerMultBehind_HARD
			current_rubberbandingPowerMultAhead = rubberbandingPowerMultAhead * 1.8
	else:
		current_rubberbandingPowerMultBehind = rubberbandingPowerMultBehind_BOSS
		current_rubberbandingPowerMultAhead = rubberbandingPowerMultAhead * 2.0
	current_rubberbandingPowerMultAhead = clamp(current_rubberbandingPowerMultAhead, 0.0, 1.0)
	pass
func handle_punching_takedowns(_RIVAL: VehicleController) -> void:
	if not _RIVAL.vehicleWrecked:
		_RIVAL.wreck_this_vehicle()
	_RIVAL.current_revenge_rival = self
	vehicleWrecked = false
	vulnerable = false
	_RIVAL.explodeVehicle(0.25, false, false, 0.0, false, true)
	takedowns += 1
	_handle_takedown_notification_emission(_RIVAL, _RIVAL, _RIVAL.driverNickame + " MET YOUR FIST! +1000 XP", "BRUTAL PAYBACK! +1000 XP", driverNickame + " PUNCHED YOU OFF!", 1000, "GET REVENGE ON " + _RIVAL.driverNickame)
func spawn_AI_nametag():
	var nameTagInstance = driverNametag.instantiate()
	nameTagRef = nameTagInstance as driver_nametag
	nameTagRef.set_name("Nametag")
	add_child(nameTagRef)
	nameTagRef.initializeText(driverName, favoriteColor)
	nameTagRef.visible = GlobalVariables.show_AI_nametags
	GlobalVariables.gamePaused.connect(nameTagRef.toggleNametagVisibility)
var STEP_MULTIPLIER: float
var CAMERA_DIST_MULTIPLIER: Array[float] = [2.0, -1.0, 3.0, 1.0, -3.0, -2.0]
func advance_path_follower_offset(delay: float):
	if AI_vehicle or not GlobalVariables.current_event_finished: return
	var timer = Timer.new()
	timer.wait_time = delay
	timer.autostart = true
	timer.connect("timeout", _STEP_ALONG_PATH)
	add_child(timer)
	pass
func _STEP_ALONG_PATH() -> void:
	STEP_MULTIPLIER = CAMERA_DIST_MULTIPLIER.pick_random()
func configure_desired_layer_and_col_mask(desired_Layer: int, set_to_desired_layer: bool, enable_collision_with_desired_layer: bool) -> void:
	set_collision_layer_value(desired_Layer, set_to_desired_layer)
	set_collision_mask_value(desired_Layer, enable_collision_with_desired_layer)
var delt = 0.0
var steerDeltL = 0.0
var steerDeltR = 0.0
var differentialL = 1.0
var differentialR = 1.0
var AIActivate_DEBUG: bool = false
var my_pos_last_frame: float
var my_pos: float
var nearest_node_pos: Vector3
var steering_last_frame: float
var current_race_progress_last_frame: float
var wrongway_timer: float = 0.0
var wrong_way: bool = false
var wrongway_respawn_complete: bool = false
var wrong_way_allowed: bool = false
func get_position_along_spline(_delta: float):
	race_pos_update_timer -= _delta
	if race_pos_update_timer <= 0.0:
		local_vehicle_pos = (racePathSpline).to_local(global_position)
		my_pos = racePatchCurve.get_closest_offset(local_vehicle_pos)
		myRacePathFollower.progress = my_pos
		if wrong_way_allowed:
			if (my_pos - my_pos_last_frame) < -0.05:
				wrongway_timer += _delta * 2.0
				if wrongway_timer >= 0.2:
					wrong_way = true
				if wrongway_timer >= 3.0 and not wrongway_respawn_complete:
					respawn_and_align_vehicle()
					wrongway_respawn_complete = true
			else:
				wrong_way = false
				wrongway_respawn_complete = false
				if wrongway_timer > 0.0:
					wrongway_timer -= _delta * 5.0
		else:
			wrong_way = false
		if (my_pos < my_pos_last_frame) and (my_pos_last_frame - my_pos) > track_length * 0.95 and not wrong_way:
			lap_score += 1.0
		current_race_progress = lap_score * track_length + my_pos
		my_race_progress.emit(current_race_progress)
		race_pos_update_timer += RACE_POSITION_UPDATE_INTERVAL
	pass
func initialize_trigger_detector_layers() -> void:
	$Area3D.set_collision_layer_value(GlobalVariables.ghostTriggerCollider, true)
	$Area3D.set_collision_layer_value(GlobalVariables.environmentGeometryLayer, false)
	$Area3D.set_collision_layer_value(GlobalVariables.dynamicRigidbodyLayer, false)
	$Area3D.set_collision_layer_value(GlobalVariables.ghostObjectLayer, false)
	$Area3D.set_collision_mask_value(GlobalVariables.environmentGeometryLayer, true)
	$Area3D.set_collision_mask_value(GlobalVariables.dynamicRigidbodyLayer, true)
	$Area3D.set_collision_mask_value(GlobalVariables.ghostObjectLayer, true)
var boostSurge: bool = false;
var overboostTimer: float = 0.0
var AI_respawn_timer = 0.0
var gearShiftTimer: float = 0.0
var shiftingGears: bool
var current_rpm_factor: float = 0.0
var vulnerability_forcing_timer = 0.0
var target_steering: float = 0.0
var desiredEnginePitch: float
var teleport_wait_timer: float = 0.0
var can_teleport_again: bool
var distToPlayer: float
var ghost_mode: bool
var ghost_timer_active: bool
var ghost_timer: float
var damage_repair_eligible: bool = false
func respawn_and_align_vehicle():
	angular_velocity = Vector3.ZERO
	explosionFlames.visible = false
	vehicleWrecked = false
	vulnerable = false
	ghost_mode = true
	vulnerability_forcing_timer = 0.0
	current_vulnerability_time = 0.0
	center_of_mass = OG_COM
	if damage_repair_eligible:
		repair_body_deformation(original_positions_front, original_hinge_rotations_front)
		repair_body_deformation(original_positions_rear, original_hinge_rotations_rear)
		repair_body_deformation(original_positions_left, original_hinge_rotations_left)
		repair_body_deformation(original_positions_right, original_hinge_rotations_right)
		repair_body_deformation(original_positions_top, original_hinge_rotations_top)
		repair_all_wheel_damage()
		front_hinge_hit_counter = 0
		rear_hinge_hit_counter = 0
		left_hinge_hit_counter = 0
		right_hinge_hit_counter = 0
		top_hinge_hit_counter = 0
		damage_repair_eligible = false
	configure_desired_layer_and_col_mask(GlobalVariables.dynamicRigidbodyLayer, false, false)
	configure_desired_layer_and_col_mask(GlobalVariables.ghostObjectLayer, true, false)
	if characterModel:
		characterModel.visible = true
		characterModel.reset_ragdoll()
		if bike_enabled:
			regular_collision_shape.disabled = false
			wrecked_collision_shape.disabled = true
	currentDirtAccumulated = 0.0
	if nextWaypoint == null or nextWaypoint.lastNode == null:
		return
	var fwd_dir: Vector3 = global_transform.basis.z.normalized()
	var new_transform: Transform3D = Transform3D()
	if (AI_vehicle and nextWaypoint.AI_repoTo_ThisPoint) or nextWaypoint.repoToThisPoint:
		fwd_dir = (nextWaypoint.nextNode.global_transform.origin - nextWaypoint.global_transform.origin).normalized()
		new_transform.origin = nextWaypoint.global_position + Vector3.UP * 2.0
	else:
		fwd_dir = (nextWaypoint.global_transform.origin - nextWaypoint.lastNode.global_transform.origin).normalized()
		new_transform.origin = nextWaypoint.lastNode.global_position + Vector3.UP * 2.0
	if fwd_dir.length_squared() > 0.9:
		new_transform.basis = Basis.looking_at(-fwd_dir, Vector3.UP)
		global_transform = new_transform
		if (nextWaypoint and nextWaypoint.AI_slingshotForce > 1.0):
			apply_central_impulse(fwd_dir.normalized() * nextWaypoint.AI_slingshotForce * mass)
	pass
var flash_time: float = 0.0
var flash_frequency: float = 0.0
func _handle_ghost_mode(_delta: float):
	flash_frequency = lerp(flash_frequency, 50.0, _delta * 2.5)
	flash_time = sin(flash_frequency * Time.get_ticks_msec() / 1000.0)
	self.visible = (flash_time > 0.0)
	if not clipping_rigidbody:
		ghost_timer += _delta
	else:
		ghost_timer = 0.0
		return
	if ghost_timer >= GHOST_MODE_COOLDOWN:
		configure_desired_layer_and_col_mask(GlobalVariables.dynamicRigidbodyLayer, true, true)
		configure_desired_layer_and_col_mask(GlobalVariables.ghostObjectLayer, false, false)
		self.visible = true
		ghost_timer = 0.0
		ghost_mode = false
		flash_frequency = 0.0
	pass
func _handle_bike_anims():
	airborne = not RL.grounded and not RR.grounded
	idle_to_low_speed = current_speed() >= 5.0 or drift_mode
	low_speed_to_high_speed = current_speed() >= 40.0
	pass
var steer_disruption_timer: float
var currentDirtAccumulated: float
var pitch_modifier: float
func handle_boost_effects(delta: float):
	if (not GlobalVariables.game_paused and not disabledForCountdown and not boost_charged_flag):
		if boostChargingTimer >= 0.0:
			charging_boost.emit(boostChargingTimer)
			boostChargingTimer -= delta
		else:
			boostAvailable.emit()
			boost_charged_flag = true
	BoostFlame1.emitting = boosting or backfired
	BoostFlame2.emitting = boosting or backfired
	overBoosting = boosting and boostTemp > 99
	if (boosting):
		boostTemp += delta * 10.0 * (boostTempFactor + 0.25)
		if (boostSurge == false):
			boostTemp += 6 * boostTempFactor
			boostSurge = true;
		if (boostTemp >= 99):
			overboostTimer += delta
			if (overboostTimer > overboostTimeLimit && not vehicleWrecked):
				explodeVehicle(1.0, true, true, mass * EXPLOSION_BOOST_FACTOR, true, true, Vector3.ZERO, true)
		else:
			overboostTimer = 0.0
	else:
		boostTemp -= delta * 6.0 / boostTempFactor / boostAirCoolingFactor
		boostSurge = false
	boostTemp = clamp(boostTemp, 0.001, 100.0)
	OverboostWarningFlames.emitting = (boostTemp > 90.0)
	if boostTemp > 90.0 and boosting: reaching_critical_boost.emit(boostTemp)
	vehicle_sounds.toggle_intermittent_looping_audio(boosting, boost_start, 2.5, 1.0)
	vehicle_sounds.set_looping_audio_volume(boost_loop, linear_to_db(boostTemp / 100.0))
	vehicle_sounds.set_looping_audio_pitch(boost_loop, lerp(boostNoiseMinPitch, boostNoiseMaxPitch, abs(boostTemp) / 100.0))
	vehicle_sounds.toggle_intermittent_looping_audio(boosting and boostTemp >= 99, boost_alarm, 1.0, 0.85)
func handle_engine_audio(delta: float):
	var avgPowerWheelRPM: float = abs( (RL.get_RPM() + RR.get_RPM()) / 2.0)
	if not vehicleWrecked:
		if not handbraking and not drift_mode and not disabledForCountdown:
			if (abs(throttle) > 0.01):
				current_rpm_factor = engineRPMFactor + (currentGear * 0.5)
			else:
				current_rpm_factor = engineRPMFactor / 1.5
			delt = 0.0
			var gear_factor: float = RPM_DROP_FACTOR * currentGear + 1.0
			engineRPM = lerp(engineRPM, clamp( ( (abs(avgPowerWheelRPM) * current_rpm_factor) + idleRPM) / gear_factor, idleRPM, maxRPM), delta * 10)
		else:
			if (abs(throttle) > 0.1):
				delt = 15.0 * abs(throttle)
				engineRPM = lerp(engineRPM, lerp(idleRPM, maxRPM, abs(throttle)), delta * delt)
			else:
				delt = 0.5
				engineRPM = clamp(lerp(engineRPM, idleRPM, delta * delt), idleRPM, maxRPM)
	else:
		engineRPM = 0.0
	if engineRPM > (maxRPM * 0.8) and (engineRPM - engineRPM_last_frame) < -0.01 and not backfired and abs(throttle) < 0.01:
		vehicle_sounds.play_one_shot_audio(exhaust_crackle, 3.0, 1.0)
		backfired = true
	else: backfired = false
	desiredEnginePitch = max(lerp(desiredEnginePitch, lerp(minPitch, maxPitch, engineRPM / maxRPM), delta * RPM_SMOOTHNESS_FACTOR), 0.0)
	desired_engine_high_volume = clamp(highEngineSoundVolumeCurve.sample(engineRPM / maxRPM), idleEngineVolume, WOTEngineVolume)
	desired_engine_low_volume = idleEngineSoundVolumeCurve.sample(clamp(engineRPM / maxRPM, 0.0, 1.0))
	vehicle_sounds.set_looping_audio_volume(engine_idle, desired_engine_low_volume)
	vehicle_sounds.set_looping_audio_pitch(engine_idle, lerp(idleEngineAudioPitch, maxPitch, engineRPM / maxRPM))
	if boosting:
		pitch_modifier = lerp(pitch_modifier, boosting_engine_pitch_increase, delta * 2.5)
	else:
		pitch_modifier = lerp(pitch_modifier, 0.0, delta * 2.5)
	vehicle_sounds.set_looping_audio_pitch(engine_high, desiredEnginePitch + pitch_modifier)
	vehicle_sounds.set_looping_audio_pitch(rev_limiter, desiredEnginePitch + pitch_modifier)
	if (desiredEnginePitch < maxPitch - 0.01):
		vehicle_sounds.set_looping_audio_volume(rev_limiter, lerp(desired_engine_high_volume, -100.0, delta * 10.0))
		if not shiftingGears:
			if (throttle > 0.01 and not reversing) or (reversing and throttle < -0.01):
				vehicle_sounds.set_looping_audio_volume(engine_high, desired_engine_high_volume)
			else:
				vehicle_sounds.set_looping_audio_volume(engine_high, lerp(desired_engine_high_volume, -50.0, delta * 10.0))
		else:
			vehicle_sounds.set_looping_audio_volume(engine_high, lerp(desired_engine_high_volume, lerp(WOTEngineVolume, -10.0, abs(throttle)), delta * GEARSHIFT_ENGINE_VOLUME_ROLLOFF_FACTOR))
	elif throttle > 0.1:
		if not shiftingGears:
			vehicle_sounds.set_looping_audio_volume(rev_limiter, lerp(desired_engine_high_volume, WOTEngineVolume, abs(throttle)))
			vehicle_sounds.set_looping_audio_volume(engine_high, lerp(desired_engine_high_volume, -100.0, delta * GEARSHIFT_ENGINE_VOLUME_ROLLOFF_FACTOR))
		else:
			vehicle_sounds.set_looping_audio_volume(engine_high, lerp(desired_engine_high_volume, -10.0, delta * GEARSHIFT_ENGINE_VOLUME_ROLLOFF_FACTOR))
			vehicle_sounds.set_looping_audio_volume(rev_limiter, lerp(desired_engine_high_volume, lerp(WOTEngineVolume, -100.0, abs(throttle)), delta * GEARSHIFT_ENGINE_VOLUME_ROLLOFF_FACTOR))
	else:
		vehicle_sounds.set_looping_audio_volume(engine_high, lerp(desired_engine_high_volume, -10.0, delta * GEARSHIFT_ENGINE_VOLUME_ROLLOFF_FACTOR))
		vehicle_sounds.set_looping_audio_volume(rev_limiter, lerp(desired_engine_high_volume, -100.0, delta * 10.0))
func handle_wheel_audio(delta: float):
	if FL.grounded and current_speed() >= 5.0:
		var lateral_slip_dot_raw: float = abs(global_transform.basis.x.dot(linear_velocity.normalized()))
		if FL.current_collision_layer_detected == GlobalVariables.dustLayer:
			vehicle_sounds.set_looping_audio_volume(asphalt_skid, -100.0, 1.0)
			var dirt_sound_velocity_contribution = lerp(0.001, 1.0, current_speed() / topSpeed)
			vehicle_sounds.set_looping_audio_volume(dirt_skid, lerp(-10.0, 1.5, (dirt_sound_velocity_contribution + lateral_slip_dot_raw * 2.5) * 0.5))
		elif FL.current_collision_layer_detected == GlobalVariables.asphaltLayer:
			vehicle_sounds.set_looping_audio_volume(dirt_skid, -100.0, 1.0)
			vehicle_sounds.set_looping_audio_volume(asphalt_skid, lerp(-10.0, 1.5, lateral_slip_dot_raw * 2.5))
	else:
		vehicle_sounds.set_looping_audio_volume(asphalt_skid, -100.0, 1.0)
		vehicle_sounds.set_looping_audio_volume(dirt_skid, -100.0, 1.0)
var air_cooling_signal_emitted: bool
var stopped_air_cooling_signal_emitted: bool
signal stopped_air_cooling
func handle_in_air_behavior(delta: float):
	if disabledForCountdown: return
	if not RL.grounded and not RR.grounded and abs(throttle) <= 0.001 and not boosting:
		boostAirCoolingFactor = BOOST_AIR_COOLING_FACTOR
		if !air_cooling_signal_emitted:
			entered_air_cooling.emit()
			air_cooling_signal_emitted = true
		stopped_air_cooling_signal_emitted = false
		angular_damp = lerp(angular_damp, airborneAngularDrag, delta * 2.0)
	else:
		boostAirCoolingFactor = 1.0
		angular_damp = lerp(angular_damp, groundedAngularDrag, delta)
		if !stopped_air_cooling_signal_emitted:
			stopped_air_cooling_signal_emitted = true
			stopped_air_cooling.emit()
		air_cooling_signal_emitted = false
func handle_input_validation(delta: float):
	if not disableInputs and not vehicleWrecked:
		if abs(steering) > 0.01:
			if sign(steering) < 0:
				differentialL = lerp(1.0, differentialFactor, abs(steering))
				differentialR = lerp(1.0, 1.0 + (1 - differentialFactor), abs(steering))
			elif sign(steering) > 0:
				differentialL = lerp(1.0, 1.0 + (1 - differentialFactor), abs(steering))
				differentialR = lerp(1.0, differentialFactor, abs(steering))
			else:
				differentialL = 1.0
				differentialR = 1.0
		else:
			differentialL = 1.0
			differentialR = 1.0
		if vulnerable and rival_racer == null:
			current_vulnerability_time -= delta
			if current_vulnerability_time <= 0.0:
				vulnerable = false
	elif (vehicleWrecked and not AI_vehicle and not eliminated_from_race):
		throttle *= 0.0
		steering *= 0.0
		handbraking = true
		boosting = false
	elif (vehicleWrecked and AI_vehicle and not eliminated_from_race):
		throttle *= 0.0
		steering *= 0.0
		handbraking = true
		boosting = false
		if (AI_respawn_timer <= AI_RESPAWN_TIME_LIMIT):
			AI_respawn_timer += delta
		else:
			print("%s respawned because they crashed!" %driverNickame)
			respawn_and_align_vehicle()
			boostTemp = 0
			if (explodeSound):
				explosionFlames.visible = true
				explosionFlames.emitting = false
				explodeSound.playing = false
			AI_respawn_timer = 0.0
	else:
		throttle *= 0.0
		steering *= 0.0
		AI_respawn_timer = 0.0
		handbraking = false
		boosting = false
	steering = clamp(steering, -1.0, 1.0)
func handle_gearshifting(delta: float):
	if current_speed() >= gearRatios[currentGear] and currentGear < gearRatios.size() - 1 and abs(throttle) > 0.01 and not reversing:
		shiftingGears = true
		gearShiftTimer += delta
		vehicle_sounds.play_one_shot_audio(gearshift_sound, -5.0, 1.0)
		if gearShiftTimer >= GEAR_SHIFT_DELAY * abs(throttle):
			currentGear += 1
	elif current_speed() <= gearRatios[currentGear - 1] and currentGear > 1 and abs(throttle) <= 0.01:
		shiftingGears = false
		currentGear -= 1
		gearShiftTimer = 0.0
	elif current_speed() <= gearRatios[0] and currentGear == 1 and abs(throttle) <= 0.01 and not reversing:
		shiftingGears = false
		currentGear = 0
		gearShiftTimer = 0.0
	else:
		shiftingGears = false
		gearShiftTimer = 0.0
		currentGear = clamp(currentGear, 0, gearRatios.size() - 1)
var current_godotik_controller_state: bool
var dist_to_active_camera: float
func _process(delta):
	if spinner1 and spinner2:
		spinner1.rotate_object_local(Vector3.UP, delta * 20.0)
		spinner2.rotate_object_local(Vector3.UP, delta * 20.0)
	if axlebone_front:
		var avg_height: float = (FL.WheelModel.position.y + FR.WheelModel.position.y) * 0.5
		axlebone_front.position.x = axlebone_F_OG_pos.x
		axlebone_front.position.y = avg_height
		axlebone_front.position.z = axlebone_F_OG_pos.z
	if axlebone_rear:
		var avg_height: float = (RL.WheelModel.position.y + RR.WheelModel.position.y) * 0.5
		axlebone_rear.position.x = axlebone_R_OG_pos.x
		axlebone_rear.position.y = avg_height
		axlebone_rear.position.z = axlebone_R_OG_pos.z
	if brakeLightMesh:
		brakeLightMesh.visible = throttle < -0.05
	if vehicleSkeletonController and AI_vehicle and GlobalVariables.currentActiveCamera:
		dist_to_active_camera = (GlobalVariables.currentActiveCamera.global_position - global_position).length_squared()
		if dist_to_active_camera >= GlobalVariables.far_away_vehicle_skeleton_culling_distance_squared and vehicleSkeletonController.active == true:
			print("%s is no longer updating their vehicle skeleton" %driverNickame)
			vehicleSkeletonController.active = false
		elif dist_to_active_camera < GlobalVariables.far_away_vehicle_skeleton_culling_distance_squared and vehicleSkeletonController.active == false:
			print("%s is has resumed updating their vehicle skeleton" %driverNickame)
			vehicleSkeletonController.active = not vehicleSkeletonController.active
		if characterModel:
			if dist_to_active_camera >= GlobalVariables.far_away_driver_model_culling_distance_squared and characterModel.animation_player.active == true:
				print("%s driver model is culled" %driverNickame)
				characterModel.animation_player.active = false
				if !bike_enabled and !atv_enabled:
					characterModel.visible = false
			elif dist_to_active_camera < GlobalVariables.far_away_driver_model_culling_distance_squared and characterModel.animation_player.active == false:
				print("%s driver model is visible" %driverNickame)
				characterModel.animation_player.active = true
				if !bike_enabled and !atv_enabled and !character_model_disable_override:
					characterModel.visible = true
	if livery_meshes.size() > 0 and not vehicleWrecked:
		if FL.grounded and FR.grounded and not boost_cooling and FL.current_collision_layer_detected == GlobalVariables.dustLayer and current_speed() > 10.0:
			currentDirtAccumulated += delta * current_speed() / topSpeed * DIRT_ACCUMULATION_FACTOR
		elif boost_cooling:
			currentDirtAccumulated -= delta * 0.25
		currentDirtAccumulated = clamp(currentDirtAccumulated, 0.0, 1.0)
		for paintable_mesh: MeshInstance3D in livery_meshes:
			paintable_mesh.set_instance_shader_parameter("dirtiness", currentDirtAccumulated)
	if nameTagRef:
		nameTagRef.global_transform.origin = global_transform.origin + Vector3.UP * 2.0
	if eliminated_from_race:
		disableInputs = true
	pass
func explodeVehicle(strengthFactor: float, spawnFireball: bool, launchForward: bool = false, _launchStrength: float = 0.0, spawn_crash_particles: bool = false, spawn_takedown_particles: bool = false, particleSpawnLocation: Vector3 = Vector3.ZERO, detach_body_parts: bool = false):
	apply_central_impulse(global_basis.y.normalized() * 10000 * strengthFactor * mass / 1000.0)
	apply_torque_impulse(global_basis.z.normalized() * strengthFactor * 25000 + global_basis.x.normalized() * randi_range(-1, 1) * 20000)
	if launchForward:
		apply_central_impulse(global_basis.z.normalized() * strengthFactor)
	if spawn_crash_particles and not wreckedParticles.emitting:
		wreckedParticles.restart()
	else: wreckedParticles.emitting = false
	if spawn_takedown_particles and not takedownParticles.emitting:
		takedownParticles.restart()
	else: takedownParticles.emitting = false
	if particleSpawnLocation != Vector3.ZERO:
		wreckedParticles.global_position = particleSpawnLocation
		takedownParticles.global_position = particleSpawnLocation
	wreck_this_vehicle()
	if (vehicleWrecked and spawnFireball):
		explosionFlames.emitting = true
		explosionFlames.visible = true
		vehicle_sounds.play_one_shot_audio(explode_sound, 4.0, 1.0)
	if detach_body_parts:
		for hinge: GodotIKEffector in original_hinge_rotations_right.keys():
			right_hinge_hit_counter += 1
			if !hinge.hinge_enabled:
				hinge.hinge_enabled = true;
			if right_hinge_hit_counter >= 2:
				hinge.scale = Vector3.ONE * 0.001
		for hinge: GodotIKEffector in original_hinge_rotations_left.keys():
			left_hinge_hit_counter += 1
			if !hinge.hinge_enabled:
				hinge.hinge_enabled = true;
			if left_hinge_hit_counter >= 2:
				hinge.scale = Vector3.ONE * 0.001
		for hinge: GodotIKEffector in original_hinge_rotations_front.keys():
			front_hinge_hit_counter += 2
			if !hinge.hinge_enabled:
				hinge.hinge_enabled = true;
			if front_hinge_hit_counter >= 4:
				hinge.scale = Vector3.ONE * 0.001
		for hinge: GodotIKEffector in original_hinge_rotations_rear.keys():
			rear_hinge_hit_counter += 1
			if !hinge.hinge_enabled:
				hinge.hinge_enabled = true;
			if rear_hinge_hit_counter >= 3:
				hinge.scale = Vector3.ONE * 0.001
	pass
var rival_racer: VehicleController = null
var last_rival_racer: VehicleController = null
var most_recent_takedown_rival: VehicleController
var current_revenge_rival: VehicleController
func find_VC_ancestor(node: Node) -> VehicleController:
	while node != null:
		if node is VehicleController:
			return node
		node = node.get_parent()
	return null
var current_speed_last_frame: float = 0.0
var vel_along_col_normal_fraction_shifted_last_frame: float = 0.0
var decel: float = 0.0
var slingshot_used: bool
var drift_mode: bool
var drift_mode_start_trigger: bool
var vel_dot_shifted_01: float
var bodyVelocityRelativeDir: float
var currentSteer: float
var wheels_on_ground_buffer_timer: float
var wheels_on_ground: bool
func start_drift_mode_trigger_cooldown():
	drift_mode_start_trigger = true
	await get_tree().create_timer(0.1).timeout
	drift_mode_start_trigger = false
var all_wheels_grounded_last_frame: bool
func switch_to_continuous_cd(delta: float):
	if current_speed() < 50.0: return
	if FL.grounded and FR.grounded and RL.grounded and RR.grounded:
		airtime_monitor_timer = 0.0
		if switched_to_continuous_CD:
			wait_to_disable_continuous_CD()
			switched_to_continuous_CD = false
		all_wheels_grounded_last_frame = true
		return
	airtime_monitor_timer += delta
	if airtime_monitor_timer >= AIRTIME_CONTINUOUS_COLLISION_MONTITOR_WAIT_TIME and not continuous_cd:
		switched_to_continuous_CD = true
		continuous_cd = true
func wait_to_disable_continuous_CD() -> void:
	continuous_cd = true
	await get_tree().create_timer(0.5, true, false, false).timeout
	continuous_cd = false
func _handle_handlebar_rotation(delta: float, speed_factor: float) -> void:
	if not FL.grounded and not FR.grounded:
		bikeSteerColumnSteer = lerp(bikeSteerColumnSteer, steer_column_max_angle_airborne * steering, airborne_steer_column_rot_speed * delta)
	else:
		if !atv_enabled:
			bikeSteerColumnSteer = lerp(bikeSteerColumnSteer, currentSteer * steer_column_max_angle * bike_steer_column_rotation_adjust * steering * speed_factor, steer_column_rot_speed * delta)
		else:
			bikeSteerColumnSteer = lerp(bikeSteerColumnSteer, steer_column_max_angle * steering, steer_column_rot_speed * delta)
	var target_rad: float = deg_to_rad(-bikeSteerColumnSteer)
	bikeSteeringColumn.basis = bikeSteerColumnInitialBasis.rotated(bikeSteerColumnInitialBasis.y, target_rad)
func _physics_process(delta: float):
	handle_engine_audio(delta)
	handle_wheel_audio(delta)
	handle_boost_effects(delta)
	switch_to_continuous_cd(delta)
	handle_in_air_behavior(delta)
	handle_input_validation(delta)
	handle_gearshifting(delta)
	if FR.grounded and FL.grounded:
		currentMudFrictionModifier = mudFrictionModificationFactor if driving_in_slippery else 1.0
		linear_damp = lerp(linear_damp, deep_mud_snow_drag, delta * 3.0) if driving_in_slowdown else lerp(linear_damp, OG_linear_drag, delta * 10.0)
		if driving_in_particle_override and waterSplashParticles:
			waterSplashParticles.amount_ratio = (clamp(linear_velocity.length_squared() / 100.0, 0.0, 1.0)) if waterSplashParticles.emitting else 0.0
	else:
		if waterSplashParticles:
			waterSplashParticles.amount_ratio = 0.0
		currentMudFrictionModifier = 1.0
		linear_damp = lerp(linear_damp, OG_linear_drag, delta * 10.0)
	if (racePathSpline):
		get_position_along_spline(delta);
	var speed_factor: float = clamp(current_speed() / topSpeed, 0.0, 1.0)
	if ghost_mode:
		_handle_ghost_mode(delta)
	if bikeBody:
		_bike_leaning(delta, speed_factor)
	if bikeBody or atv_enabled:
		_handle_bike_anims()
		_handle_handlebar_rotation(delta, speed_factor)
	var currentUp: Vector3 = global_transform.basis.y.normalized()
	var targetUp: Vector3 = Vector3.UP
	bodyVelocityRelativeDir = global_transform.basis.z.dot(linear_velocity.normalized())
	reversing = (bodyVelocityRelativeDir <= -0.01 and throttle < -0.01)
	var boostingTorque: float
	if boosting:
		boostingTorque = (maxTorque * boostPowerMultiplier)
	else:
		boostingTorque = 0.0
	var currentTorque: float = (maxTorque + boostingTorque) * abs(throttle)
	currentSteer = lerp(maxSteerAngle, minSteerAngle, current_speed() * speedSteerFactor / topSpeed)
	if (FL.grounded and FR.grounded):
		wheels_on_ground_buffer_timer = WHEELS_ON_GROUND_BUFFER_TIME
		wheels_on_ground = true
	else:
		wheels_on_ground_buffer_timer -= delta
		if wheels_on_ground_buffer_timer <= 0.0:
			wheels_on_ground = false
	if not FL.grounded and not FR.grounded and not RL.grounded and not RR.grounded and not vehicleWrecked:
		var cross: Vector3 = currentUp.cross(targetUp)
		var torque: Vector3 = cross.normalized() * GyroscopeStrength
		apply_torque(torque)
		apply_torque(global_transform.basis.y * GyroscopeStrength * -steering)
		apply_torque(global_transform.basis.x * pitch_input * GyroscopeStrength * pitch_strength)
	elif not vehicleWrecked:
		if (not reversing and not handbraking and throttle > 0.5 and drift_mode):
			apply_torque(global_transform.basis.y * turnTorqueAssist * -steering)
		apply_central_force(-global_transform.basis.y * Downforce)
	FL.set_steer_agnle(currentSteer * steering)
	FR.set_steer_agnle(currentSteer * steering)
	if (current_speed() > MIN_DRIFTING_SPEED) and (wheels_on_ground):
		var velocity_fwd_dot: float = global_transform.basis.z.dot(linear_velocity.normalized())
		vel_dot_shifted_01 = (velocity_fwd_dot + 1.0) * 0.5
		var drift_mode_cond1: bool = abs(steering) >= 0.1 and drift_mode_start_trigger
		if (drift_mode_cond1) and not drift_mode:
			print("drift mode engaged!")
			drift_mode = true
			drift_mode_active.emit()
		elif drift_mode and abs(vel_dot_shifted_01) > DRIFT_DOT_THRESHOLD and not handbraking and abs(steering_last_frame - steering) < 0.05 and abs(steering) < 0.1:
			print("exited drift mode")
			drift_mode_exited.emit()
			drift_mode = false
	else:
		if drift_mode:
			drift_mode_exited.emit()
		drift_mode = false
	if throttle > 0.01 and current_speed() < topSpeed and not disabledForCountdown and not current_speed() >= (gearRatios[currentGear] + 5.0):
		if not handbraking:
			if (FourWD):
				FL._add_torque(currentTorque * differentialL, 1)
				FR._add_torque(currentTorque * differentialR, 1)
			RL._add_torque(currentTorque * differentialL, 1)
			RR._add_torque(currentTorque * differentialR, 1)
	elif throttle < -0.01 and current_speed() > 0.1 and not reversing and not disabledForCountdown:
		FL._add_torque(maxBrakeForce * differentialR, -1)
		FR._add_torque(maxBrakeForce * differentialL, -1)
	elif throttle < -0.01 and reversing and current_speed() < gearRatios[0] and not disabledForCountdown:
		shiftingGears = false
		if not handbraking:
			RL._add_torque(currentTorque * reversingTorqueRatio, -1)
			RR._add_torque(currentTorque * reversingTorqueRatio, -1)
	elif throttle > -0.01 and throttle < 0.01 and current_speed() > 2.0 and not disabledForCountdown:
		FL._add_torque(0.0, 1)
		FR._add_torque(0.0, 1)
		RL._add_torque(0.0, 1)
		RR._add_torque(0.0, 1)
	else:
		FL._add_torque(0.0, 1)
		FR._add_torque(0.0, 1)
		RL._add_torque(-maxBrakeForce * 0.25 * sign(bodyVelocityRelativeDir), 1)
		RR._add_torque(-maxBrakeForce * 0.25 * sign(bodyVelocityRelativeDir), 1)
	if current_speed() > 0.01 and not disabledForCountdown:
		if (drift_mode and not handbraking and max(0.0, throttle) >= 0.5) and (FL.grounded or FR.grounded):
			var inverseSpeedDelta: float = lerp(1.0, 0.0, current_speed() / topSpeed)
			var throttle_pos = max(0, throttle)
			apply_central_force( (1 - vel_dot_shifted_01) * global_transform.basis.z * driftForwardBoost * inverseSpeedDelta * lerp(throttle_pos, max(0.0, throttle), get_process_delta_time() * 10.0))
			FL.forwardGripCoefficient = driftingForwardFrictionCoefficient
			FR.forwardGripCoefficient = driftingForwardFrictionCoefficient
			RL.forwardGripCoefficient = driftingForwardFrictionCoefficient
			RR.forwardGripCoefficient = driftingForwardFrictionCoefficient
			FL.MaxGrip = driftingTireFrictionForceF * currentMudFrictionModifier
			FR.MaxGrip = driftingTireFrictionForceF * currentMudFrictionModifier
			RL.MaxGrip = driftingTireFrictionForceR * currentMudFrictionModifier
			RR.MaxGrip = driftingTireFrictionForceR * currentMudFrictionModifier
		else:
			FL.forwardGripCoefficient = OG_fwd_friction_front
			FR.forwardGripCoefficient = OG_fwd_friction_front
			if AI_vehicle and GlobalVariables.player_race_pos < my_race_pos:
				FL.MaxGrip = OG_maxGrip_front * current_rubberbandingPowerMultBehind * currentMudFrictionModifier
				FR.MaxGrip = OG_maxGrip_front * current_rubberbandingPowerMultBehind * currentMudFrictionModifier
				RL.MaxGrip = OG_maxGrip_rear * current_rubberbandingPowerMultBehind * currentMudFrictionModifier
				RR.MaxGrip = OG_maxGrip_rear * current_rubberbandingPowerMultBehind * currentMudFrictionModifier
			else:
				FL.MaxGrip = OG_maxGrip_front * currentMudFrictionModifier
				FR.MaxGrip = OG_maxGrip_front * currentMudFrictionModifier
				RL.MaxGrip = OG_maxGrip_rear * currentMudFrictionModifier
				RR.MaxGrip = OG_maxGrip_rear * currentMudFrictionModifier
			if (handbraking):
				RL._add_torque(-maxBrakeForce * 0.1 * sign(bodyVelocityRelativeDir), 1)
				RR._add_torque(-maxBrakeForce * 0.1 * sign(bodyVelocityRelativeDir), 1)
				RL.gripCoefficient = originalSidewaysGripRear / handbrakeSidewaysGripCoefficient
				RR.gripCoefficient = originalSidewaysGripRear / handbrakeSidewaysGripCoefficient
			else:
				if abs(throttle) <= 0.05:
					RL.gripCoefficient = lerp(RL.gripCoefficient, originalSidewaysGripRear * offThrottleGripFactor, delta * handbrakeSidewaysFrictionRecoveryRate)
					RR.gripCoefficient = lerp(RR.gripCoefficient, originalSidewaysGripRear * offThrottleGripFactor, delta * handbrakeSidewaysFrictionRecoveryRate)
				else:
					RL.gripCoefficient = lerp(RL.gripCoefficient, originalSidewaysGripRear, delta * handbrakeSidewaysFrictionRecoveryRate)
					RR.gripCoefficient = lerp(RR.gripCoefficient, originalSidewaysGripRear, delta * handbrakeSidewaysFrictionRecoveryRate)
				RL.forwardGripCoefficient = lerp(RL.forwardGripCoefficient, OG_fwd_friction_rear, delta * handbrakeSidewaysFrictionRecoveryRate)
				RR.forwardGripCoefficient = lerp(RR.forwardGripCoefficient, OG_fwd_friction_rear, delta * handbrakeSidewaysFrictionRecoveryRate)
	RL.freezeRotation = handbraking
	RR.freezeRotation = handbraking
	await get_tree().physics_frame
	linear_velocity_last_frame = linear_velocity
	current_speed_last_frame = current_speed()
	vel_along_col_normal_fraction_shifted_last_frame = vel_along_col_normal_fraction_shifted
	steering_last_frame = steering
	decel_last_frame = decel
	engineRPM_last_frame = engineRPM
	my_pos_last_frame = my_pos
	current_race_progress_last_frame = current_race_progress
	pass
var decel_last_frame: float
var linear_velocity_last_frame: Vector3
func Vec3_dist(start: Vector3, end: Vector3):
	return end - start;
func contact_kinetic_energy(vel: float, multiplier: float):
	return vel * vel * multiplier
var impact_energy: float = 0.0
var r_col_point: Vector3
var delta_velocity: float
var col_normal_local: Vector3
var vel_along_col_normal: float
var contact_point_local: Vector3
var vel_along_col_normal_fraction_shifted: float
var JUST_COLLIDED: bool
var side_collision_dot: float
func _handle_takedown_notification_emission(targetRival: VehicleController, _most_recent_takedown_rival: VehicleController, takedown_text: String, revenge_served_text: String, revenge_encouragement_message: String, takedown_xp_bonus: int, _post_crash_revenge_text: String, takedown_camera: bool = true) -> void:
	most_recent_takedown_rival = _most_recent_takedown_rival
	if current_revenge_rival and targetRival == current_revenge_rival:
		emit_takedown_notification(revenge_served_text)
		current_revenge_rival = null
	else:
		emit_takedown_notification(takedown_text)
	targetRival.emit_seeking_revenge_notification(revenge_encouragement_message)
	if not AI_vehicle:
		GlobalVariables.current_player_XP += takedown_xp_bonus
	if takedown_camera:
		activate_takedown_cutscene.emit()
func _integrate_forces(state):
	if not state: return
	decel = current_speed() - current_speed_last_frame
	for i in state.get_contact_count():
		var collider = state.get_contact_collider_object(i)
		if collider == self or not is_instance_valid(collider):
			continue
		else:
			rival_racer = find_VC_ancestor(collider)
		break
	if state.get_contact_count() == 0:
		side_collision_dot = 0.0
		JUST_COLLIDED = false
		rival_racer = null
		col_normal_local = Vector3.ZERO
		contact_point_local = Vector3.ZERO
		if r_col_point.length_squared() <= 0.1:
			r_col_point = global_transform.basis.z
		if (FL.grounded and FR.grounded):
			if AI_vehicle:
				vulnerability_forcing_timer -= get_process_delta_time() * 0.5
			else:
				vulnerability_forcing_timer -= get_process_delta_time() * 2.0
		vulnerability_forcing_timer = clamp(vulnerability_forcing_timer, 0.0, CONTACT_VULNERABILITY_TIMER)
	else:
		var final_collision_volume: float = clamp(linear_to_db(current_speed() * 0.05), -100.0, 1.0)
		vehicle_sounds.play_one_shot_audio(crash_sound, final_collision_volume, randf_range(0.95, 1.05))
		JUST_COLLIDED = true
		col_normal_local = state.get_contact_local_normal(0)
		contact_point_local = state.get_contact_local_position(0)
		var long_dot_contribution: float = global_basis.z.dot(-col_normal_local)
		var latereal_dot_contribution: float = global_basis.x.dot(-col_normal_local)
		var vertical_dot_contribution: float = global_basis.y.dot(-col_normal_local)
		if current_speed_last_frame >= 10.0:
			for i: int in state.get_contact_count():
				var _normal: Vector3 = state.get_contact_local_normal(i)
				var lateral_collision_dot = global_basis.x.dot(-_normal.normalized())
				var vertical_collision_dot = global_basis.y.dot(-_normal.normalized())
				var longitudinal_collision_dot = global_basis.z.dot(-_normal.normalized())
				if vertical_collision_dot <= -0.9: continue
				var global_contact_point: Vector3 = state.get_contact_collider_position(i)
				var wheel_displace_dir = (global_position - global_contact_point).normalized()
				displace_damaged_wheel(FL, global_contact_point, wheel_displace_dir, decel, vertical_collision_dot)
				displace_damaged_wheel(FR, global_contact_point, wheel_displace_dir, decel, vertical_collision_dot)
				displace_damaged_wheel(RL, global_contact_point, wheel_displace_dir, decel, vertical_collision_dot)
				displace_damaged_wheel(RR, global_contact_point, wheel_displace_dir, decel, vertical_collision_dot)
				apply_deformation(original_positions_front.keys(), global_contact_point, -global_basis.z, 5.0, 40.0)
				apply_deformation(original_positions_rear.keys(), global_contact_point, global_basis.z, 5.0, 30.0)
				apply_deformation(original_positions_right.keys(), global_contact_point, global_basis.x, 5.0, 20.0)
				apply_deformation(original_positions_left.keys(), global_contact_point, -global_basis.x, 5.0, 20.0)
				apply_deformation(original_positions_top.keys(), global_contact_point, -global_basis.y, 5.0, 30.0)
				if abs(decel) > WRECK_DECEL_THRESHOLD * 0.4:
					if lateral_collision_dot >= passenger_impact_deform_thresh:
						right_hinge_hit_counter += 1
						for hinge: GodotIKEffector in original_hinge_rotations_right.keys():
							if !hinge.hinge_enabled:
								hinge.hinge_enabled = true;
							if right_hinge_hit_counter >= 2:
								hinge.scale = Vector3.ONE * 0.001
					if lateral_collision_dot <= -passenger_impact_deform_thresh:
						left_hinge_hit_counter += 1
						for hinge: GodotIKEffector in original_hinge_rotations_left.keys():
							if !hinge.hinge_enabled:
								hinge.hinge_enabled = true;
							if left_hinge_hit_counter >= 2:
								hinge.scale = Vector3.ONE * 0.001
					if longitudinal_collision_dot >= front_impact_deform_thresh:
						front_hinge_hit_counter += 1
						for hinge: GodotIKEffector in original_hinge_rotations_front.keys():
							if !hinge.hinge_enabled:
								hinge.hinge_enabled = true;
							if front_hinge_hit_counter >= 4:
								hinge.scale = Vector3.ONE * 0.001
					if longitudinal_collision_dot <= -front_impact_deform_thresh:
						rear_hinge_hit_counter += 1
						for hinge: GodotIKEffector in original_hinge_rotations_rear.keys():
							if !hinge.hinge_enabled:
								hinge.hinge_enabled = true;
							if rear_hinge_hit_counter >= 3:
								hinge.scale = Vector3.ONE * 0.001
				break
	var local_up_dir = global_transform.basis.y.normalized()
	var collision_dot = local_up_dir.dot(-col_normal_local)
	if not ghost_mode:
		if rival_racer != null and not rival_racer.vehicleWrecked:
			if AI_vehicle:
				vulnerability_forcing_timer += get_process_delta_time() * 15.0
			else:
				vulnerability_forcing_timer += get_process_delta_time()
			vulnerability_forcing_timer = clamp(vulnerability_forcing_timer, 0.0, CONTACT_VULNERABILITY_TIMER)
			if (vulnerability_forcing_timer >= CONTACT_VULNERABILITY_TIMER):
				vulnerability_trigger()
			rival_racer.last_rival_racer = self
			r_col_point = (contact_point_local - global_transform.origin).normalized()
			side_collision_dot = global_transform.basis.x.dot(r_col_point.normalized())
			var vel_along_col_normal_fraction: float = r_col_point.dot(linear_velocity.normalized())
			vel_along_col_normal_fraction_shifted = clamp( (vel_along_col_normal_fraction + 1.0) * 0.5, 0.0, 1.0)
			impact_energy = contact_kinetic_energy(vel_along_col_normal, 2.0)
			impact_detected.emit(impact_energy)
			if not vehicleWrecked:
				var velocity_difference = current_speed_last_frame - rival_racer.current_speed_last_frame
				var ram_takedown_threshold1_met: bool = velocity_difference > rival_racer.RAM_TAKEDOWN_ENERGY_THRESHOLD and ( (vel_along_col_normal_fraction_shifted > rival_racer.vel_along_col_normal_fraction_shifted) or (vel_along_col_normal_fraction_shifted_last_frame > rival_racer.vel_along_col_normal_fraction_shifted_last_frame))
				var ram_takedown_threshold2_met: bool = (abs(decel) >= rival_racer.RAM_TAKEDOWN_ENERGY_THRESHOLD or abs(rival_racer.decel) > rival_racer.RAM_TAKEDOWN_ENERGY_THRESHOLD)
				var vulnerability_speed_threshold_met: bool = velocity_difference > rival_racer.VULNERABLE_RAM_TAKEDOWN_ENERGY_THRESHOLD and (vel_along_col_normal_fraction_shifted > rival_racer.vel_along_col_normal_fraction_shifted)
				var vulnerability_impulse_threshold_met: bool = abs(decel) > rival_racer.VULNERABLE_RAM_TAKEDOWN_ENERGY_THRESHOLD or abs(rival_racer.decel) > rival_racer.VULNERABLE_RAM_TAKEDOWN_ENERGY_THRESHOLD
				var localUpComparison = global_transform.basis.y.normalized().dot(rival_racer.global_transform.basis.y.normalized())
				if collision_dot > VERTICAL_TAKEDOWN_DOT:
					if ram_takedown_threshold1_met and ram_takedown_threshold2_met:
						if not rival_racer.vehicleWrecked:
							rival_racer.wreck_this_vehicle()
						rival_racer.current_revenge_rival = self
						vehicleWrecked = false
						vulnerable = false
						rival_racer.explodeVehicle(0.25, false, false, 0.0, false, true)
						takedowns += 1
						_handle_takedown_notification_emission(rival_racer, rival_racer, rival_racer.driverNickame + " felt that one! +1000 XP", "BRUTAL PAYBACK! +1000 XP", driverNickame + " TOOK YOU DOWN!", 1000, "GET REVENGE ON " + rival_racer.driverNickame)
					elif not rival_racer.vulnerable and vulnerability_speed_threshold_met and vulnerability_impulse_threshold_met:
						rival_racer.vulnerability_trigger()
				elif localUpComparison >= 0.8:
					if (abs(decel) > VULNERABLE_RAM_TAKEDOWN_ENERGY_THRESHOLD * 0.1 or abs(rival_racer.decel) > VULNERABLE_RAM_TAKEDOWN_ENERGY_THRESHOLD * 0.1):
						rival_racer.wreck_this_vehicle()
						rival_racer.current_revenge_rival = self
						vehicleWrecked = false
						rival_racer.explodeVehicle(0.01, false, false, 0.0, false, true)
						takedowns += 1
						_handle_takedown_notification_emission(rival_racer, rival_racer, "DEATH FROM ABOVE! +1500 XP", "WAY TO CRUSH EM' BACK! +1500 XP ", driverNickame + " CRUSHED YOU!", 1500, "RAIN HELL ON " + rival_racer.driverNickame + "!")
		elif (rival_racer == null or (last_rival_racer and vulnerability_forcing_timer > 0.0)) and not ghost_mode:
			if vulnerable or vulnerability_forcing_timer > 0.05:
				if current_speed() > 5.0 and decel < (-WRECK_DECEL_THRESHOLD * 0.1) and not vehicleWrecked and collision_dot > -0.75 and collision_dot < 0.9 and last_rival_racer and not last_rival_racer.vehicleWrecked:
					explodeVehicle(0.1, false, false, 0.0, true, false, contact_point_local)
					last_rival_racer.current_revenge_rival = self
					last_rival_racer.takedowns += 1
					wreck_this_vehicle()
					if vulnerability_forcing_timer >= 0.15:
						last_rival_racer.vulnerable = false
						last_rival_racer._handle_takedown_notification_emission(last_rival_racer, self, "YOU SABOTAGED " + driverNickame + "! 1000 XP", "VENGEANCE IS YOURS! +1000 XP", last_rival_racer.driverNickame + "TOOK YOU DOWN!", 1000, "YOU GONNA TAKE THAT?")
					else:
						last_rival_racer.vulnerable = false
						last_rival_racer._handle_takedown_notification_emission(last_rival_racer, self, "YOU WRECKED " + driverNickame + "! 1000 XP", "VENGEANCE IS YOURS! +1000 XP", last_rival_racer.driverNickame + "TOOK YOU DOWN!", 1000, "GET BACK AT EM'!")
			else:
				if abs(decel) > WRECK_DECEL_THRESHOLD and collision_dot > -0.7 and collision_dot < 0.9:
					wreck_this_vehicle()
					explodeVehicle(0.01, false, false, 0.0, true, false, contact_point_local, true)
				elif abs(decel) > (WRECK_DECEL_THRESHOLD / 25.0) and collision_dot >= 0.9:
					wreck_this_vehicle()
	pass
func displace_damaged_wheel(wheel: WheelCollider, damage_point: Vector3, hit_normal: Vector3, impact_force: float, vertical_collision_dot: float) -> void:
	if abs(decel) < WRECK_DECEL_THRESHOLD or vertical_collision_dot < -0.7 or !wheel.WheelModel or !wheel.WheelModelChild: return
	var dist: float = (damage_point - wheel.global_position).length_squared()
	var falloff: float = exp(-1.0 * (dist / (deform_radius * 2.0)))
	var push: Vector3 = hit_normal * deform_strength * falloff * min(2.0 * abs(impact_force), 45.0)
	await get_tree().process_frame
	if not vehicleWrecked: return
	wheel.visualWheelStartPos += push
	if wheel.WheelModelChild is GodotIKEffector:
		wheel.WheelModelChild.transform_mode = 1
func apply_deformation(deform_bones: Array[Node3D], hit_pos: Vector3, hit_normal: Vector3, min_deformation: float, max_deformation: float) -> void:
	if abs(decel) < 5.0: return
	if deform_bones.is_empty():
		return
	for point: Node3D in deform_bones:
		var point_global: Vector3 = point.global_position
		var dist: float = (hit_pos - point_global).length_squared()
		var falloff: float = exp(-1.0 * (dist / (deform_radius * deform_radius)))
		var falloff_heavy: float = exp(-1.0 * (dist / (deform_radius * 4.0)))
		var push: Vector3 = Vector3.ZERO
		if abs(decel) >= WRECK_DECEL_THRESHOLD:
			push = hit_normal * deform_strength * falloff_heavy * min(abs(decel * decel), max_deformation)
		else:
			push = hit_normal * deform_strength * falloff * min(abs(decel), min_deformation)
		point.global_position += push
func repair_body_deformation(original_bone_locations: Dictionary, original_hinge_bone_states: Dictionary) -> void:
	if original_bone_locations.is_empty():
		return
	for point: Node3D in original_bone_locations.keys():
		point.scale = Vector3.ONE
		point.position = original_bone_locations[point]
	for hinge: Node3D in original_hinge_bone_states.keys():
		hinge.scale = Vector3.ONE
		if hinge is GodotIKEffector:
			hinge.hinge_enabled = false
func repair_all_wheel_damage() -> void:
	FL.repair_wheel_damage()
	FR.repair_wheel_damage()
	RL.repair_wheel_damage()
	RR.repair_wheel_damage()
func emit_takedown_notification(message: String):
	takedown_scored.emit(message)
func emit_seeking_revenge_notification(message: String):
	seeking_revenge.emit(message)
func emit_gate_hit_notification(time_added: float):
	gate_chase_time_added.emit(time_added)
func wreck_this_vehicle():
	if vehicleWrecked: return
	vehicleWrecked = true
	total_times_wrecked += 1
	if characterModel and not (!bike_enabled and !atv_enabled):
		if bike_enabled:
			wreck_bike()
		characterModel.activate_ragdoll_mode()
func wreck_bike() -> void:
	center_of_mass = OG_COM + Vector3.UP * 0.5 + Vector3.RIGHT * randf_range(-0.3, 0.3)
	regular_collision_shape.disabled = true
	wrecked_collision_shape.disabled = false
func emit_revenge_rival_notification(message: String):
	revenge_rival.emit(message)
var altPathRNG: int
var altPathChosen: bool
func handle_ai_waypoint_detection(waypointHit: AI_Waypoint):
	if waypointHit == null or waypointHit.reference_node:
		return
	if (waypointHit != nextWaypoint.lastNode):
		if waypointHit.nextNodeAlt and AI_vehicle and not altPathChosen:
			altPathRNG = randi_range(0, 1)
			if altPathRNG == 0:
				nextWaypoint = waypointHit.nextNode
			else:
				nextWaypoint = waypointHit.nextNodeAlt
			altPathChosen = true
		else:
			nextWaypoint = waypointHit.nextNode
			altPathChosen = false
		numCPHit += 1
		if not AI_vehicle:
			print("PLAYER CP COUNT: %d" %numCPHit)
		nextCPName = nextWaypoint.name
		lastWaypoint = waypointHit
	pass
func handle_lap_count_incrementing():
	if (numCPHit >= GlobalVariables.total_race_cp):
		curr_lap += 1
		numCPHit = 0
		crossed_finish_line.emit(self, curr_lap, driverNickame, racerClan)
	pass
func handle_gate_chaser_waypoint_detection(hit: Gate_chaser_waypoint):
	if hit == null:
		return
	if (hit.name == nextGateChaseWaypoint.name and not GlobalVariables.current_event_finished):
		emit_gate_hit_notification(hit.time_add)
		hit.enableNextNode()
		nextGateChaseWaypoint = hit.nextNode
		no_gates_passed += 1
	pass
func OOB_respawn() -> void:
	print("%s respawned because they were OOB!" %driverNickame)
	if (vulnerability_forcing_timer >= 0.2 or current_vulnerability_time > 0.25) and last_rival_racer != null and not vehicleWrecked:
		last_rival_racer.vulnerable = false
		last_rival_racer._handle_takedown_notification_emission(last_rival_racer, self, "CLIFFHANGER TAKEDOWN! 1000 XP", "VENGEANCE IS YOURS! +1000 XP", last_rival_racer.driverNickame + "TOOK YOU DOWN!", 1000, "GET BACK AT EM'!", false)
		last_rival_racer.takedowns += 1
	elif vehicleWrecked:
		lives_left -= 1
	respawn_and_align_vehicle()
func slippery_friction_modifier():
	driving_in_slippery = true
	pass
func exit_slippery_friction_modifier():
	driving_in_slippery = true
	await get_tree().process_frame
	driving_in_slippery = false
	pass
func handle_entering_slowdown():
	print("entered slowdown zone")
	driving_in_slowdown = true
	pass
func handle_exit_slowdown():
	print("exited slowdown zone")
	driving_in_slowdown = false
	pass
func handle_entering_boostheat():
	print("entered boost heating zone")
	entered_boost_heating.emit()
	boostTempFactor = BOOST_HEATING_FACTOR
	pass
func handle_exit_boostheat():
	print("exited boost heating zone")
	exited_boost_temp_modifier_zone.emit()
	boostTempFactor = 1.0
	pass
var boost_cooling: bool
func handle_entering_boostcool():
	print("entered boost cooling zone")
	boost_cooling = true
	entered_boost_cooling.emit()
	boostTempFactor = BOOST_COOLING_FACTOR
	pass
func handle_exit_boostcool():
	print("exited boost cooling zone")
	boost_cooling = false
	exited_boost_temp_modifier_zone.emit()
	boostTempFactor = 1.0
	pass
func handle_enter_wheel_particle_override(surfaceType: String) -> void:
	print("entered wheel particle override zone - surface type | %s" %surfaceType)
	driving_in_particle_override = true
	if waterSplashParticles:
		if water_splash_sound and surfaceType == "spawn_water_particles":
			vehicle_sounds.play_one_shot_audio(water_splash_sound, linear_to_db(linear_velocity.length_squared() / 1000.0), randf_range(0.95, 1.05))
		waterSplashParticles.visible = surfaceType == "spawn_water_particles"
		waterSplashParticles.emitting = surfaceType == "spawn_water_particles"
func handle_exit_wheel_particle_override() -> void:
	print("exited wheel particle override zone")
	driving_in_particle_override = false
	if waterSplashParticles:
		waterSplashParticles.emitting = false
var clipping_rigidbody: bool
func start_ghost_mode_clipping(body: CollisionObject3D) -> void:
	if body == self or body == null: return
	clipping_rigidbody = true
func exit_ghost_mode_clipping(body: CollisionObject3D) -> void:
	if body == self or body == null: return
	clipping_rigidbody = false
func handle_race_checkpoint_detection() -> void:
	print("hit a waypoint")
func handle_ai_boost_zone_detection() -> void:
	print("hit a waypoint")
func handle_rival_boost_explode_zone_detection() -> void:
	print("hit a waypoint")
func current_speed() -> float:
	return linear_velocity.length() * 2.237
