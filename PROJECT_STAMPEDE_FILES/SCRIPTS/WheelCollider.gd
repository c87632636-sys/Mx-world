extends RayCast3D
class_name WheelCollider
const WHEEL_DIRT_PARTICLE_EMISSION_RATE = 0.01
const WHEEL_TIRESMOKE_PARTICLE_EMISSION_RATE = 0.01
const SPRING_FORCE_SMOOTHING: float = 50.0
const visualWheelSteeringSpeedDelta: float = 5.0
const suspensionJitterAmplitude: float = 0.03
const suspensionJitterFrequency: float = 70.0
@export var parentBody: VehicleController
@export var WheelModel: Node3D
@export var WheelModelChild: Node3D
@export_group ("GFX Parameters")
@export var suspension_movement_correction_factor: float = 1.0
@export var steer_axis_rotation_correction_degrees: float = 90.0
@export var particle_local_offset: Vector3 = Vector3(0.0, -0.3, 0.0)
@export var DirtParticles: Node3D
var TireSmokeParticles: Node3D
var DirtParticleGPUParticleRef: GPUParticles3D
var TireSmokeGPUParticleRef: GPUParticles3D
@export var flipWheelTurnDir: bool = false
@export var flipWheelRollDir: bool = false
@export var freezeRotation: bool = false
@export var wheelRotatesWithSteering: bool = true
@export_group ("Tire Friction Parameters")
@export var SidewaysFrictionCurve: Curve
@export var ForwardFrictionCurve: Curve
@export var gripCoefficient: float = 1
@export var forwardGripCoefficient: float = 1
@export var MaxGrip: float = 500.0
@export_group ("Suspension Parameters")
@export var ignoreSuspensionMovement: bool = false
@export var visualWheelLocationAdjust: float = 0.5
@export var wheelRadius: float = 0.3
@export var targetPosition: float = 0.1
@export var suspensionTravel: float = 0.2
@export var springStiffness: float = 2000.0
@export var shockDamping = 3000
var grounded: bool = false
var permanentVisualStartPos: Vector3
var visualWheelStartPos: Vector3
var bikeForkStartPos: Vector3
var previous_spring_length: float = 0.0
var rb_angular_velocity_contribution: float
var tire_smoke_resource: String = "res://PROJECT_STAMPEDE_FILES/PREFABS/wheel_tiresmoke_particles.tscn"
var suspension_jitter_phase_offset: float
var current_suspension_jitter: float
func _ready():
	add_exception(parentBody)
	target_position = Vector3(0, -wheelRadius - suspensionTravel, 0)
	suspension_jitter_phase_offset = randf_range(-PI, PI)
	if WheelModel:
		permanentVisualStartPos = WheelModel.position
		visualWheelStartPos = permanentVisualStartPos
	if not DirtParticles == null:
		DirtParticleGPUParticleRef = DirtParticles.get_child(0) as GPUParticles3D
		DirtParticles.visible = GlobalVariables.particle_effect_density > 0.01
		call_deferred("instantiate_particle_resource", tire_smoke_resource, particle_local_offset, TireSmokeGPUParticleRef)
	pass
var suspensionMovementPosition: Vector3
var desiredRollingAngle: float
var collision_layer: int
var current_collision_layer_detected: int
func handle_wheel_visuals(_delta: float):
	target_position = Vector3(0, -wheelRadius - suspensionTravel, 0)
	var newYawAngle: Vector3 = Vector3.ZERO
	if WheelModel and wheelRotatesWithSteering:
		newYawAngle.z = -180.0
		if not flipWheelTurnDir:
			newYawAngle.y = rotation_degrees.y + steer_axis_rotation_correction_degrees
		else:
			newYawAngle.y = -rotation_degrees.y + steer_axis_rotation_correction_degrees
		newYawAngle.x = WheelModel.rotation_degrees.x
		WheelModel.rotation_degrees = lerp(WheelModel.rotation_degrees, newYawAngle, _delta * visualWheelSteeringSpeedDelta)
	if WheelModelChild and !freezeRotation:
		var newPitchAngle: Vector3 = WheelModelChild.rotation_degrees
		newPitchAngle.z = 0.0
		var desiredRotationRate: float = parentBody.current_speed()
		if not freezeRotation:
			if parentBody.current_speed() > 1.0:
				desiredRotationRate -= abs(currentAppliedTorque)
			if flipWheelRollDir: desiredRotationRate *= -1.0
			desiredRotationRate *= sign(parentBody.bodyVelocityRelativeDir)
			desiredRollingAngle = lerp(desiredRollingAngle, desiredRotationRate, _delta * 10.0)
			WheelModelChild.rotate_object_local(Vector3.RIGHT, desiredRotationRate * _delta)
	suspensionMovementPosition.x = visualWheelStartPos.x
	suspensionMovementPosition.y = (cosmeticSpringLength + current_suspension_jitter)
	suspensionMovementPosition.z = visualWheelStartPos.z
	if WheelModel and not ignoreSuspensionMovement:
		WheelModel.position = suspensionMovementPosition
