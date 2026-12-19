extends Node
signal vehicleSaveLoadingSuccess
signal currentEventFinishedSignal
signal gamePaused
signal festival_dominated_reward_signal
const RESOLUTION_DICTIONARY: Dictionary = {"1920 x 1080": Vector2i(1920, 1080), "1366 x 768": Vector2i(1366, 768), "1280 x 720": Vector2i(1280, 720), "1152 x 648": Vector2i(1152, 648)}
const WINDOW_MODE_ARRAY: Array[String] = ["Full Screen", "Windowed Mode", "Borderless Window", "Borderless Fullscreen"]
const VSYNC_MODE_ARRAY: Array[String] = ["Automatic", "Always On", "Always Off", "Mailbox"]
var save_game_loaded: bool = false
var SAVE_FILE_PATH: String = "user://stampede_save_data.res"
var VEHICLE_LIBRARY_SAVE_FILE_PATH: String = "user://stampede_vehicles_save_data.res"
var SCREENSHOT_FILE_PATH: String = "user://photomode/"
var environmentGeometryLayer: int = 1
var dynamicRigidbodyLayer: int = 2
var ghostObjectLayer: int = 3
var waterLayer: int = 4
var asphaltLayer: int = 5
var dustLayer: int = 6
var mudLayer: int = 7
var snowLayer: int = 8
var ghostTriggerCollider: int = 16
var currentLevelTexturePath: String = ""
var currentTrackThumbnail: Texture2D
var currentActiveCamera: Camera3D
var current_driver_male: bool = true
var far_away_vehicle_skeleton_culling_distance_squared: float = 2500.0
var far_away_driver_model_culling_distance_squared: float = 1600.0
var far_away_wheel_particle_culling_distance_squared: float = 900.0
var player_respawn_wait_complete: bool
var playerWrecked: bool = false
var playerName: String = "YOU"
var playerCrew: String = "NEWCOMERS"
var playerGender: int = 0
var disable_new_game_profile: bool = false
var takedownCutsceneActive: bool = false
var current_gamemode: int = 0
var chosen_class: int = 0
var chosen_class_vehicle: int = 0
var show_AI_nametags: bool = true
var takedown_camera_enabled: bool = false
var camera_boost_FOV_factor: float = 1.0
var camera_boost_distance_pull_amount: float = 1.0
var hud_shake_intensity: float = 0.5:
	get:
		return clamp(hud_shake_intensity, 0.0, 0.5)
var enable_motion_blur: bool = true
var master_sound_volume_db: float = 0.7:
	get:
		return clampf(master_sound_volume_db, 0.0, 1.0)
var music_volume_db: float = 0.8:
	get:
		return clampf(music_volume_db, 0.0, 1.0)
var vehicle_volume_db: float = 0.8:
	get:
		return clampf(vehicle_volume_db, 0.0, 1.0)
var level_ambience_volume_db: float = 0.5:
	get:
		return clampf(level_ambience_volume_db, 0.0, 1.0)
var UI_volume_db: float = 0.6:
	get:
		return clampf(UI_volume_db, 0.0, 1.0)
var particle_effect_density: float = 1.0
var shadow_distance: float = 50.0
var terrain3D_mesh_size: int = 48
var V_sync_setting: DisplayServer.VSyncMode = 0
var fullscreen_setting: int = 0
var screen_resolution_setting: int = 1
var total_takedowns: int = 0
var total_player_wrecks: int = 0
var total_events_passed: int = 0
var total_events_dominated: int = 0
var distance_boosted: float = 0.0
var distance_drifted: float = 0.0
var time_played: float = 0
var current_player_XP: int = 0
var currentFestRank: String
var XP_req_for_next_rank: int = 0
var upgrade_tokens_left: int = 0
var festival_retries_left: int = 0
var AI_difficulty: int = 0
var current_scene_path: String
var current_event_ID: String
var most_recent_event_passed: bool
var most_recent_event_dominated: bool
var gate_chase_first_waypoint_in_scene: Gate_chaser_waypoint
var storedEventStartTime: float
var previously_saved_event_data: Dictionary
var current_event_finished: bool:
	set(value):
		current_event_finished = value
		if current_event_finished == true:
			currentEventFinishedSignal.emit()
