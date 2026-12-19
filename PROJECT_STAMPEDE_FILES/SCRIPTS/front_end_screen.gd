extends Control
@export_category ("Vehicle Data")
@export var vehicleData: Array[vehicle_class] = []
@export var vehicleClassesLockedByDefault: Array[String]
@export_category ("Primary Menu Screens")
@export_multiline var low_rank_flavor_texts: Array[String]
@export_multiline var medium_rank_flavor_texts: Array[String]
@export_multiline var high_rank_flavor_texts: Array[String]
@export var titleScreen: Control
@export var mainMenuScreen: AnimatedUIController
@export var eventSelectScreen: AnimatedUIController
@export var eventSelectInformationPanel: AnimationComponent
@export var eventSelectScreenArtwork: CanvasLayer
@export var eventSelectScreenGUI: CanvasLayer
@export var eventSelectScreenCamera: Camera2D
@export var vehicleSelctScreen: Control
@export var LoadingScreen: Control
@export var proceedToVehicleSelectButton: BaseButton
@export var eventDescTextMapExplorer: Label
@export var vehiclethumbnailImage: TextureRect
@export var currentXPlabel: Label
@export var nextRankXPlabel: Label
@export var currentFestivalRankText: Label
@export var currentFestivalRankText2: Label
@export_category ("Secondary Screens")
@export var optionsScreen: Control
@export var creditsScreen: Control
@export var gamepadControlsScreen: Control
@export var buttonClickSound: AudioStreamPlayer2D
@export var buttonCursorEnterSound: AudioStreamPlayer2D
@export var loadingScreenText: Label
@export_category ("Vehicle Select Screen Items")
@export var vehicleNameText: Label
@export var vehicleStatsText: Label
@export var vehicleClassNameText: Label
@export_category ("Camera Positions")
@export var sceneCamera: Node3D
@export var titleScreenPosition: Node3D
@export var mainMenuScreenPosition: Node3D
@export var eventSelectScreenPosition: Node3D
@export var vehicleSelectScreenPosition: Node3D
@export var optionsMenuScreenPosition: Node3D
@export var loadingScreenPosition: Node3D
@export var eventSelectTreeCameraOffset: Vector2
@export var eventSelectTreeFocusedZoom: Vector2
var desiredCameraPos: Vector3
var desiredCameraRot: Vector3
@export var current_event_string: String
var chosenClassID: int = 0
var chosenClassVehicleID: int = 0
var dummyEmptyStringArray: Array[String] = []
var currentFestRank: String
var XP_req_for_next_rank: int
var eventSelectCameraOriginalPosition: Vector2
var unlockedByDefaultClasses: Array[String]
func _ready():
	AudioServer.set_bus_volume_db(0, 0.0)
	Engine.time_scale = 1.0
	unlock_vehicles()
	get_tree().paused = false
	chosenClassID = 0
	chosenClassVehicleID = 0
	update_festival_rank()
	desiredCameraPos = titleScreenPosition.global_transform.origin
	GlobalVariables.current_event_description = ""
	titleScreen.visible = true
	mainMenuScreen.visible = false
	eventSelectScreen.visible = false
	eventSelectScreenArtwork.visible = false
	eventSelectInformationPanel.target.visible = false
	eventSelectScreenGUI.visible = false
	vehicleSelctScreen.visible = false
	optionsScreen.visible = false
	LoadingScreen.visible = false
	eventSelectCameraOriginalPosition = eventSelectScreenCamera.position
	pass
func unlock_vehicles():
	GlobalVariables.load_game_variables()
	updateUnlockedVehicleList()
	if (GlobalVariables.most_recent_event_passed and GlobalVariables.vehicle_classes_completing_this_event_will_unlock.size() > 0):
		for currClass: vehicle_class in vehicleData:
			if GlobalVariables.vehicle_classes_completing_this_event_will_unlock.has(currClass._name):
				currClass.vehicleClassLocked = false
				GlobalVariables.vehicle_classes_currently_unlocked.append(currClass._name)
				print("The " + currClass._name + " is now unlocked! Now go get it dirty!")
				updateUnlockedVehicleList()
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
	pass
func play_cursor_enter_sound():
	buttonCursorEnterSound.play()
func play_button_click_sound():
	buttonClickSound.play()
func _open_main_menu():
	update_festival_rank()
	play_button_click_sound()
	desiredCameraPos = mainMenuScreenPosition.global_transform.origin
	desiredCameraRot = mainMenuScreenPosition.rotation
	if mapExplorerEventInfoPanelVisible:
		_close_map_explorer_info_panel()
	else:
		titleScreen.visible = false
		mainMenuScreen.enable_visibility_animated()
		eventSelectScreen.disable_visibility_animated()
		eventSelectScreenArtwork.visible = false
		eventSelectScreenGUI.visible = false
		optionsScreen.visible = false
		gamepadControlsScreen.visible = false
		creditsScreen.visible = false
	pass
func _open_credits_screen():
	gamepadControlsScreen.visible = false
	creditsScreen.visible = true
	pass
func _open_gamePad_controls_screen():
	gamepadControlsScreen.visible = true
	creditsScreen.visible = false
	pass
func _open_options_menu():
	update_festival_rank()
	play_button_click_sound()
	desiredCameraPos = optionsMenuScreenPosition.global_transform.origin
	desiredCameraRot = optionsMenuScreenPosition.rotation
	titleScreen.visible = false
	mainMenuScreen.visible = false
	optionsScreen.visible = true
	pass