func repair_wheel_damage() -> void:
	if WheelModel == null or WheelModelChild == null:
		return
	visualWheelStartPos = permanentVisualStartPos
	if WheelModelChild is GodotIKEffector:
		WheelModelChild.transform_mode = 3
func handle_surfaces(delta: float):
	if DirtParticles == null: return
	if grounded and !parentBody.driving_in_particle_override:
		var speed_delta: float = clamp(pow(parentBody.current_speed() / parentBody.topSpeed, 1.0), 0.0, 1.0) * Engine.time_scale
		var raw_col_surface = get_collider()
		collision_layer = raw_col_surface.collision_layer
		var global_particle_pos: Vector3 = global_transform.origin;
		var lin_velocity: Vector3 = parentBody.linear_velocity;
		if collision_layer & (1 << (GlobalVariables.dustLayer - 1)):
			current_suspension_jitter = sin( (suspension_jitter_phase_offset + Time.get_ticks_msec() / 1000.0) * suspensionJitterFrequency) * suspensionJitterAmplitude * speed_delta
			current_collision_layer_detected = GlobalVariables.dustLayer
			if not DirtParticles: return
			if TireSmokeGPUParticleRef: TireSmokeGPUParticleRef.emitting = false
			DirtParticleGPUParticleRef.emitting = grounded
			if lin_velocity.length_squared() > 4.0 and grounded:
				DirtParticles.look_at(global_particle_pos + lin_velocity, Vector3.UP);
				DirtParticleGPUParticleRef.visible = parentBody.dist_to_active_camera < GlobalVariables.far_away_wheel_particle_culling_distance_squared
				DirtParticleGPUParticleRef.emitting = true
				DirtParticleGPUParticleRef.amount_ratio = lerp(0.0, 1.0, parentBody.current_speed() * WHEEL_DIRT_PARTICLE_EMISSION_RATE) * GlobalVariables.particle_effect_density
			elif lin_velocity.length_squared() <= 4.0:
				if TireSmokeGPUParticleRef: TireSmokeGPUParticleRef.visible = false
				DirtParticleGPUParticleRef.emitting = false
				DirtParticleGPUParticleRef.visible = false
		elif collision_layer & (1 << (GlobalVariables.asphaltLayer - 1)):
			current_suspension_jitter = 0.0
			current_collision_layer_detected = GlobalVariables.asphaltLayer
			if DirtParticles: DirtParticleGPUParticleRef.emitting = false
			if not TireSmokeGPUParticleRef: return
			var lateral_slip_dot_raw: float = global_transform.basis.z.dot(lin_velocity.normalized())
			var lateral_slip_normalized: float = (1.0 + lateral_slip_dot_raw) / 2.0
			TireSmokeGPUParticleRef.emitting = grounded
			if (lateral_slip_normalized < parentBody.WHEEL_LATERAL_SLIP_PARTICLE_THRESHOLD and lin_velocity.length_squared() >= 25.0) or totalFwdSlip > parentBody.WHEEL_RADIAL_SLIP_PARTICLE_THRESHOLD:
				TireSmokeGPUParticleRef.look_at(global_particle_pos + lin_velocity, Vector3.UP);
				TireSmokeGPUParticleRef.visible = parentBody.dist_to_active_camera < GlobalVariables.far_away_wheel_particle_culling_distance_squared
				TireSmokeGPUParticleRef.emitting = true
				TireSmokeGPUParticleRef.amount_ratio = lerp(0.0, 1.0, parentBody.current_speed() * WHEEL_TIRESMOKE_PARTICLE_EMISSION_RATE) * GlobalVariables.particle_effect_density
			else:
				if lin_velocity.length_squared() < 25.0:
					if DirtParticleGPUParticleRef: DirtParticleGPUParticleRef.visible = false
					TireSmokeGPUParticleRef.visible = false
				TireSmokeGPUParticleRef.emitting = false
		else:
			current_suspension_jitter = 0.0
			if DirtParticleGPUParticleRef: DirtParticleGPUParticleRef.emitting = false
			if TireSmokeGPUParticleRef: TireSmokeGPUParticleRef.emitting = false
	else:
		current_suspension_jitter = 0.0
		if DirtParticleGPUParticleRef: DirtParticleGPUParticleRef.emitting = false
		if TireSmokeGPUParticleRef: TireSmokeGPUParticleRef.emitting = false
func _physics_process(delta: float):
	_suspension_logic(delta)
	_Side_Friction(delta)
	handle_wheel_visuals(delta)
	_Forward_Friction(delta)
	if Engine.get_physics_frames() % 2 == 0:
		handle_surfaces(delta)
	pass
