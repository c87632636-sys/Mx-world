extends Node3D
class_name GameplayManager
signal racer_eliminated
signal successfully_populated_race_grid_data
signal successfully_spawned_starting_grid
signal race_grid_ready
signal racer_setup_finished
signal racer_finished_race(finish_pos: int, racer_name: String, racer_clan: String, finish_time: float)
signal racer_eliminated_from_race(finish_pos: int, racer_name: String, racer_clan: String, finish_time: float)
signal play_critical_timer_warning_sound
signal play_critical_timer_expired_sound
@export_category ("Vehicle Data")
@export var useTerrain3D: bool = true
@export var testVehicle: PackedScene
@export var starting_grid_spawn_points: Array[racer_grid_spawnpoint]
@export var firstWaypointNode: AI_Waypoint
@export var gate_chase_first_waypoint_in_scene: Gate_chaser_waypoint
var RacerList: Array[VehicleController] = []
@export var bypass_event_select_settings: bool = false
@export var bypass_vehicle_select: bool = false
@export var vehicle_class_selected_bypass: int = 0
@export var vehicle_selected_bypass: int = 0
@export var AI_difficulty_bypass: int = 0
@export var _current_gamemode = 0
@export_category ("AI Vehicle Prefabs")
@export_category ("Race Mode Settings")
@export var RacerProgressSortList = []
@export var num_of_racers: int = 0
@export var no_lap_override: int = 3
@export var raceCountdownTime: float = 3.0;
@export var no_AI_waypoints: int = 23
@export_category ("Eliminator Mode Settings")
@export var elimination_time: float = 10.0
@export var current_elimination_timer: float = 0.0
@export_category ("Gate Chaser Mode Settings")
@export var no_gates: int = 15
@export var startTimerGateChase: float = 10.0
@export_category ("Destroyer Mode Settings")
@export var takedownTarget: int = 10
@export var startTimerDestroyer: float = 20.0
@export var takedownTimeBonus = 5.0
@export var startingLives: int = 3
@export_category ("Driver Name Pools")
@export var rookie_driver_pool: AIDriverPoolStorage
@export var pro_driver_pool: AIDriverPoolStorage
@export var elite_driver_pool: AIDriverPoolStorage
var totalRacersInScene: Array[VehicleController]
var playerVehicle: VehicleController
var spawnpointsCopy = []
var total_race_time: float
func _ready():
	if useTerrain3D:
		var currentTerrainResPath: String = $"../Terrain3D".assets.resource_path
		if not is_same(GlobalVariables.currentLevelTexturePath, currentTerrainResPath):
			GlobalVariables.currentLevelTexturePath = currentTerrainResPath
		else:
			$"../Terrain3D".assets = ResourceLoader.load(currentTerrainResPath, "", ResourceLoader.CACHE_MODE_IGNORE)
			$"../Terrain3D".mesh_size = GlobalVariables.terrain3D_mesh_size
	get_tree().paused = false
	GlobalVariables.current_event_finished = false
	GlobalVariables.total_race_cp = no_AI_waypoints
	GlobalVariables.most_recent_event_passed = false
	GlobalVariables.most_recent_event_dominated = false
	GlobalVariables.event_time_left = GlobalVariables.storedEventStartTime
	GlobalVariables.current_event_finished = false
	GlobalVariables.current_race_manager = self
	total_race_time = 0.0
	if bypass_event_select_settings:
		GlobalVariables.AI_difficulty = AI_difficulty_bypass
		GlobalVariables.startingLives = startingLives
		GlobalVariables.current_gamemode = _current_gamemode
		GlobalVariables.event_time_left = 0.01
		if _current_gamemode == 0:
			GlobalVariables.num_laps_race = no_lap_override
		if _current_gamemode == 1:
			eliminator_timer_reset = false
			current_elimination_timer = GlobalVariables.elimination_start_time
		if _current_gamemode == 2:
			GlobalVariables.event_time_left += startTimerGateChase
			GlobalVariables.GATECHASE_final_time_pass = 5
		elif _current_gamemode == 3:
			GlobalVariables.DEST_takedowns_pass = takedownTarget
			GlobalVariables.startingLives = startingLives
			GlobalVariables.DEST_takedownTimeBonus = takedownTimeBonus
			GlobalVariables.event_time_left += startTimerDestroyer
		elif _current_gamemode == 4:
			GlobalVariables.event_time_left += startTimerDestroyer
		elif _current_gamemode == 5:
			GlobalVariables.event_time_left += startTimerDestroyer
	else:
		_current_gamemode = GlobalVariables.current_gamemode
		if _current_gamemode == 1:
			eliminator_timer_reset = false
			current_elimination_timer = GlobalVariables.elimination_start_time
	spawn_all_racers()
	racer_setup()
	pass