var chose_event: bool
func _open_map_explorer():
	update_festival_rank()
	play_button_click_sound()
	if mapExplorerEventInfoPanelVisible:
		_close_map_explorer_info_panel()
	desiredCameraPos = eventSelectScreenPosition.global_transform.origin
	desiredCameraRot = eventSelectScreenPosition.rotation
	eventSelectScreen.visible = true
	mainMenuScreen.disable_visibility_animated()
	eventSelectScreenArtwork.visible = true
	eventSelectScreenGUI.visible = true
	vehicleSelctScreen.visible = false
	pass
var currTween: Tween
func tween_lerp_node2D(target: Object, property: String, seconds: float, final_value: Variant, transition: Tween.TransitionType, easing: Tween.EaseType) -> void:
	var tween: Tween = get_tree().create_tween()
	tween.set_parallel(false)
	tween.tween_property(target, property, final_value, seconds).set_trans(transition).set_ease(easing)
var mapExplorerEventInfoPanelVisible: bool
func _open_map_explorer_info_panel():
	mapExplorerEventInfoPanelVisible = true
	eventSelectInformationPanel.target.visible = true
	eventSelectInformationPanel.play_forward()
	tween_lerp_node2D(eventSelectScreenCamera, "zoom", 0.2, eventSelectTreeFocusedZoom, Tween.TRANS_LINEAR, Tween.EASE_IN)
	tween_lerp_node2D(eventSelectScreenCamera, "position", 0.2, GlobalVariables.currentEventTreeNodePos + eventSelectTreeCameraOffset, Tween.TRANS_LINEAR, Tween.EASE_IN)
func _close_map_explorer_info_panel():
	mapExplorerEventInfoPanelVisible = false
	eventSelectInformationPanel.play_backward()
	tween_lerp_node2D(eventSelectScreenCamera, "position", 0.2, eventSelectCameraOriginalPosition, Tween.TRANS_LINEAR, Tween.EASE_IN)
	tween_lerp_node2D(eventSelectScreenCamera, "zoom", 0.2, Vector2.ONE, Tween.TRANS_LINEAR, Tween.EASE_IN)
var rng: int
func _show_loading_screen():
	if (GlobalVariables.currentFestivalRank <= 2):
		rng = randi_range(0, low_rank_flavor_texts.size() - 1)
		loadingScreenText.text = low_rank_flavor_texts[rng] + " - REED"
	if (GlobalVariables.currentFestivalRank > 2 and GlobalVariables.currentFestivalRank <= 6):
		rng = randi_range(0, medium_rank_flavor_texts.size() - 1)
		loadingScreenText.text = medium_rank_flavor_texts[rng] + " - REED"
	if (GlobalVariables.currentFestivalRank > 6):
		rng = randi_range(0, high_rank_flavor_texts.size() - 1)
		loadingScreenText.text = high_rank_flavor_texts[rng] + " - REED"
	play_button_click_sound()
	vehicleSelctScreen.visible = false
	LoadingScreen.visible = true
	desiredCameraPos = loadingScreenPosition.global_transform.origin
	desiredCameraRot = loadingScreenPosition.rotation
	pass
func _process(delta: float) -> void:
	sceneCamera.global_transform.origin = lerp(sceneCamera.global_transform.origin, desiredCameraPos, delta * 5.0)
	sceneCamera.rotation = lerp(sceneCamera.rotation, desiredCameraRot, delta * 5.0)
	proceedToVehicleSelectButton.disabled = (GlobalVariables.current_event_description == "")
	if (GlobalVariables.current_event_description != ""):
		eventDescTextMapExplorer.text = GlobalVariables.current_event_description
	else:
		eventDescTextMapExplorer.text = "CLICK ON EVENTS TO VIEW THEIR DETAILS!"
func update_festival_rank():
	for i: int in range(0, GlobalVariables.festivalRankXPCriteria.size() - 1):
		if GlobalVariables.current_player_XP >= GlobalVariables.festivalRankXPCriteria[i]:
			currentFestRank = GlobalVariables.festivalRankNames[i]
			GlobalVariables.currentFestivalRank = i
	if (GlobalVariables.currentFestivalRank < GlobalVariables.festivalRankNames.size() - 1):
		XP_req_for_next_rank = GlobalVariables.festivalRankXPCriteria[GlobalVariables.currentFestivalRank + 1] - GlobalVariables.current_player_XP
	else:
		XP_req_for_next_rank = 0
	currentXPlabel.text = "YOUR XP : " + str(GlobalVariables.current_player_XP)
	nextRankXPlabel.text = "NEXT RANK : " + str(XP_req_for_next_rank) + " XP"
	currentFestivalRankText.text = currentFestRank
	currentFestivalRankText2.text = currentFestRank
	pass
func _open_vehicle_select():
	play_button_click_sound()
	desiredCameraPos = vehicleSelectScreenPosition.global_transform.origin
	desiredCameraRot = vehicleSelectScreenPosition.rotation
	eventSelectScreen.disable_visibility_animated()
	_close_map_explorer_info_panel()
	vehicleSelctScreen.visible = true
	GlobalVariables.chosen_class = 0
	GlobalVariables.chosen_class_vehicle = 0
	pass
func _quit_game():
	get_tree().paused = false
	get_tree().quit()
	pass
func _load_chosen_level():
	_show_loading_screen()
	GlobalVariables.chosen_class = chosenClassID
	GlobalVariables.chosen_class_vehicle = chosenClassVehicleID
	GlobalVariables.disable_new_game_profile = true
	GlobalVariables.save_game()
	await get_tree().create_timer(10).timeout
	get_tree().change_scene_to_file(GlobalVariables.current_scene_path)
	pass
