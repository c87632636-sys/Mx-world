extends AnimatedUIController
@export var main_menu_screen: String = "main menu"
@export var optionsScreenContainer: Control
@export var optionScreens: Dictionary
@export var optionsPanelObject: AnimatedUIController
@export var optionsTabButtonGroup: ButtonGroup
@export var default_screen_ID: String = "title screen"
@export var credits_screen: String = "credits"
@export var art_gallery: String = "art gallery"
@export var driver_stats_screen: String = "driver stats"
@export_category ("Gameplay Settings")
@export var gameplay_takedown_camera_toggle: ButtonGroup
@export var gameplay_ai_racer_nametags_toggle: ButtonGroup
@export var gameplay_motion_blur_toggle: ButtonGroup
@export var camera_FOV_adjust_slider: HSlider
@export var camera_boosting_pull_adjust_slider: HSlider
@export var hud_shake_intensity_slider: HSlider
@export_category ("Graphics Settings")
@export var graphics_resolution_dropdown: OptionButton
@export var graphics_V_sync_toggle: OptionButton
@export var graphics_fullscreen_toggle: OptionButton
@export var graphics_particle_density_slider: HSlider
@export var graphics_shadow_dist_slider: HSlider
@export var graphics_render_distance_slider: HSlider
@export_category ("Audio Settings")
@export var master_volume_slider: HSlider
@export var vehicle_volume_slider: HSlider
@export var ambience_volume_slider: HSlider
@export var music_volume_slider: HSlider
@export var ui_volume_slider: HSlider
@export_category ("Controls Settings")
@export_category ("Mods Settings")
@export_category ("Extras Settings")
var driver_stats_panel_visible: bool
var current_options_screen: Control
var currentPressedTab: BaseButton
var driver_stats_text_format: String = " TAKEDOWNS : %d \n\n \t\t\t\t\t\t\t\tEVENTS WON : %d \n\n \t\t\t\t\t\t\t\tVEHICLES TRASHED : %d \n\n \t\t\t\t\t\t\t\tDISTANCE BOOSTED : %.1f MI \n\n \t\t\t\t\t\t\t\tDISTANCE DRIFTED : %.1f MI \n\n \t\t\t\t\t\t\t\tTIME PLAYED : %.1f HOURS"
func _ready() -> void:
	GlobalVariables._saved_game_loaded.connect(initialize_options)
	call_deferred("connect_slider_signals")
	call_deferred("connect_gameplay_button_group_signals")
	call_deferred("initialize_graphics_dropdown_options")
	for child in optionsScreenContainer.get_children():
		if child is options_screen:
			optionScreens[child.screen_name.to_lower()] = child
			child.visible = false
	call_deferred("change_screen", default_screen_ID)
func initialize_options():
	GlobalVariables.master_sound_volume_db = 1.0
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SecondMaster"), linear_to_db(GlobalVariables.master_sound_volume_db))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("UI_Sounds"), linear_to_db(GlobalVariables.UI_volume_db))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Vehicles"), linear_to_db(GlobalVariables.vehicle_volume_db))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Ambience"), linear_to_db(GlobalVariables.level_ambience_volume_db))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(GlobalVariables.music_volume_db))
	populate_fullscreen_dropdown_menu()
	populate_resolution_dropdown_menu()
	populate_Vsync_dropdown_menu()
	update_resolution_setting(GlobalVariables.screen_resolution_setting)
	update_fullscreen_setting(GlobalVariables.fullscreen_setting)
	update_V_sync_settings(GlobalVariables.V_sync_setting)
	graphics_particle_density_slider.value = GlobalVariables.particle_effect_density
	graphics_shadow_dist_slider.value = GlobalVariables.shadow_distance
	graphics_render_distance_slider.value = GlobalVariables.terrain3D_mesh_size
	ui_volume_slider.value = GlobalVariables.UI_volume_db
	music_volume_slider.value = GlobalVariables.music_volume_db
	vehicle_volume_slider.value = GlobalVariables.vehicle_volume_db
	ambience_volume_slider.value = GlobalVariables.level_ambience_volume_db
	master_volume_slider.value = GlobalVariables.master_sound_volume_db
	if GlobalVariables.takedown_camera_enabled:
		gameplay_takedown_camera_toggle.get_buttons()[0].button_pressed = true
	else:
		gameplay_takedown_camera_toggle.get_buttons()[1].button_pressed = true
	if GlobalVariables.show_AI_nametags:
		gameplay_ai_racer_nametags_toggle.get_buttons()[0].button_pressed = true
	else:
		gameplay_ai_racer_nametags_toggle.get_buttons()[1].button_pressed = true
	if GlobalVariables.enable_motion_blur:
		gameplay_motion_blur_toggle.get_buttons()[0].button_pressed = true
	else:
		gameplay_motion_blur_toggle.get_buttons()[1].button_pressed = true
	camera_FOV_adjust_slider.value = GlobalVariables.camera_boost_FOV_factor
	camera_boosting_pull_adjust_slider.value = GlobalVariables.camera_boost_distance_pull_amount
	hud_shake_intensity_slider.value = GlobalVariables.hud_shake_intensity