func get_active_scene_camera() -> void:
	GlobalVariables.currentActiveCamera = get_viewport().get_camera_3d()
	var cam_owner_name: String = GlobalVariables.currentActiveCamera.editor_description
	print("CURRENT SCENE CAMERA ASSIGNED TO %s OWNED BY %s" % [GlobalVariables.currentActiveCamera.name, cam_owner_name])
func spawn_all_racers():
	populate_starting_grid_data()
	VehicleRegistry.store_race_grid_data(spawnpointsCopy)
	spawn_starting_grid()
	get_node("../GAME_HUD").targetVehicle = GlobalVariables.player_vehicle_in_scene
	playerVehicle = GlobalVariables.player_vehicle_in_scene
	race_grid_ready.emit()
var awaiting_race_countdown: bool
func populate_starting_grid_data():
	successfully_populated_race_grid_data.emit()
	spawnpointsCopy = starting_grid_spawn_points.duplicate(true)
func spawn_starting_grid():
	var current_player_festival_rank: int = 10 - GlobalVariables.currentFestivalRank
	for spawnpoint: racer_grid_spawnpoint in starting_grid_spawn_points:
		if spawnpoint.point_occupied:
			continue
		var racer_pick_rng: int = 0
		var random_racer_instance: AICharacterLoadoutSpawner
		if spawnpoint.spawn_type == 0 or spawnpoint.spawn_type == 2:
			spawn_race_vehicle(spawnpoint, self, VehicleRegistry.selected_vehicle, totalRacersInScene, random_racer_instance)
			continue
		if spawnpoint.spawn_type == 3:
			continue
		if current_player_festival_rank >= 7:
			if rookie_driver_pool.driver_pool.is_empty():
				push_error("The rookie AI driver pool for spawnpoint %s is empty!" %spawnpoint.name)
				continue
			racer_pick_rng = randi_range(0, rookie_driver_pool.driver_pool.keys().size() - 1)
			var chosen_driver_key: String = rookie_driver_pool.driver_pool.keys()[racer_pick_rng]
			random_racer_instance = rookie_driver_pool.driver_pool.get(chosen_driver_key, null)
			rookie_driver_pool.driver_pool.erase(chosen_driver_key)
		elif current_player_festival_rank < 6 and current_player_festival_rank >= 3:
			if pro_driver_pool.driver_pool.is_empty():
				push_error("The pro AI driver pool for spawnpoint %s is empty!" %spawnpoint.name)
				continue
			racer_pick_rng = randi_range(0, pro_driver_pool.driver_pool.keys().size() - 1)
			var chosen_driver_key: String = pro_driver_pool.driver_pool.keys()[racer_pick_rng]
			random_racer_instance = pro_driver_pool.driver_pool.get(chosen_driver_key, null)
			pro_driver_pool.driver_pool.erase(chosen_driver_key)
		elif current_player_festival_rank < 2:
			if elite_driver_pool.driver_pool.is_empty():
				push_error("The elite AI driver pool for spawnpoint %s is empty!" %spawnpoint.name)
				continue
			racer_pick_rng = randi_range(0, elite_driver_pool.driver_pool.keys().size() - 1)
			var chosen_driver_key: String = elite_driver_pool.driver_pool.keys()[racer_pick_rng]
			random_racer_instance = elite_driver_pool.driver_pool.get(chosen_driver_key, null)
			elite_driver_pool.driver_pool.erase(chosen_driver_key)
		else:
			push_warning("Player festival rank is invalid, defaulting to spawning rookie class racers")
			if rookie_driver_pool.driver_pool.is_empty():
				push_error("The rookie AI driver pool for spawnpoint %s is empty!" %spawnpoint.name)
				continue
			racer_pick_rng = randi_range(0, rookie_driver_pool.driver_pool.size() - 1)
			var chosen_driver_key: String = rookie_driver_pool.driver_pool.keys()[racer_pick_rng]
			random_racer_instance = rookie_driver_pool.driver_pool.get(chosen_driver_key, null)
			rookie_driver_pool.driver_pool.erase(chosen_driver_key)
		if !random_racer_instance:
			push_error("The AI racer assignment for spawnpoint %s is not valid or null" %spawnpoint.name)
			continue
		spawn_race_vehicle(spawnpoint, self, VehicleRegistry.selected_vehicle, totalRacersInScene, random_racer_instance)
	successfully_spawned_starting_grid.emit()
func spawn_race_vehicle(spawnpoint: racer_grid_spawnpoint, parent: Node3D, player_prefab_path: String, racer_container: Array[VehicleController], racer_loadout: AICharacterLoadoutSpawner):
	if not bypass_vehicle_select:
		spawnpoint.spawn_vehicle_at_spawnpoint(parent, player_prefab_path, racer_container, racer_loadout)
	else:
		spawnpoint.spawn_vehicle_at_spawnpoint(parent, testVehicle.resource_path, racer_container, racer_loadout)
func emit_elimination_notification(message: String):
	racer_eliminated.emit(message)
