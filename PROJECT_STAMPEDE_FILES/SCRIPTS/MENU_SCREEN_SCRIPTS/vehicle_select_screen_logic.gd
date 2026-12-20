extends AnimatedUIController
const SPEED_BBCODE_HEADER: String = "[color=#ffd000]SPEED: [/color] "
@export var level_to_load: String = "res://PROJECT_STAMPEDE_FILES/SCENES/MESA_ZONE/mesaCircuit_eve_R.tscn"
@export var sceneDriverModel: driverAnimation
@export var next_menu_transition_name: String = "loading screen"
@export var prev_menu_transition_name: String = "zone explorer"
@export var vehicle_customize_menu_transition_name: String = "customization"
@export var vehicleSpawnPoint: Node3D
@export var vehicleNameText: Label
@export var vehicleClassNameText: Label
@export var vehicleClassDescription: Label
@export var currentRankText: Label
@export var stats_bar_speed: TextureProgressBar
@export var stats_bar_accel: TextureProgressBar
@export var stats_bar_boost: TextureProgressBar
@export var stats_bar_control: TextureProgressBar
@export var stats_bar_strength: TextureProgressBar
@export var vehicleLockedIcon: AnimatedUIController
@export var vehicleClassUnavailableForEventIcon: AnimationComponent
@export var vehicleLockedText: Label
var current_class_selected_index: int
var current_vehicle_selected_index: int
var current_driver_male: bool
var current_class_selected_name: String
var current_vehicle_selected_name: String
var current_vehicle_selected_prefab_path: String
var current_vehicle_instance: VehicleController
@export var debug_selected_vehicle_text: Label
var debug_vehicle_select_text_format: String = "SELECTED CLASS: %s \n \t\t\t\t\t\t\t\t\t\t\t\tSELECTED VEHICLE: %s \n \t\t\t\t\t\t\t\t\t\t\t\tLOCKED: %s \n \t\t\t\t\t\t\t\t\t\t\t\tPREFAB PATH: %s \t\t\t\t\t\t\t\t\t\t\t\t"
func ready():
	vehicleLockedIcon.visible = false
	vehicleClassUnavailableForEventIcon.hide_with_animation()
func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if not visible: return
	if MXGarage.menu_blocked(): return
	if Input.is_action_just_pressed("ui_left") or Input.is_action_just_pressed("ui_down"):
		_previous_vehicle_in_class()
	elif Input.is_action_just_pressed("ui_right") or Input.is_action_just_pressed("ui_up"):
		_next_vehicle_in_class()
	elif Input.is_action_just_pressed("ui_cancel"):
		play_button_cancel_sound.emit()
		_open_zone_explorer_screen()
	elif Input.is_action_just_pressed("ui_accept"):
		play_button_click_sound.emit()
		_open_loading_screen()
	elif Input.is_action_just_pressed("ui_customize_vehicle"):
		play_button_click_sound.emit()
		_open_vehicle_customization_screen()
	if Input.is_action_just_pressed("ui_change_driver_gender"):
		GlobalVariables.current_driver_male = not GlobalVariables.current_driver_male
		sceneDriverModel.switch_driver_gender(GlobalVariables.current_driver_male)
func spawn_first_vehicle() -> void:
	await GlobalVariables.vehicleSaveLoadingSuccess
	cycle_selected_vehicle_class(1)
	_update_vehicle_text()
func _update_vehicle_text():
	vehicleNameText.text = GlobalVariables.vehicle_class_library_instance.vehicleData[current_class_selected_index].vehicle_list[current_vehicle_selected_index].vehicle_name
	vehicleClassNameText.text = GlobalVariables.vehicle_class_library_instance.vehicleData[current_class_selected_index]._name
	vehicleClassDescription.text = GlobalVariables.vehicle_class_library_instance.vehicleData[current_class_selected_index].class_description
	stats_bar_speed.value = GlobalVariables.vehicle_class_library_instance.vehicleData[current_class_selected_index].m_speed
	stats_bar_accel.value = GlobalVariables.vehicle_class_library_instance.vehicleData[current_class_selected_index].m_accel
	stats_bar_boost.value = GlobalVariables.vehicle_class_library_instance.vehicleData[current_class_selected_index].m_boostSpeed
	stats_bar_control.value = GlobalVariables.vehicle_class_library_instance.vehicleData[current_class_selected_index].m_handling
	stats_bar_strength.value = GlobalVariables.vehicle_class_library_instance.vehicleData[current_class_selected_index].m_strength