var current_event_unlockable_vehicles: unlockableVehiclePackage
var current_event_title: String
var current_event_description: String
var currentEventTreeNodePos: Vector2
var focusedEventTreeNodeSelected: bool
var current_zone: String
var player_race_pos: int
var vehicle_classes_completing_this_event_will_unlock: Array[String]
var vehicle_class_library_resource: Resource = preload("res://PROJECT_STAMPEDE_FILES/PREFABS/VEHICLE_CLASS_RESOURCES/VEHICLE_CLASS_LIBRARY.tres")
var vehicle_class_library_instance: vehicle_class_library
var currentFestivalRank: int = 0
var festivalRankXPCriteria: Array[int] = [0, 250000, 500000, 750000, 1000000, 1250000, 1500000, 1750000, 2000000, 2250000, 2500000]
var festivalRankNames: Array[String] = ["RANK 10", "RANK 09", "RANK 08", "RANK 07", "RANK 06", "RANK 05", "RANK 04", "RANK 03", "RANK 02", "RANK 01", "ELITE"]
var num_laps_race: int = 1
var total_race_cp: int
var current_elimination_timer: float
var elimination_start_time: float
var startTimerGateChase: float
var event_time_left: float
var DEST_takedownTimeBonus: float
var CRUSHHOUR_takedownTimeBonus: float
var startingLives: int
var num_laps_bossbattle: int = 1
var RACE_pos_pass: int
var ELIM_pos_pass: int
var GATECHASE_final_time_pass: int
var DEST_takedowns_pass: int
var CRUSHHOUR_laps_pass: int
var ONEONONE_lap_time_pass: float
var current_event_pass_criteria: Dictionary:
	get:
		return DEFAULT_EVENT_CRITERIA_STRUCTURE if current_event_pass_criteria.is_empty() else current_event_pass_criteria
var current_event_domination_criteria: Dictionary:
	get:
		return DEFAULT_EVENT_CRITERIA_STRUCTURE if current_event_domination_criteria.is_empty() else current_event_domination_criteria
var current_event_passing_unlockable_rewards: Dictionary
var current_event_domination_unlockable_rewards: Dictionary
var DEFAULT_EVENT_CRITERIA_STRUCTURE: Dictionary = {"time_to_beat": 100000000.0, "wreck_limit": 9999999, "min_time_left": -1.0, "min_takedown_count": -1, "min_finishing_position": 999, "min_laps_complete": -1, "min_distance_drifted": -1.0, "XP_reward": 0,}
var game_paused: bool:
	set(value):
		game_paused = value
		gamePaused.emit(value)
signal release_all_racers_from_starting_grid
var player_vehicle_in_scene: VehicleController
var current_race_manager: GameplayManager
var default_pathfinding_waypoint_in_scene: AI_Waypoint
var current_timescale: float
var awaitingCountdown: bool:
	set(value):
		awaitingCountdown = value
		if awaitingCountdown == false:
			release_all_racers_from_starting_grid.emit()
func calculate_festival_rank() -> String:
	for i: int in range(0, GlobalVariables.festivalRankXPCriteria.size() - 1):
		if GlobalVariables.current_player_XP >= GlobalVariables.festivalRankXPCriteria[i]:
			currentFestRank = GlobalVariables.festivalRankNames[i]
			currentFestivalRank = i
	if (GlobalVariables.currentFestivalRank < GlobalVariables.festivalRankNames.size() - 1):
		XP_req_for_next_rank = GlobalVariables.festivalRankXPCriteria[GlobalVariables.currentFestivalRank + 1] - GlobalVariables.current_player_XP
	else:
		XP_req_for_next_rank = 0
	return str(XP_req_for_next_rank)
func load_addon_vehicles_into_vehicle_library_instance(library_instance: vehicle_class_library):
	GameContentLoader.load_mod_vehicles_into_vehicle_class_data(library_instance)
