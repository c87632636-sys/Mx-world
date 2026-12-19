extends Area3D
const DIRT_PARTICLES: String = "spawn_dirt_particles"
const SNOW_PARTICLES: String = "spawn_snow_particles"
const WATER_PARTICLES: String = "spawn_water_particles"
signal ai_waypoint_detected(waypointHit: AI_Waypoint)
signal boost_zone_detected
signal race_checkpoint_detected
signal rival_explosion_detected
signal finishLineDetected
signal OOBzoneDetected
signal gate_chaser_waypoint_detected(hit: Gate_chaser_waypoint)
signal driving_in_slippery
signal exited_slippery
signal driving_in_slowdown
signal exited_slowdown
signal driving_in_boostcool
signal exited_boostcool
signal driving_in_boostheat
signal exited_boostheat
signal driving_in_particle_override(_surface_type: String)
signal exited_particle_override
func _ready():
	connect("area_entered", OnTriggerEnter)
	connect("area_exited", OnTriggerExit)
	pass
func OnTriggerEnter(area: Area3D):
	if area == null:
		return
	if (area.is_in_group("AIWaypoint")):
		var wp = area as AI_Waypoint
		ai_waypoint_detected.emit(wp)
	if (area.is_in_group("gate_chaser_waypoint")):
		var wp = area as Gate_chaser_waypoint
		gate_chaser_waypoint_detected.emit(wp)
	if (area.is_in_group("finishLine")):
		finishLineDetected.emit()
	if (area.is_in_group("OOBzone")):
		OOBzoneDetected.emit()
	if (area.is_in_group("slowdown")):
		driving_in_slowdown.emit()
	if (area.is_in_group("slippery")):
		driving_in_slippery.emit()
	if (area.is_in_group("boostheat")):
		driving_in_boostheat.emit()
	if (area.is_in_group("boostcool")):
		driving_in_boostcool.emit()
	if (area.is_in_group("wheel_particle_override")):
		if area.is_in_group(DIRT_PARTICLES):
			driving_in_particle_override.emit(DIRT_PARTICLES)
		elif area.is_in_group(WATER_PARTICLES):
			driving_in_particle_override.emit(WATER_PARTICLES)
		elif area.is_in_group(SNOW_PARTICLES):
			driving_in_particle_override.emit(SNOW_PARTICLES)
	pass
func OnTriggerExit(area: Area3D) -> void:
	if area == null:
		return
	if (area.is_in_group("slowdown")):
		exited_slowdown.emit()
	if (area.is_in_group("slippery")):
		exited_slippery.emit()
	if (area.is_in_group("boostheat")):
		exited_boostheat.emit()
	if (area.is_in_group("boostcool")):
		exited_boostcool.emit()
	if (area.is_in_group("wheel_particle_override")):
		exited_particle_override.emit()
