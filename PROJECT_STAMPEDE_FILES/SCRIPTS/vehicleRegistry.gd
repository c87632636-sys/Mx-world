extends Node
signal successfully_stored_persistent_race_grid_data
var default_placeholder_vehicle_prefab_path: String = "res://PROJECT_STAMPEDE_FILES/MODELS/VEHICLES/DB_KMX500/PREFABS/DB_KMX500.tscn"
var default_placeholder_AI_vehicle_prefab_path: String = "res://PROJECT_STAMPEDE_FILES/MODELS/VEHICLES/DB_KMX500/PREFABS/db_kmx_500_ai.tscn"
var current_event_starting_grid_spawn_points: Array[racer_grid_spawnpoint] = []
var currentVehicleInstance: VehicleController
var currentVehicleElement: vehicle_element
var current_livery_dictionary: Dictionary = {}
var current_selected_livery: Texture2D
var unlocked_vehicles: Dictionary = {}
var unlocked_bodykit_names: Dictionary = {}
var unlocked_vehicle_liveries: Dictionary = {}
var selected_vehicle: String
func store_vehicle_locked_state(vehicle_key: String, locked_state: bool):
	unlocked_vehicles[vehicle_key] = locked_state
func store_race_grid_data(data_to_store: Array[racer_grid_spawnpoint]) -> void:
	current_event_starting_grid_spawn_points = data_to_store
	self.successfully_stored_persistent_race_grid_data.emit()