func populate_vehicle_data_in_vehicle_library_instance(library_instance: vehicle_class_library, vehicle_class_data: vehicle_class, vehicle_element_data: vehicle_element) -> void:
	GameContentLoader.load_mod_liveries_for_vanilla_vehicles(vehicle_class_data, vehicle_element_data)
func create_resource() -> GAMEDATA:
	var res: GAMEDATA = GAMEDATA.new()
	calculate_festival_rank()
	res.serializable_variable_dictionary["message"] = "The Lord is near to the brokenhearted and saves the crushed in spirit - Psalm 34:18"
	res.serializable_variable_dictionary["playerName"] = playerName
	res.serializable_variable_dictionary["playerCrew"] = playerCrew
	res.serializable_variable_dictionary["playerGender"] = playerGender
	res.serializable_variable_dictionary["disable_new_game_profile"] = disable_new_game_profile
	res.serializable_variable_dictionary["current_player_XP"] = current_player_XP
	res.serializable_variable_dictionary["current_event_ID"] = current_event_ID
	res.serializable_variable_dictionary["most_recent_event_passed"] = most_recent_event_passed
	res.serializable_variable_dictionary["currentFestivalRank"] = currentFestivalRank
	res.serializable_variable_dictionary["festival_event_states"] = festival_event_states
	res.serializable_variable_dictionary["most_recent_event_dominated"] = most_recent_event_dominated
	res.serializable_variable_dictionary["XP_req_for_next_rank"] = XP_req_for_next_rank
	res.serializable_variable_dictionary["upgrade_tokens_left"] = upgrade_tokens_left
	res.serializable_variable_dictionary["festival_retries_left"] = festival_retries_left
	res.serializable_variable_dictionary["camera_boost_FOV_factor"] = camera_boost_FOV_factor
	res.serializable_variable_dictionary["camera_boost_distance_pull_amount"] = camera_boost_distance_pull_amount
	res.serializable_variable_dictionary["hud_shake_intensity"] = hud_shake_intensity
	res.serializable_variable_dictionary["takedown_camera_enabled"] = takedown_camera_enabled
	res.serializable_variable_dictionary["show_AI_nametags"] = show_AI_nametags
	res.serializable_variable_dictionary["enable_motion_blur"] = enable_motion_blur
	res.serializable_variable_dictionary["master_sound_volume_db"] = master_sound_volume_db
	res.serializable_variable_dictionary["music_volume_db"] = music_volume_db
	res.serializable_variable_dictionary["vehicle_volume_db"] = vehicle_volume_db
	res.serializable_variable_dictionary["level_ambience_volume_db"] = level_ambience_volume_db
	res.serializable_variable_dictionary["UI_volume_db"] = UI_volume_db
	res.serializable_variable_dictionary["particle_effect_density"] = particle_effect_density
	res.serializable_variable_dictionary["shadow_distance"] = shadow_distance
	res.serializable_variable_dictionary["terrain3D_mesh_size"] = terrain3D_mesh_size
	res.serializable_variable_dictionary["V_sync_setting"] = V_sync_setting
	res.serializable_variable_dictionary["fullscreen_setting"] = fullscreen_setting
	res.serializable_variable_dictionary["screen_resolution_setting"] = screen_resolution_setting
	res.serializable_variable_dictionary["total_takedowns"] = total_takedowns
	res.serializable_variable_dictionary["total_player_wrecks"] = total_player_wrecks
	res.serializable_variable_dictionary["total_events_passed"] = total_events_passed
	res.serializable_variable_dictionary["distance_boosted"] = distance_boosted
	res.serializable_variable_dictionary["distance_drifted"] = distance_drifted
	res.serializable_variable_dictionary["time_played"] = time_played
	return res
func create_vehicle_save_resource() -> VEHICLESAVEDATA:
	var res: VEHICLESAVEDATA = VEHICLESAVEDATA.new()
	if vehicle_class_library_instance == null:
		vehicle_class_library_instance = vehicle_class_library_resource.duplicate()
	load_addon_vehicles_into_vehicle_library_instance(vehicle_class_library_instance)
	res.vehicle_class_library_instance = vehicle_class_library_instance
	res.unlocked_vehicles = VehicleRegistry.unlocked_vehicles
	return res