func racer_setup():
	for racer: VehicleController in totalRacersInScene:
		RacerList.append(racer)
		racer.disabledForCountdown = true;
		racer.nextWaypoint = firstWaypointNode
		racer.crossed_finish_line.connect(handle_racer_race_finishing)
		if (gate_chase_first_waypoint_in_scene):
			racer.nextGateChaseWaypoint = gate_chase_first_waypoint_in_scene
	num_of_racers = RacerList.size()
	currentRacerListSize = num_of_racers
	await GlobalVariables.release_all_racers_from_starting_grid
	for racer: VehicleController in RacerList:
		racer.disabledForCountdown = false;
	racer_setup_finished.emit()
var eliminator_timer_reset: bool
var player_race_pos: int
func _physics_process(delta: float) -> void:
	if not _current_gamemode == 2:
		if (Engine.get_physics_frames() % 2 == 0):
			RacerList.sort_custom(customComparison)
			player_race_pos = get_a_sepcific_racer_positon(playerVehicle) + 1
			GlobalVariables.player_race_pos = player_race_pos
			for racer: VehicleController in RacerList:
				var currentRacerPos = get_a_sepcific_racer_positon(racer) + 1
				racer.my_race_pos = currentRacerPos
				if _current_gamemode == 1 and not awaiting_race_countdown:
					if (currentRacerPos == RacerList.size()) or (currentRacerPos == 0):
						nextVictimName = racer.driverNickame
			if _current_gamemode == 1 and not awaiting_race_countdown:
				eliminate_last_place_racer(delta * 2.0)
	if _current_gamemode >= 2:
		if GlobalVariables.event_time_left > 0.0 and not GlobalVariables.awaitingCountdown and not GlobalVariables.current_event_finished:
			GlobalVariables.event_time_left -= delta
			handle_critical_timer_SFX_logic(GlobalVariables.event_time_left)
		elif GlobalVariables.event_time_left <= 0.0:
			GlobalVariables.event_time_left = 0.0
	elif _current_gamemode == 1:
		handle_critical_timer_SFX_logic(current_elimination_timer)
	if not GlobalVariables.awaitingCountdown and not GlobalVariables.game_paused:
		total_race_time += delta
	pass
var current_racer_index: int = 0
var nextVictimName: String;
var currentRacerListSize: int
var elim_event_finished: bool
var finished_racers: int = 0
var finished_racer_list: Array[VehicleController] = []
func handle_racer_race_finishing(this_racer: VehicleController, racer_lap: int, racer_name: String, racer_crew: String):
	if not (GlobalVariables.current_gamemode == 0 or GlobalVariables.current_gamemode == 5):
		return
	if finished_racer_list.has(this_racer): return
	if racer_lap == GlobalVariables.num_laps_race:
		finished_racer_list.append(this_racer)
		finished_racers += 1
		racer_finished_race.emit(finished_racers, racer_name, racer_crew, total_race_time)
		pass
func handle_critical_timer_SFX_logic(_timer: float, upper_time_limit: float = 5.0, lower_time_limit: float = 1.0) -> void:
	if GlobalVariables.game_paused or GlobalVariables.current_event_finished: return
	var frame_mod: float = fmod(_timer, 2.0)
	if _timer <= upper_time_limit + 1.0 and _timer >= lower_time_limit:
		if is_zero_approx(frame_mod) or is_equal_approx(frame_mod, 1.0):
			play_critical_timer_warning_sound.emit()
	elif _timer < lower_time_limit:
		play_critical_timer_expired_sound.emit()
func eliminate_last_place_racer(delt: float):
	if currentRacerListSize > 1 and not GlobalVariables.awaitingCountdown and not GlobalVariables.game_paused:
		elim_event_finished = false
		current_elimination_timer -= delt * Engine.time_scale
		if current_elimination_timer <= 0.0:
			var eliminated_racer: VehicleController = RacerList.pop_back()
			current_racer_index += 1
			currentRacerListSize = RacerList.size()
			emit_elimination_notification(eliminated_racer.driverName + " IS OUT OF THE RACE!")
			eliminated_racer.eliminated_from_race = true
			racer_finished_race.emit(0, eliminated_racer.driverName, eliminated_racer.racerClan, total_race_time)
			current_elimination_timer = GlobalVariables.elimination_start_time
	elif currentRacerListSize == 1:
		elim_event_finished = true
	pass
var race_leader_name: String;
func get_a_sepcific_racer_positon(m_name: VehicleController) -> int:
	if RacerList.is_empty(): return -1
	var index: int = RacerList.find(m_name)
	race_leader_name = RacerList[0].driverNickame
	return index
func get_racer_from_position(racer_pos: int) -> VehicleController:
	if racer_pos >= 0 and racer_pos < RacerList.size():
		return RacerList[racer_pos]
	else:
		return null
func customComparison(a: VehicleController, b: VehicleController):
	if a.current_race_progress > b.current_race_progress:
		return true
	return false
