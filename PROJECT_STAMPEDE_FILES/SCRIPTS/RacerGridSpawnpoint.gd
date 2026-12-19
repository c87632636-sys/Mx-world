@tool
class_name racer_grid_spawnpoint extends Node3D
signal successfully_randomized_grid_data
enum SPAWNPOINT_TYPE {PLAYER_ONLY, ALL_AI_OPPONENTS, SPECIAL_AI_OPPONENT, NONE}
enum CLASS_RESTRICTIONS {LIGHT, MEDIUM, HEAVY, ALL}
var current_vehicle_to_spawn: String
var current_driver_name: String
var current_driver_nickname: String
var current_driver_clan: String
var curr_driver_gender: int
var current_nametag_color: Color
var point_occupied: bool = false
@export var spawn_type: SPAWNPOINT_TYPE = SPAWNPOINT_TYPE.ALL_AI_OPPONENTS
@export var vehicle_class_restrictions: CLASS_RESTRICTIONS = CLASS_RESTRICTIONS.ALL
@export var special_character_loadout: AICharacterLoadoutSpawner
@export var multiplayer_player_spawn: bool = true
var rand_vehicle_spawner_element_index: int
var rand_vehicle_choice_index: int
func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		match spawn_type:
			SPAWNPOINT_TYPE.PLAYER_ONLY:
				DebugDraw3D.draw_sphere(global_position, 0.5, Color.GREEN)
			SPAWNPOINT_TYPE.ALL_AI_OPPONENTS:
				DebugDraw3D.draw_sphere(global_position, 0.5, Color.RED)
			SPAWNPOINT_TYPE.SPECIAL_AI_OPPONENT:
				DebugDraw3D.draw_sphere(global_position, 0.5, Color.ROYAL_BLUE)
			SPAWNPOINT_TYPE.NONE:
				DebugDraw3D.draw_sphere(global_position, 0.5, Color.DIM_GRAY)
	pass