var totalDriveForce: float
var totalFwdSlip: float
var currentAppliedTorque: float
func _add_torque(motorTorque: float, direction: int):
	var tire_dir: Vector3 = global_basis.z
	totalDriveForce = motorTorque * direction
	currentAppliedTorque = totalDriveForce
	if grounded:
		var orientation: float = global_transform.basis.y.dot(Vector3.UP)
		parentBody.apply_force(tire_dir * abs(orientation) * (1 - totalFwdSlip) * totalDriveForce, get_collision_point() - parentBody.global_position)
	pass
var currentGrip: float
func _Side_Friction(_delta):
	var tire_side_dir: Vector3 = global_basis.x
	var velocity: Vector3 = get_point_velocity(get_collision_point());
	var slipVelocity: float = velocity.dot(tire_side_dir)
	var desiredCurrentGrip = clamp( (gripCoefficient * parentBody.mass * SidewaysFrictionCurve.sample(abs(slipVelocity / gripCoefficient)) * sign(slipVelocity)), -MaxGrip, MaxGrip)
	currentGrip = lerp(currentGrip, desiredCurrentGrip, _delta * 50.0)
	if grounded:
		parentBody.apply_force(-tire_side_dir * currentGrip, get_collision_point() - parentBody.global_position)
pass
var final_angular_velocity: float
func _Forward_Friction(_delta: float):
	var vel: Vector3 = get_point_velocity(get_collision_point())
	var velocityFwd: float = vel.dot(global_basis.z)
	var availableStaticFriction: float = forwardGripCoefficient * totalSuspensionForce * (1.0 + abs(velocityFwd))
	var wheelSpinRPM: float
	if abs(totalDriveForce) > availableStaticFriction:
		totalFwdSlip = clamp(abs(totalDriveForce) - availableStaticFriction / (1 + forwardGripCoefficient * totalSuspensionForce), 0.0, 0.65)
		wheelSpinRPM = (abs(totalDriveForce) - availableStaticFriction) * wheelRadius
	else:
		totalFwdSlip = 0.0
		wheelSpinRPM = 0.0
	rb_angular_velocity_contribution = -velocityFwd / wheelRadius
	final_angular_velocity = (rb_angular_velocity_contribution) + wheelSpinRPM
pass
func set_steer_agnle(angle: float):
	var newAngle = rotation_degrees
	newAngle.y = angle
	rotation_degrees = -newAngle
pass
var totalSuspensionForce: float
var cosmeticSpringLength: float
var springElongateDelta: float
func _suspension_logic(delta: float):
	grounded = is_colliding()
	if grounded:
		springElongateDelta = 0.0
		var susp_dir: Vector3 = get_collision_normal().normalized()
		var rayOrigin = global_position
		var hitPoint: Vector3 = get_collision_point()
		var distance: float = rayOrigin.distance_to(hitPoint)
		var springLength: float = clamp(distance - wheelRadius, 0, suspensionTravel + targetPosition)
		var springForce: float = springStiffness * (targetPosition - springLength)
		var shockVelocity: float = (springLength - previous_spring_length) / delta
		var dampForce: float = shockDamping * shockVelocity
		totalSuspensionForce = lerp(totalSuspensionForce, springForce - dampForce, delta * SPRING_FORCE_SMOOTHING)
		cosmeticSpringLength = (to_local(get_collision_point()).y + visualWheelLocationAdjust + 2 * wheelRadius) * suspension_movement_correction_factor
		parentBody.apply_force(susp_dir * totalSuspensionForce, hitPoint - parentBody.global_position)
		previous_spring_length = springLength
	else:
		cosmeticSpringLength = min(lerp(cosmeticSpringLength, target_position.y + visualWheelLocationAdjust + 2 * wheelRadius, delta * Engine.time_scale * 5.0), suspensionTravel) * suspension_movement_correction_factor
	pass
func get_point_velocity(point: Vector3) -> Vector3:
	return parentBody.linear_velocity + parentBody.angular_velocity.cross(point - parentBody.global_position)
func get_RPM() -> float:
	return rad_to_deg(final_angular_velocity)
func instantiate_particle_resource(resource: String, local_offset: Vector3, reference_to_assign: GPUParticles3D) -> void:
	var res: Resource = load(resource)
	if not res: return
	var spawned: Node3D = res.instantiate() as Node3D
	if WheelModel:
		WheelModel.add_sibling(spawned)
		spawned.global_transform.origin = WheelModel.global_transform.origin
		spawned.global_transform.basis = Basis.IDENTITY
	else:
		add_child(spawned)
	var particles: GPUParticles3D = spawned.get_child(0) as GPUParticles3D
	particles.emitting = false
	particles.visible = true
	TireSmokeGPUParticleRef = particles