func change_screen(target_name: String) -> void:
	if current_options_screen:
		current_options_screen.visible = false
		optionsPanelObject.call_deferred("disable_visibility_animated")
		await optionsPanelObject.ready_to_transition_to_new_screen
	var chosen_screen: Control = optionScreens.get(target_name)
	for screen: Control in optionScreens.values():
		if screen == chosen_screen:
			current_options_screen = screen
		else:
			screen.visible = false
	current_options_screen.visible = true
	optionsPanelObject.call_deferred("enable_visibility_animated")
func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_options_next_tab") and not event.is_echo():
		currentPressedTab = optionsTabButtonGroup.get_pressed_button()
		var next_neighbor: NodePath = currentPressedTab.focus_neighbor_right
		if next_neighbor.is_empty():
			push_error("next options tab for %S is null!" %currentPressedTab.name)
			return
		var next_potential_focus: BaseButton = currentPressedTab.get_node(next_neighbor)
		if next_potential_focus == null: return
		next_potential_focus.grab_focus()
		next_potential_focus.button_pressed = true
		currentPressedTab = next_potential_focus
		print("current focused tab is %s" %next_neighbor)
	elif Input.is_action_just_pressed("ui_options_previous_tab") and not event.is_echo():
		currentPressedTab = optionsTabButtonGroup.get_pressed_button()
		var next_neighbor: NodePath = currentPressedTab.focus_neighbor_left
		if next_neighbor.is_empty():
			push_error("next options tab is null!")
			return
		var next_potential_focus: BaseButton = currentPressedTab.get_node(next_neighbor)
		if next_potential_focus == null: return
		next_potential_focus.grab_focus()
		next_potential_focus.button_pressed = true
		currentPressedTab = next_potential_focus
		print("current focused tab is %s" %next_neighbor)
	elif Input.is_action_just_pressed("ui_cancel"):
		open_previous_screen()
		play_button_cancel_sound.emit()
	elif event.is_action_pressed("ui_open_driver_statistics_screen"):
		request_transition.emit(driver_stats_screen)
func initialize_graphics_dropdown_options() -> void:
	graphics_resolution_dropdown.item_selected.connect(update_resolution_setting)
	graphics_V_sync_toggle.item_selected.connect(update_V_sync_settings)
	graphics_fullscreen_toggle.item_selected.connect(update_fullscreen_setting)
func connect_gameplay_button_group_signals() -> void:
	gameplay_takedown_camera_toggle.pressed.connect(update_takedown_camera_toggle_setting)
	gameplay_ai_racer_nametags_toggle.pressed.connect(update_ai_nametag_toggle_setting)
	gameplay_motion_blur_toggle.pressed.connect(update_motion_blur_toggle_setting)
func populate_Vsync_dropdown_menu() -> void:
	for vsync_mode: String in GlobalVariables.VSYNC_MODE_ARRAY:
		graphics_V_sync_toggle.add_item(vsync_mode)
	graphics_V_sync_toggle.selected = GlobalVariables.V_sync_setting
func update_V_sync_settings(dropdown_setting: int) -> void:
	match dropdown_setting:
		0:
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ADAPTIVE)
		1:
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
		2:
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		3:
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_MAILBOX)
	GlobalVariables.V_sync_setting = dropdown_setting
	pass
func populate_fullscreen_dropdown_menu() -> void:
	for window_mode: String in GlobalVariables.WINDOW_MODE_ARRAY:
		graphics_fullscreen_toggle.add_item(window_mode)
	graphics_fullscreen_toggle.selected = GlobalVariables.fullscreen_setting
func update_fullscreen_setting(dropdown_setting: int) -> void:
	match dropdown_setting:
		0:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
		1:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
		2:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
		3:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	await get_tree().process_frame
	var screen_size: Vector2i = DisplayServer.screen_get_size()
	var window_size: Vector2i = DisplayServer.window_get_size()
	DisplayServer.window_set_position( (screen_size - window_size) / 2)
	GlobalVariables.fullscreen_setting = dropdown_setting
	pass
func populate_resolution_dropdown_menu() -> void:
	for resolution: String in GlobalVariables.RESOLUTION_DICTIONARY.keys():
		graphics_resolution_dropdown.add_item(resolution)
	graphics_resolution_dropdown.selected = GlobalVariables.screen_resolution_setting
