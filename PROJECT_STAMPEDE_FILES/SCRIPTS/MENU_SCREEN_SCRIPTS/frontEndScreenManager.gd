extends Control
@export var vehicle_select_screen: Control
@export var mainCameraController: frontEndCameraOrbitController
@export var defaultMainCameraPos: Node3D
@export var vehicleData: Array[vehicle_class] = []
@export var vehicleClassesLockedByDefault: Array[String]
@export var screens: Dictionary
var current_screen: AnimatedUIController
@export var default_screen_ID: String = "title screen"
@export var festival_mode_return_screen_ID: String = "zone explorer"
@export var afterparty_mode_return_screen_ID: String = "afterparty menu"
@export var buttonCancelSound: AudioStreamPlayer
@export var buttonClickSound: AudioStreamPlayer
@export var buttonCursorEnterSound: AudioStreamPlayer
@export var liverySpraySound: AudioStreamPlayer
@export var backgroundAmbienceTrack: AudioStreamPlayer
@export var currentMusicTrackNotification: AnimationComponent
@export var menuMusic: MusicManager
@export var currentSongNameText: Label
var current_event_string: String
var dummyEmptyStringArray: Array[String] = []
var currentFestRank: String
var XP_req_for_next_rank: int
var eventSelectCameraOriginalPosition: Vector2
var unlockedByDefaultClasses: Array[String]
func fade_in_audio(initial_value: float, fade_speed: float) -> void:
	AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index("Music"), 0, true)
	AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index("Music"), 1, true)
	var fadeTween: Tween = create_tween()
	fadeTween.tween_method(update_volume, initial_value, 0.0, fade_speed)
func update_volume(value: float):
	menuMusic.audio_player.volume_db = value
func randomize_ambience_noise_pitch() -> void:
	backgroundAmbienceTrack.pitch_scale = randf_range(0.98, 1.05)
	backgroundAmbienceTrack.play()
func _ready():
	firstSongInitialized = false
	backgroundAmbienceTrack.finished.connect(randomize_ambience_noise_pitch)
	fade_in_audio(-100.0, 1.0)
	Engine.time_scale = 1.0
	vehicle_select_screen.spawn_first_vehicle()
	GlobalVariables.current_event_description = ""
	VehicleRegistry.current_event_starting_grid_spawn_points = []
	mainCameraController.camera.global_position = defaultMainCameraPos.global_position
	mainCameraController.camera.rotation = defaultMainCameraPos.rotation
	get_tree().paused = false
	update_festival_rank()
	call_deferred("unlock_vehicles")
	for child in get_children():
		if child is AnimatedUIController:
			screens[child.screen_ID.to_lower()] = child
			child.visible = false
			child.request_transition.connect(change_screen)
			child.main_menu_camera_position.connect(_animate_main_menu_camera)
			child.play_button_click_sound.connect(play_button_click_sound)
			child.play_button_hover_sound.connect(play_cursor_enter_sound)
			child.toggle_free_orbit_camera.connect(toggle_free_camera_orbit_mode)
			child.play_livery_spray_sound.connect(play_livery_spraying_sound)
			child.play_button_cancel_sound.connect(play_button_cancel_sound)
	if !GlobalVariables.save_game_loaded:
		call_deferred("change_screen", default_screen_ID)
	else:
		call_deferred("change_screen", festival_mode_return_screen_ID)
	menuMusic.audio_player.finished.connect(change_song.bind(true))
	change_song(false)
var desired_cam_pos: Vector3
var desired_cam_rot: Vector3
func change_song(display_song_notification: bool) -> void:
	if menuMusic.audio_streams.is_empty(): return
	if display_song_notification and not currentMusicTrackNotification.is_animating:
		currentMusicTrackNotification.target.visible = true
		currentMusicTrackNotification.play_forward()
	menuMusic.play_random()
	currentSongNameText.text = menuMusic.get_audio_file_name()
func toggle_free_camera_orbit_mode() -> void:
	mainCameraController.cam_orbit_mode_enabled = not mainCameraController.cam_orbit_mode_enabled
func _animate_main_menu_camera(targ_pos: Vector3, targ_rot: Vector3) -> void:
	desired_cam_pos = targ_pos
	desired_cam_rot = targ_rot
func _process(delta: float) -> void:
	GlobalVariables.time_played += delta
	if not mainCameraController.cam_orbit_mode_enabled:
		mainCameraController.camera.global_position = lerp(mainCameraController.camera.global_position, desired_cam_pos, delta * 8.0)
		mainCameraController.camera.rotation = lerp(mainCameraController.camera.rotation, desired_cam_rot, delta * 8.0)
	if Input.is_action_just_pressed("ui_select"): change_song(true)
var firstSongInitialized: bool = false
func change_screen(target_name: String):
	if current_screen:
		current_screen.disable_visibility_animated()
		await current_screen.ready_to_transition_to_new_screen
	current_screen = screens.get(target_name)
	if current_screen:
		current_screen.enable_visibility_animated()
	if target_name == "main menu" and not firstSongInitialized and not menuMusic.audio_streams.is_empty():
		currentMusicTrackNotification.target.visible = true
		currentSongNameText.text = menuMusic.get_audio_file_name()
		currentMusicTrackNotification.play_forward()
		firstSongInitialized = true
func unlock_vehicles():
	GlobalVariables.load_game_variables()
	pass
func updateUnlockedVehicleList():
	if (GlobalVariables.disable_new_game_profile == false):
		GlobalVariables.vehicle_classes_completing_this_event_will_unlock = dummyEmptyStringArray
		for currClass: vehicle_class in vehicleData:
			if vehicleClassesLockedByDefault.has(currClass._name):
				currClass.vehicleClassLocked = true
				print(currClass._name + " is now locked by default!")
			else:
				currClass.vehicleClassLocked = false
				print(currClass._name + " is now unlocked by default!")
				GlobalVariables.vehicle_classes_currently_unlocked.append(currClass._name)
	else:
		for currClass: vehicle_class in vehicleData:
			if GlobalVariables.vehicle_classes_currently_unlocked.has(currClass._name):
				currClass.vehicleClassLocked = false
				print(currClass._name + " unlocked for current play session!")
			else:
				currClass.vehicleClassLocked = true
		GlobalVariables.save_game()
	pass
func update_festival_rank():
	for i: int in range(0, GlobalVariables.festivalRankXPCriteria.size() - 1):
		if GlobalVariables.current_player_XP >= GlobalVariables.festivalRankXPCriteria[i]:
			currentFestRank = GlobalVariables.festivalRankNames[i]
			GlobalVariables.currentFestivalRank = i
	pass
func play_cursor_enter_sound():
	buttonCursorEnterSound.play()
func play_button_click_sound():
	buttonClickSound.play()
func play_button_cancel_sound():
	buttonCancelSound.play()
func play_livery_spraying_sound():
	liverySpraySound.play()
