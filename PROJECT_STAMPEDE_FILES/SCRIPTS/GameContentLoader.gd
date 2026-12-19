extends Node
const VEHICLE_MOD_CONTENT_DIRECTORY: String = "user://mods/vehicles/%s"
func load_mod_vehicles_into_vehicle_class_data(library: vehicle_class_library) -> void:
	for veh_class: vehicle_class in library.vehicleData:
		var class_name_filtered: String = veh_class._name
		var desired_mod_path: String = VEHICLE_MOD_CONTENT_DIRECTORY %class_name_filtered
		var mod_vehicles: Array[vehicle_element] = load_vehicle_source_files_from_class_folder(desired_mod_path, class_name_filtered)
		if mod_vehicles.is_empty():
			continue
		for vehicle: vehicle_element in mod_vehicles:
			veh_class.vehicle_list.append(vehicle)
		add_vehicle_from_class_to_registry(veh_class)
func add_vehicle_from_class_to_registry(vehicles: vehicle_class) -> void:
	for vehicle: vehicle_element in vehicles.vehicle_list:
		VehicleRegistry.add_vehicle_to_registry_cache(vehicles._name, vehicle.vehicle_name, vehicle)
func load_vehicle_source_files_from_class_folder(directory_path: String, veh_class_name: String) -> Array[vehicle_element]:
	var loaded_vehicles: Array[vehicle_element] = []
	var err = DirAccess.make_dir_recursive_absolute(directory_path)
	if not err == OK:
		push_error("ERROR failed to create %s folder: %s" % [veh_class_name, str(err)])
		return loaded_vehicles
	else:
		print("SUCCESSFULLY created %s folder: %s" % [veh_class_name, directory_path])
	var all_dirs: PackedStringArray = DirAccess.get_directories_at(directory_path)
	for dir_name: String in all_dirs:
		var vehicle_folder_path: String = directory_path.path_join(dir_name)
		var vehicle_to_build: vehicle_element = build_vehicle_element_resource_from_folder(vehicle_folder_path, veh_class_name)
		if vehicle_to_build != null:
			print("Vehicle folder %s found, classed as a %s" % [dir_name, veh_class_name])
			loaded_vehicles.append(vehicle_to_build)
	if loaded_vehicles.size() == 0:
		push_warning("No custom/addon vehicles found for class %s" %veh_class_name)
	return loaded_vehicles
func build_vehicle_element_resource_from_folder(vehicle_folder_path: String, vehicle_class_name: String) -> vehicle_element:
	var normalized_name: String = vehicle_folder_path.strip_edges()
	if normalized_name == "":
		return null
	var livery_folder_path: String = vehicle_folder_path.path_join("LIVERIES")
	var prefab_path: String = find_vehicle_prefab(vehicle_folder_path)
	if prefab_path == "":
		push_warning("No prefab (.tres) found for addon %s in %s" % [vehicle_class_name, vehicle_folder_path])
		return null
	var vehicle: vehicle_element = vehicle_element.new()
	vehicle.vehicle_name = "ADDON %s %s" % [vehicle_class_name, vehicle_folder_path]
	vehicle.rankRequiredToUnlock = 0
	vehicle.vehicleLocked = false
	vehicle.vehiclePrefabPath = prefab_path
	var err = DirAccess.make_dir_recursive_absolute(livery_folder_path)
	vehicle.vehicle_livery_folder_path_default = livery_folder_path
	vehicle.vehicle_liveries = gather_vehicle_liveries(vehicle.vehicle_livery_folder_path_default, vehicle)
	return vehicle
func find_vehicle_prefab(vehicle_folder_path: String) -> String:
	var all_files: PackedStringArray = DirAccess.get_files_at(vehicle_folder_path)
	for file_name: String in all_files:
		if file_name.get_extension().to_lower() == "tres":
			return vehicle_folder_path.path_join(file_name)
	return ""
func gather_vehicle_liveries(vehicle_folder_path: String, targetVehicle: vehicle_element) -> Array[Texture2D]:
	var images: Array[Texture2D] = []
	images.append_array(load_images_from_folder(vehicle_folder_path, targetVehicle))
	return images
func load_images_from_folder(folder_path: String, targetVehicle: vehicle_element) -> Array[ImageTexture]:
	var results: Array[ImageTexture] = []
	var temp_livery_cache: Dictionary = {}
	var err = DirAccess.make_dir_recursive_absolute(folder_path)
	var all_files: PackedStringArray = DirAccess.get_files_at(folder_path)
	for file_name: String in all_files:
		var ext: String = file_name.get_extension().to_lower()
		if ext == "png" or ext == "jpg" or ext == "jpeg" or ext == "bmp":
			var full_path: String = folder_path.path_join(file_name)
			var img: Image = Image.load_from_file(full_path)
			if img != null:
				if img.get_size().x > 1024 or img.get_size().y > 1024:
					img.resize(1024, 1024, Image.INTERPOLATE_BILINEAR)
				img.compress(Image.COMPRESS_S3TC)
				var processed_image: ImageTexture = image_to_texture(img, file_name)
				processed_image.resource_name = full_path
				temp_livery_cache.set(processed_image.resource_name, processed_image as Texture2D)
				results.append(processed_image)
	if results.size() == 0:
		push_warning("No valid addon liveries for %s found at location %s" % [targetVehicle.vehicle_name, folder_path])
	else:
		print("Successfully loaded %d addon liveries for vehicle %s" % [temp_livery_cache.keys().size(), targetVehicle.vehicle_name])
	targetVehicle.livery_cache_dictionary = temp_livery_cache
	return results
func load_mod_liveries_for_vanilla_vehicles(curr_class: vehicle_class, curr_vehicle: vehicle_element):
	var vanilla_vehicle_class_folder_path: String = VEHICLE_MOD_CONTENT_DIRECTORY %curr_class._name
	var vanilla_vehicle_mod_root_folder_path: String = vanilla_vehicle_class_folder_path.path_join(curr_vehicle.vehicle_name)
	var vanilla_vehicle_mod_livery_folder_path: String = vanilla_vehicle_mod_root_folder_path.path_join("LIVERIES")
	var err = DirAccess.make_dir_recursive_absolute(vanilla_vehicle_mod_livery_folder_path)
	var processed_image_textures: Array[ImageTexture] = load_images_from_folder(vanilla_vehicle_mod_livery_folder_path, curr_vehicle)
func image_to_texture(img: Image, image_name: String = "") -> ImageTexture:
	if img != null:
		return ImageTexture.create_from_image(img)
	else:
		push_error("unable to convert the raw image %s to an ImageTexture (Texture2D)" %image_name)
		return null