func read_resource(res: GAMEDATA) -> void:
	playerName = res.serializable_variable_dictionary.get("playerName", "PLAYER")
	playerCrew = res.serializable_variable_dictionary.get("playerCrew", "NEWCOMERS")
	playerGender = res.serializable_variable_dictionary.get("playerGender", 0)
	disable_new_game_profile = res.serializable_variable_dictionary.get("disable_new_game_profile", false)
	current_player_XP = res.serializable_variable_dictionary.get("current_player_XP", 0)
	current_event_ID = res.serializable_variable_dictionary.get("current_event_ID", "")
	most_recent_event_passed = res.serializable_variable_dictionary.get("most_recent_event_passed", false)
	currentFestivalRank = res.serializable_variable_dictionary.get("currentFestivalRank", 10)
	festival_event_states = res.serializable_variable_dictionary.get("festival_event_states", {"mesa": {}, "tropical": {}, "trunda": {}, "forest": {}})
	most_recent_event_dominated = res.serializable_variable_dictionary.get("most_recent_event_dominated", false)
	upgrade_tokens_left = res.serializable_variable_dictionary.get("upgrade_tokens_left", 0)
	festival_retries_left = res.serializable_variable_dictionary.get("festival_retries_left", 3)
	takedown_camera_enabled = res.serializable_variable_dictionary.get("takedown_camera_enabled", true)
	show_AI_nametags = res.serializable_variable_dictionary.get("show_AI_nametags", true)
	enable_motion_blur = res.serializable_variable_dictionary.get("enable_motion_blur", true)
	camera_boost_FOV_factor = res.serializable_variable_dictionary.get("camera_boost_FOV_factor", 1.0)
	camera_boost_distance_pull_amount = res.serializable_variable_dictionary.get("camera_boost_distance_pull_amount", 1.0)
	hud_shake_intensity = res.serializable_variable_dictionary.get("hud_shake_intensity", 1.0)
	master_sound_volume_db = res.serializable_variable_dictionary.get("master_sound_volume_db", 0.7)
	music_volume_db = res.serializable_variable_dictionary.get("music_volume_db", 0.7)
	vehicle_volume_db = res.serializable_variable_dictionary.get("vehicle_volume_db", 0.7)
	level_ambience_volume_db = res.serializable_variable_dictionary.get("level_ambience_volume_db", 0.7)
	UI_volume_db = res.serializable_variable_dictionary.get("level_ambience_volume_db", 0.7)
	particle_effect_density = res.serializable_variable_dictionary.get("particle_effect_density", 1.0)
	shadow_distance = res.serializable_variable_dictionary.get("shadow_distance", 25.0)
	terrain3D_mesh_size = res.serializable_variable_dictionary.get("terrain3D_mesh_size", 48)
	V_sync_setting = res.serializable_variable_dictionary.get("V_sync_setting", 0)
	fullscreen_setting = res.serializable_variable_dictionary.get("fullscreen_setting", 0)
	screen_resolution_setting = res.serializable_variable_dictionary.get("screen_resolution_setting", 1)
	total_takedowns = res.serializable_variable_dictionary.get("total_takedowns", 0)
	total_player_wrecks = res.serializable_variable_dictionary.get("total_player_wrecks", 0)
	total_events_passed = res.serializable_variable_dictionary.get("total_events_passed", 0)
	distance_boosted = res.serializable_variable_dictionary.get("distance_boosted", 0.0)
	distance_drifted = res.serializable_variable_dictionary.get("distance_drifted", 0.0)
	time_played = res.serializable_variable_dictionary.get("time_played", 0.0)