func update_resolution_setting(dropdown_setting: int) -> void:
	DisplayServer.window_set_size(GlobalVariables.RESOLUTION_DICTIONARY.values()[dropdown_setting])
	GlobalVariables.screen_resolution_setting = dropdown_setting
	pass
func update_takedown_camera_toggle_setting(button_pressed: Button) -> void:
	GlobalVariables.takedown_camera_enabled = button_pressed == gameplay_takedown_camera_toggle.get_buttons()[0]
	print("Takedown camera enabled : %s" %GlobalVariables.takedown_camera_enabled)
func update_ai_nametag_toggle_setting(button_pressed: Button) -> void:
	GlobalVariables.show_AI_nametags = button_pressed == gameplay_ai_racer_nametags_toggle.get_buttons()[0]
	print("AI nametags enabled : %s" %GlobalVariables.show_AI_nametags)
func update_motion_blur_toggle_setting(button_pressed: Button) -> void:
	GlobalVariables.enable_motion_blur = button_pressed == gameplay_motion_blur_toggle.get_buttons()[0]
	print("Motion blur enabled : %s" %GlobalVariables.enable_motion_blur)
func connect_slider_signals() -> void:
	music_volume_slider.value_changed.connect(update_music_volume)
	vehicle_volume_slider.value_changed.connect(update_vehicle_volume)
	ambience_volume_slider.value_changed.connect(update_ambience_volume)
	master_volume_slider.value_changed.connect(update_master_volume)
	ui_volume_slider.value_changed.connect(update_UI_volume)
	graphics_shadow_dist_slider.value_changed.connect(update_shadow_dist)
	graphics_render_distance_slider.value_changed.connect(update_render_dist)
	graphics_particle_density_slider.value_changed.connect(update_particle_density)
	camera_FOV_adjust_slider.value_changed.connect(update_camera_FOV_adjustment)
	camera_boosting_pull_adjust_slider.value_changed.connect(update_camera_boost_pull_adjustment)
	hud_shake_intensity_slider.value_changed.connect(update_hud_shake_adjustment)
func open_previous_screen():
	request_transition.emit(main_menu_screen)
func open_credits_screen():
	request_transition.emit(credits_screen)
func open_art_gallery():
	request_transition.emit(art_gallery)
func open_driver_stats_screen():
	request_transition.emit(driver_stats_screen)
func update_camera_FOV_adjustment(value: float) -> void:
	GlobalVariables.camera_boost_FOV_factor = value
func update_camera_boost_pull_adjustment(value: float) -> void:
	GlobalVariables.camera_boost_distance_pull_amount = value
func update_hud_shake_adjustment(value: float) -> void:
	GlobalVariables.hud_shake_intensity = value
func update_particle_density(value: float) -> void:
	GlobalVariables.particle_effect_density = value
func update_shadow_dist(value: float) -> void:
	GlobalVariables.shadow_distance = value
func update_render_dist(value: float) -> void:
	GlobalVariables.terrain3D_mesh_size = value
func update_master_volume(value: float) -> void:
	GlobalVariables.master_sound_volume_db = value
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SecondMaster"), linear_to_db(value))
func update_music_volume(value: float) -> void:
	GlobalVariables.music_volume_db = value
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(value))
func update_vehicle_volume(value: float) -> void:
	GlobalVariables.vehicle_volume_db = value
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Vehicles"), linear_to_db(value))
func update_ambience_volume(value: float) -> void:
	GlobalVariables.level_ambience_volume_db = value
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Ambience"), linear_to_db(value))
func update_UI_volume(value: float) -> void:
	GlobalVariables.UI_volume_db = value
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("UI_Sounds"), linear_to_db(value))
func reload_custom_liveries_into_memory():
	if GlobalVariables.vehicle_class_library_instance == null:
		push_error("Vehicle class library instance is null or invalid")
		return
func open_game_mods_folder():
	var global_mod_folder_path = ProjectSettings.globalize_path("user://mods/")
	var err = OS.shell_open(global_mod_folder_path)
	if not err == OK:
		push_warning("Failed to open the file exlorer to the Mod Folder directory, trying again...")
		var err2 = OS.shell_open("file://" + global_mod_folder_path)
func open_screenshots_folder():
	var global_mod_folder_path = ProjectSettings.globalize_path(GlobalVariables.SCREENSHOT_FILE_PATH)
	var err = OS.shell_open(global_mod_folder_path)
	if not err == OK:
		push_warning("Failed to open the file exlorer to the Screenshot directory, trying again...")
		var err2 = OS.shell_open("file://" + global_mod_folder_path)
func open_email_to_developer():
	OS.shell_open("mailto:gdirectrix@gmail.com")
func open_discord_invite():
	OS.shell_open("https://discord.com/invite/AKx92wTg5H")
func _on_show_kb_controls_button_mouse_entered() -> void:
	pass