var rolled_index: gameplay_vehicle_spawner
func spawn_vehicle_at_spawnpoint(parent_node: Node3D, prescribed_prefab_path: String, racerContainer: Array[VehicleController], unfiltered_vehicle_list: AICharacterLoadoutSpawner) -> void:
	var vehicleInstanceSpawned: VehicleController = null
	var filtered_spawnable_vehicle_list: Array[vehicle_element] = []
	var random_filtered_vehicle_index: int = 0
	var selected_vehicle_element: vehicle_element = null
	match spawn_type:
		SPAWNPOINT_TYPE.PLAYER_ONLY:
			current_vehicle_to_spawn = prescribed_prefab_path
			vehicleInstanceSpawned = instantiate_vehicle_resource(racerContainer, parent_node, current_vehicle_to_spawn, GlobalVariables.playerName, GlobalVariables.playerName, GlobalVariables.playerCrew, GlobalVariables.playerGender, "PlayerVehicle")
			GlobalVariables.player_vehicle_in_scene = vehicleInstanceSpawned
			vehicleInstanceSpawned.set_active_scene_camera3D()
		SPAWNPOINT_TYPE.ALL_AI_OPPONENTS:
			current_driver_name = unfiltered_vehicle_list.driver_name
			current_driver_nickname = unfiltered_vehicle_list.driver_nickname
			current_driver_clan = unfiltered_vehicle_list.crew_name
			current_nametag_color = unfiltered_vehicle_list.favorite_color
			if unfiltered_vehicle_list.vehicle_spawn_assortment.is_empty():
				push_error("Driver %s at spawnpoint %s has no list of available vehicles to spawn!" % [unfiltered_vehicle_list.driver_name, name])
				return
			match vehicle_class_restrictions:
				0:
					for potential_vehicle: vehicle_element in unfiltered_vehicle_list.vehicle_spawn_assortment:
						if potential_vehicle.vehicle_weight_class == 0:
							filtered_spawnable_vehicle_list.append(potential_vehicle)
						else:
							continue
				1:
					for potential_vehicle: vehicle_element in unfiltered_vehicle_list.vehicle_spawn_assortment:
						if potential_vehicle.vehicle_weight_class == 1:
							filtered_spawnable_vehicle_list.append(potential_vehicle)
						else:
							continue
				2:
					for potential_vehicle: vehicle_element in unfiltered_vehicle_list.vehicle_spawn_assortment:
						if potential_vehicle.vehicle_weight_class == 2:
							filtered_spawnable_vehicle_list.append(potential_vehicle)
						else:
							continue
				_:
					filtered_spawnable_vehicle_list = unfiltered_vehicle_list.vehicle_spawn_assortment
			# MX WORLD: only dirt bikes are allowed (weight class ignored)
			filtered_spawnable_vehicle_list = []
			for dirt_candidate: vehicle_element in unfiltered_vehicle_list.vehicle_spawn_assortment:
				if dirt_candidate.is_dirt_bike():
					filtered_spawnable_vehicle_list.append(dirt_candidate)
			if filtered_spawnable_vehicle_list.is_empty():
				push_warning("Driver %s has no compatible vehicles they can spawn for this event! They're gonna have to sit this one out..." %current_driver_name)
				return
			random_filtered_vehicle_index = randi_range(0, filtered_spawnable_vehicle_list.size() - 1)
			selected_vehicle_element = filtered_spawnable_vehicle_list[random_filtered_vehicle_index]
			current_vehicle_to_spawn = selected_vehicle_element.get_vehicle_prefab_resource_path()
			vehicleInstanceSpawned = instantiate_vehicle_resource(racerContainer, parent_node, current_vehicle_to_spawn, current_driver_name, current_driver_nickname, current_driver_clan, curr_driver_gender)
			if !vehicleInstanceSpawned.special_character_model_used:
				vehicleInstanceSpawned.switch_driver_model_gender(unfiltered_vehicle_list.driver_gender == 1)
				print("spawning %s driver model as gender | %d" % [unfiltered_vehicle_list.driver_name, unfiltered_vehicle_list.driver_gender])
				var available_outfits: Array[Texture2D] = unfiltered_vehicle_list.driver_outfits.outfit_textures
				if available_outfits.size() > 0:
					var rnd_outfit_indx: int = randi_range(0, available_outfits.size() - 1)
					var chosen_outfit: Texture2D = available_outfits[rnd_outfit_indx]
					vehicleInstanceSpawned._change_driver_outfit(chosen_outfit)
					print("%s driver model outfit changed to outfit | %d" % [unfiltered_vehicle_list.driver_name, rnd_outfit_indx])
			vehicleInstanceSpawned._apply_custom_livery(randomize_livery(selected_vehicle_element))
			if GlobalVariables.show_AI_nametags:
				vehicleInstanceSpawned.spawn_AI_nametag()
			vehicleInstanceSpawned.destroy_chase_camera()
		SPAWNPOINT_TYPE.SPECIAL_AI_OPPONENT:
			if not special_character_loadout:
				push_error("Special AI Racer resource / prefab has not been assigned at spawner %s" %name)
			current_driver_name = special_character_loadout.driver_name
			current_driver_nickname = special_character_loadout.driver_nickname
			current_driver_clan = special_character_loadout.crew_name
			current_nametag_color = special_character_loadout.favorite_color
			match vehicle_class_restrictions:
				0:
					for potential_vehicle: vehicle_element in special_character_loadout.vehicle_spawn_assortment:
						if potential_vehicle.vehicle_weight_class == 0:
							filtered_spawnable_vehicle_list.append(potential_vehicle)
						else:
							continue
				1:
					for potential_vehicle: vehicle_element in special_character_loadout.vehicle_spawn_assortment:
						if potential_vehicle.vehicle_weight_class == 1:
							filtered_spawnable_vehicle_list.append(potential_vehicle)
						else:
							continue
				2:
					for potential_vehicle: vehicle_element in special_character_loadout.vehicle_spawn_assortment:
						if potential_vehicle.vehicle_weight_class == 2:
							filtered_spawnable_vehicle_list.append(potential_vehicle)
						else:
							continue
				_:
					filtered_spawnable_vehicle_list = special_character_loadout.vehicle_spawn_assortment
			# MX WORLD: only dirt bikes are allowed (weight class ignored)
			filtered_spawnable_vehicle_list = []
			for dirt_candidate: vehicle_element in special_character_loadout.vehicle_spawn_assortment:
				if dirt_candidate.is_dirt_bike():
					filtered_spawnable_vehicle_list.append(dirt_candidate)
			if filtered_spawnable_vehicle_list.is_empty():
				push_warning("Special Driver %s has no compatible vehicles they can spawn for this event! They're gonna have to sit this one out..." %current_driver_name)
				current_vehicle_to_spawn = VehicleRegistry.default_placeholder_AI_vehicle_prefab_path
				return
			random_filtered_vehicle_index = randi_range(0, filtered_spawnable_vehicle_list.size() - 1)
			selected_vehicle_element = filtered_spawnable_vehicle_list[random_filtered_vehicle_index]
			current_vehicle_to_spawn = selected_vehicle_element.get_vehicle_prefab_resource_path()
			vehicleInstanceSpawned = instantiate_vehicle_resource(racerContainer, parent_node, current_vehicle_to_spawn, current_driver_name, current_driver_nickname, current_driver_clan, curr_driver_gender)
			vehicleInstanceSpawned._apply_custom_livery(randomize_livery(selected_vehicle_element))
			if GlobalVariables.show_AI_nametags:
				vehicleInstanceSpawned.spawn_AI_nametag()
			vehicleInstanceSpawned.destroy_chase_camera()
	pass
func instantiate_vehicle_resource(racerContainer: Array[VehicleController], parent_node: Node3D, resource_path: String, driver_name: String = "", driver_nickname: String = "", driver_clan: String = "", curr_driver_gender: int = 0, node_name = "") -> VehicleController:
	var spawned_vehicle: VehicleController = load(resource_path).instantiate() as VehicleController
	parent_node.add_child(spawned_vehicle)
	if not driver_name.is_empty() and not driver_nickname.is_empty():
		spawned_vehicle.driverName = driver_name
		spawned_vehicle.driverNickame = driver_nickname
		spawned_vehicle.favoriteColor = current_nametag_color
		spawned_vehicle.racerClan = driver_clan
	if not node_name.is_empty():
		spawned_vehicle.set_name(node_name)
	spawned_vehicle.global_transform.origin = self.global_transform.origin
	spawned_vehicle.global_transform.basis = self.global_transform.basis
	racerContainer.append(spawned_vehicle)
	self.point_occupied = true
	return spawned_vehicle
func randomize_livery(vehicle: vehicle_element) -> Texture2D:
	if vehicle.vehicle_liveries.size() == 1:
		return vehicle.vehicle_liveries[0]
	var rand_livery_index: int = randi_range(0, vehicle.vehicle_liveries.size() - 1)
	return vehicle.vehicle_liveries[rand_livery_index]