func get_total_festival_event_progress() -> void:
	var total_festival_events: int = 0
	for zone: String in festival_event_states.keys():
		var current_zone_data: Dictionary = festival_event_states[zone]
		for zone_event_id: String in current_zone_data.keys():
			total_festival_events += 1
			var working_level_event_data: Dictionary = current_zone_data[zone_event_id]
			if working_level_event_data.get("passed", false) == true:
				total_events_passed += 1
			if working_level_event_data.get("dominated", false) == true:
				total_events_dominated += 1
	print("total festival events | %d" %total_festival_events)
	print("total events passed | %d" %total_events_passed)
	print("total events dominated | %d" %total_events_dominated)
	if total_events_dominated >= total_festival_events:
		festival_dominated_reward_signal.emit()
func check_vehicle_unlocked_state(vehicle_class_index: int, vehicle_name: String) -> bool:
	if vehicle_class_library_instance == null: return true
	if vehicle_class_index >= vehicle_class_library_instance.vehicleData.size() or vehicle_class_index < 0: return true
	var vehicle_list: vehicle_class = vehicle_class_library_instance.vehicleData[vehicle_class_index]
	for vehicle: vehicle_element in vehicle_list.vehicle_list:
		if vehicle.vehicle_name == vehicle_name:
			return not vehicle.vehicleLocked
		else:
			continue
	return true
func change_vehicle_locked_state_from_library(locked_state: bool, vehicle_class_index: int, vehicle_name: String):
	if vehicle_class_library_instance == null: return
	if vehicle_class_index >= vehicle_class_library_instance.vehicleData.size() or vehicle_class_index < 0: return
	var vehicle_list: vehicle_class = vehicle_class_library_instance.vehicleData[vehicle_class_index]
	for vehicle: vehicle_element in vehicle_list.vehicle_list:
		if vehicle.vehicle_name == vehicle_name:
			vehicle.vehicleLocked = locked_state
			print("Vehicle %s unlocked state | %s" % [vehicle_name, locked_state])
			break
		else:
			continue
func repopulate_missing_vehicle_classes_into_vehicle_library_instance(master_vehicle_library: vehicle_class_library) -> void:
	if master_vehicle_library.vehicleData.size() > vehicle_class_library_instance.vehicleData.size():
		for master_vehicle_class: vehicle_class in master_vehicle_library.vehicleData:
			if !vehicle_class_library_instance.vehicleData.has(master_vehicle_class):
				var missing_vehicle_class_reference_indx: int = master_vehicle_library.vehicleData.find(master_vehicle_class)
				var err = vehicle_class_library_instance.vehicleData.insert(missing_vehicle_class_reference_indx, master_vehicle_class)
				if err == OK:
					print("SUCCESS: The missing vehicle class %s was injected into slot %d of the loaded vehicle library instance!" % [master_vehicle_class._name, missing_vehicle_class_reference_indx])
				else:
					print("FAILED: The missing vehicle class %s was not injected into slot %d of the loaded vehicle library instance!" % [master_vehicle_class._name, missing_vehicle_class_reference_indx])
func repopulate_missing_vehicle_elements_per_class_into_vehicle_library_instance(master_vehicle_library: vehicle_class_library) -> void:
	for master_vehicle_class: vehicle_class in master_vehicle_library.vehicleData:
		if vehicle_class_library_instance.vehicleData.has(master_vehicle_class):
			var current_instance_vehicle_class_data_idx: int = vehicle_class_library_instance.vehicleData.find(master_vehicle_class)
			for master_vehicle_element: vehicle_element in master_vehicle_class.vehicle_list:
				var current_vehicle_list_from_library_instance: Array[vehicle_element] = vehicle_class_library_instance.vehicleData[current_instance_vehicle_class_data_idx].vehicle_list
				if !current_vehicle_list_from_library_instance.has(master_vehicle_element):
					print("The loaded vehicle library instance does not recognize vehicle %s as a %s - appending this vehicle to the list from the master library..." % [master_vehicle_element.vehicle_name, master_vehicle_class._name])
					vehicle_class_library_instance.vehicleData[current_instance_vehicle_class_data_idx].vehicle_list.append(master_vehicle_element)
				else: continue
		else:
			print("The loaded vehicle library instance does not recognize vehicle class %s - attempting to resolve..." %master_vehicle_class._name)
			repopulate_missing_vehicle_classes_into_vehicle_library_instance(master_vehicle_library)
			repopulate_missing_vehicle_elements_per_class_into_vehicle_library_instance(master_vehicle_library)