var selected_vehicle_locked: bool
func instantiate_vehicle(new_instance: VehicleController, vehicle_class_data: vehicle_class, vehicle_element_data: vehicle_element, path: String):
	add_child(new_instance)
	if current_vehicle_instance:
		current_vehicle_instance.queue_free()
	current_vehicle_instance = new_instance
	current_vehicle_instance.destroy_chase_camera()
	current_vehicle_instance.character_model_disable_override = true
	current_vehicle_instance.disabledForCountdown = true
	current_vehicle_instance.global_position = vehicleSpawnPoint.global_position
	current_vehicle_instance.rotation = vehicleSpawnPoint.rotation
	VehicleRegistry.selected_vehicle = path
	VehicleRegistry.currentVehicleInstance = current_vehicle_instance
	if VehicleRegistry.unlocked_vehicles.has(vehicle_element_data.vehicle_name):
		vehicle_element_data.vehicleLocked = false
	selected_vehicle_locked = vehicle_element_data.vehicleLocked
	if vehicle_element_data.vehicleLocked:
		vehicleLockedIcon.enable_visibility_animated()
		vehicleLockedText.text = vehicle_element_data.unlock_text
	elif vehicleLockedIcon.visible:
		vehicleLockedIcon.disable_visibility_animated()
	GlobalVariables.populate_vehicle_data_in_vehicle_library_instance(GlobalVariables.vehicle_class_library_instance, vehicle_class_data, vehicle_element_data)
	vehicle_element_data.add_vanilla_liveries_to_cache()
	GlobalTextureManager.currentSelectedVehicleLiveryKeys = PackedStringArray(vehicle_element_data.livery_cache_dictionary.keys())
	reset_to_default_livery(vehicle_element_data, vehicle_element_data.default_livery_key)
	_update_vehicle_text()
func cycle_selected_vehicle(direction: int = 1):
	var vehicle_class_ref: vehicle_class = GlobalVariables.vehicle_class_library_instance.vehicleData[current_class_selected_index]
	var vehicle_list_ref: Array[vehicle_element] = vehicle_class_ref.vehicle_list
	if vehicle_list_ref.is_empty():
		push_error("ERROR Vehicle list for the requested class is empty!")
		return
	if not vehicle_list_ref.size() <= 1:
		current_vehicle_selected_index = (current_vehicle_selected_index + direction) %vehicle_list_ref.size()
	else:
		current_vehicle_selected_index = 0
	var path: String = vehicle_list_ref[current_vehicle_selected_index].get_vehicle_prefab_resource_path()
	var current_element: vehicle_element = vehicle_list_ref[current_vehicle_selected_index]
	var new_instance = load(path).instantiate() as VehicleController
	instantiate_vehicle(new_instance, vehicle_class_ref, current_element, path)
func cycle_selected_vehicle_class(direction: int = 1):
	current_vehicle_selected_index = 0
	var vehicle_list_ref: Array[vehicle_class] = GlobalVariables.vehicle_class_library_instance.vehicleData
	if vehicle_list_ref.is_empty():
		push_error("Vehicle Library list is empty!")
		return
	current_class_selected_index = (current_class_selected_index + direction) %vehicle_list_ref.size()
	var path: String = vehicle_list_ref[current_class_selected_index].vehicle_list[current_vehicle_selected_index].get_vehicle_prefab_resource_path()
	var new_instance = load(path).instantiate() as VehicleController
	var curr_class: vehicle_class = vehicle_list_ref[current_class_selected_index]
	var current_element: vehicle_element = curr_class.vehicle_list[current_vehicle_selected_index]
	instantiate_vehicle(new_instance, curr_class, current_element, path)
func reset_to_default_livery(vehicle_element_data: vehicle_element, desired_key: String):
	var default_livery: Texture2D = vehicle_element_data.get_livery_from_cache(desired_key)
	VehicleRegistry.currentVehicleElement.last_stored_livery_key = desired_key
	VehicleRegistry.currentVehicleInstance._apply_custom_livery(default_livery)
func _next_vehicle_in_class():
	play_button_hover_sound.emit()
	cycle_selected_vehicle(1)
	pass
func _previous_vehicle_in_class():
	play_button_hover_sound.emit()
	cycle_selected_vehicle(-1)
	pass
func _next_vehicle_class():
	play_button_hover_sound.emit()
	cycle_selected_vehicle_class(1)
	pass
func _previous_vehicle_class():
	play_button_hover_sound.emit()
	cycle_selected_vehicle_class(-1)
	pass
func _open_zone_explorer_screen():
	MXGarage.city = false
	request_transition.emit(prev_menu_transition_name)
func _open_loading_screen():
	if MXGarage.city:
		MXGarage.enter_city()
		return
	if selected_vehicle_locked:
		print("MX WORLD: test ride of a bike you do not own yet")
	request_transition.emit(next_menu_transition_name)
func _open_vehicle_customization_screen():
	request_transition.emit(vehicle_customize_menu_transition_name)
	toggle_free_orbit_camera.emit()
