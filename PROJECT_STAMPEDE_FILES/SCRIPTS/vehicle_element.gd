class_name vehicle_element
extends Resource
signal successfully_added_vanilla_liveries_to_cache
enum VEHICLE_WEIGHT_CLASS {LIGHT = 0, MEDIUM = 1, HEAVY = 2,}
@export var vehicle_name: String
@export var vehicle_weight_class: VEHICLE_WEIGHT_CLASS = VEHICLE_WEIGHT_CLASS.MEDIUM
var vehicle_livery_folder_path_default: String
@export var rankRequiredToUnlock: int
@export var vehicleLocked: bool
@export var vehiclePrefabScene: PackedScene
@export var unlockable_liveries: Array[unlockableVehicleLiveryTexture]
@export var vehicle_liveries: Array[Texture2D]
@export var unlocked_bodykits: Array[UnlockableVehicleBodykitPreset]
@export var livery_cache_dictionary: Dictionary
@export var vehiclePrefabPath: String
@export var XP_earned_with_vehicle: int
@export_multiline var unlock_text: String
var last_stored_livery_key: String
var default_livery_key: String
func add_livery_texture_to_cache(key: String, livery_to_add: Texture2D):
	livery_cache_dictionary.set(key, livery_to_add)
func add_vanilla_liveries_to_cache() -> void:
	default_livery_key = vehicle_liveries[0].resource_path
	for vanilla_livery: Texture2D in vehicle_liveries:
		var key: String = vanilla_livery.resource_path.strip_edges()
		print("added vanilla livery for %s | %s" % [vehicle_name, key])
		add_livery_texture_to_cache(key, vanilla_livery)
	for raw_key: String in PackedStringArray(livery_cache_dictionary.keys()):
		if raw_key.is_empty():
			livery_cache_dictionary.erase(raw_key)
	VehicleRegistry.currentVehicleElement = self
	VehicleRegistry.current_livery_dictionary = livery_cache_dictionary
	successfully_added_vanilla_liveries_to_cache.emit()
	print("added %d vanilla liveries for %s" % [vehicle_liveries.size(), vehicle_name])
func get_livery_from_cache(key: String) -> Texture2D:
	var result: Texture2D = livery_cache_dictionary.get(key, GlobalTextureManager.global_error_placeholder_texture)
	VehicleRegistry.current_selected_livery = result
	return result
func get_vehicle_prefab_resource_path() -> String:
	if vehiclePrefabScene != null:
		if ResourceLoader.exists(vehiclePrefabScene.resource_path):
			return vehiclePrefabScene.resource_path
		else: return VehicleRegistry.default_placeholder_vehicle_prefab_path
	elif vehiclePrefabScene == null and not vehiclePrefabPath.is_empty():
		if ResourceLoader.exists(vehiclePrefabPath):
			return vehiclePrefabPath
		else: return VehicleRegistry.default_placeholder_vehicle_prefab_path
	else:
		return VehicleRegistry.default_placeholder_vehicle_prefab_path

func is_dirt_bike() -> bool:
	var probe: String = vehiclePrefabPath
	if vehiclePrefabScene != null:
		probe += vehiclePrefabScene.resource_path
	probe = (probe + vehicle_name).to_lower()
	return probe.contains("db_kmx") or probe.contains("db_mx") or probe.contains("dirt")