func read_suspected_vehicle_save_resource(res: VEHICLESAVEDATA) -> void:
	vehicle_class_library_instance = res.vehicle_class_library_instance
	var master_vehicle_library: vehicle_class_library = vehicle_class_library_resource as vehicle_class_library
	repopulate_missing_vehicle_classes_into_vehicle_library_instance(master_vehicle_library)
	repopulate_missing_vehicle_elements_per_class_into_vehicle_library_instance(master_vehicle_library)
	load_addon_vehicles_into_vehicle_library_instance(vehicle_class_library_instance)
	VehicleRegistry.unlocked_vehicles = res.unlocked_vehicles
	vehicleSaveLoadingSuccess.emit()
signal _saved_game_loaded
func load_game_variables(load_vehicle_data: bool = true) -> void:
	if not FileAccess.file_exists(SAVE_FILE_PATH):
		push_warning("no existing save found; generating a new save file!")
		save_game()
	var res: GAMEDATA = (ResourceLoader.load(SAVE_FILE_PATH) as GAMEDATA)
	if res is GAMEDATA:
		print("savegame found at: " + str(res.resource_path))
		read_resource(res)
		save_game_loaded = true
	else:
		push_error("Invalid save file or save file corrupt at" %res.resource_path)
	if load_vehicle_data:
		load_potential_vehicle_save_data()
	_saved_game_loaded.emit()
func load_potential_vehicle_save_data() -> void:
	if not FileAccess.file_exists(VEHICLE_LIBRARY_SAVE_FILE_PATH):
		print("no existing vehicle save data found; generating a new save file!")
		save_new_vehicle_library_file()
	var res: VEHICLESAVEDATA = (ResourceLoader.load(VEHICLE_LIBRARY_SAVE_FILE_PATH) as VEHICLESAVEDATA)
	if res is VEHICLESAVEDATA:
		print("vehicle save data found at: " + str(res.resource_path))
		read_suspected_vehicle_save_resource(res)
	else:
		push_error("Invalid vehicle save file or vehicle save file corrupt")
func save_game(save_vehicle_data: bool = true) -> void:
	var res: Resource = (create_resource() as Resource)
	var err = ResourceSaver.save(res, SAVE_FILE_PATH)
	if err != OK:
		push_error("Failed to save game: %s" %err)
	else:
		print("save file stored at: %s" %SAVE_FILE_PATH)
	if save_vehicle_data:
		save_new_vehicle_library_file()
func save_new_vehicle_library_file() -> void:
	var res: Resource = (create_vehicle_save_resource() as Resource)
	var err = ResourceSaver.save(res, VEHICLE_LIBRARY_SAVE_FILE_PATH)
	if err != OK:
		push_error("Failed to save vehicle save data: %s" %err)
	else:
		print("Vehicle data file stored at: %s" %VEHICLE_LIBRARY_SAVE_FILE_PATH)
var festival_event_states: Dictionary = {"mesa": {}, "tropical": {}, "tundra": {}, "forest": {}}
func check_if_event_checklist_complete(_current_event_checklist: Dictionary, _event_total_time: float, _event_time_left: float, _event_takedown_count: int, _event_finishing_pos: int, _event_laps_complete: int, _event_dist_drifted: float) -> bool:
	if _current_event_checklist.is_empty():
		push_warning("No passing criteria data stored for the current event! Event status FAILED by default")
		return false
	var total_time_critera: bool = _event_total_time <= _current_event_checklist.get("time_to_beat", -1.0)
	var min_tin_left_criteria: bool = _event_time_left >= _current_event_checklist.get("min_time_left", -1.0)
	var min_takedown_count_critera: bool = _event_takedown_count >= _current_event_checklist.get("min_takedown_count", -1)
	var min_finish_position_criteria: bool = (_event_finishing_pos <= _current_event_checklist.get("min_finishing_position", -1) and _event_finishing_pos > 0)
	var min_laps_complete_criteria: bool = _event_laps_complete >= _current_event_checklist.get("min_laps_complete", -1)
	var min_drift_dist_critera: bool = _event_dist_drifted >= _current_event_checklist.get("min_distance_drifted", -1.0)
	return (total_time_critera and min_tin_left_criteria and min_takedown_count_critera and min_finish_position_criteria and min_laps_complete_criteria and min_drift_dist_critera)
