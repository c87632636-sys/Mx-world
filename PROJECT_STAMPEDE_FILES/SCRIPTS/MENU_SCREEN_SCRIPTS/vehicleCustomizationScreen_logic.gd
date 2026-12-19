extends AnimatedUIController
@export var last_menu_transition_name: String = "vehicle select"
var curr_vehicle_livery_index: int = 0
var current_livery_key: String
func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if not visible: return
	if Input.is_action_just_pressed("ui_left"):
		previous_livery()
	elif Input.is_action_just_pressed("ui_right"):
		next_livery()
	elif Input.is_action_just_pressed("ui_cancel"):
		back_to_vehicle_select_screen()
		play_button_cancel_sound.emit()
func apply_livery_to_vehicle(direction: int = 1):
	_play_livery_spray_sound()
	var livery_keys_list_ref: PackedStringArray = GlobalTextureManager.currentSelectedVehicleLiveryKeys
	if livery_keys_list_ref.size() <= 1:
		return
	curr_vehicle_livery_index = (curr_vehicle_livery_index + direction) %livery_keys_list_ref.size()
	var selected_livery_key: String = livery_keys_list_ref[curr_vehicle_livery_index]
	print("current livery key: %s" %selected_livery_key)
	VehicleRegistry.currentVehicleElement.last_stored_livery_key = selected_livery_key
	var selected_livery_texture: Texture2D = VehicleRegistry.currentVehicleElement.get_livery_from_cache(VehicleRegistry.currentVehicleElement.last_stored_livery_key)
	VehicleRegistry.currentVehicleInstance._apply_custom_livery(selected_livery_texture)
	print("applied livery %s to vehicle %s" % [VehicleRegistry.currentVehicleElement.last_stored_livery_key, VehicleRegistry.currentVehicleElement.vehicle_name])
func back_to_vehicle_select_screen() -> void:
	toggle_free_orbit_camera.emit()
	request_transition.emit(last_menu_transition_name)
func next_livery() -> void:
	apply_livery_to_vehicle(1)
func previous_livery() -> void:
	apply_livery_to_vehicle(-1)