func set_state(_event_id: String, _current_zone: String, _unlocked: bool, _passed: bool, _dominated: bool) -> void:
	var event_state_dictionary: Dictionary = {"unlocked": _unlocked, "passed": _passed, "dominated": _dominated}
	var event_dictionary: Dictionary = {_event_id: event_state_dictionary}
	if festival_event_states.has(_current_zone):
		if festival_event_states[_current_zone].has(_event_id):
			festival_event_states[_current_zone].merge(event_dictionary, true)
			print("Event data for %s saved to zone %s successfully! See below for the updated state details" % [_event_id, _current_zone])
			var dummy_dictionary: Dictionary = get_state(_current_zone, _event_id)
		else:
			print("unable to save event data to zone %s because event ID %s exist!" % [_current_zone, _event_id])
	else:
		print("unable to save event data to zone %s because it doesn't exist!" %_current_zone)
func generate_default_event_state_dictionary() -> Dictionary:
	var result: Dictionary = {}
	result = {"unlocked": false, "passed": false, "dominated": false}
	return result
func get_state(event_zone: String, event_id: String) -> Dictionary:
	if festival_event_states.has(event_zone):
		var zone_events: Dictionary = festival_event_states[event_zone]
		if zone_events.has(event_id):
			var event_data: Dictionary = zone_events[event_id]
			var _unlocked: bool = event_data["unlocked"]
			var _passed: bool = event_data["passed"]
			var _dominated: bool = event_data["dominated"]
			print("event stored data: ZONE: %s | ID: %s | UNLOCKED: %s | PASSED: %s | DOMINATED: %s" % [event_zone, event_id, _unlocked, _passed, _dominated])
			return event_data
		else:
			var default_zone_event: Dictionary = generate_default_event_state_dictionary()
			var event_dictionary: Dictionary = {event_id: default_zone_event}
			festival_event_states[event_zone][event_id] = {}
			festival_event_states[event_zone].merge(event_dictionary, true)
			print("event %s does not exist in zone %s yet, generating default event data..." % [event_id, event_zone])
			return default_zone_event
	else:
		var default_zone_event: Dictionary = generate_default_event_state_dictionary()
		var event_dictionary: Dictionary = {event_id: default_zone_event}
		festival_event_states[event_zone] = {}
		festival_event_states[event_zone].merge(event_dictionary, true)
		print("zone %s does not exist for this event yet, generating default zone event data..." %event_zone)
		return default_zone_event
func get_all_children_recursive(obj: Node) -> Array[Node]:
	var nodes: Array[Node] = []
	for N in obj.get_children():
		if N.get_child_count() > 0:
			nodes.append(N)
			nodes.append_array(get_all_children_recursive(N))
		else:
			nodes.append(N)
	return nodes
func convert_time_to_string(time_in_seconds: float) -> String:
	var minutes: int = int(time_in_seconds / 60.0)
	var seconds: int = int(fmod(time_in_seconds, 60.0))
	var time_string: String = "%02d:%02d" % [minutes, seconds]
	return time_string
func convert_time_to_string_detailed(time_in_seconds: float) -> String:
	var minutes: int = int(time_in_seconds / 60.0)
	var seconds: int = int(fmod(time_in_seconds, 60.0))
	var milliseconds: int = fmod(time_in_seconds, 1) * 1000
	var time_string: String = "%02d:%02d:%03d" % [minutes, seconds, milliseconds]
	return time_string
