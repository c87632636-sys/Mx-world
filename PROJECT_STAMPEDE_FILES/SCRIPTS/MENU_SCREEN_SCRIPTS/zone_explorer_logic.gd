extends AnimatedUIController
@export var zoneUIContainers: Array[ZoneExplorerZoneUIContainer]
@export var currentZoneText: Label
@export var zoneScrollerDecorativeArt: Sprite2D
@export var zoneEventScrollContainer: ScrollContainer
@export var zoneEventScrollBackground: Control
@export var zoneScrollTransType: Tween.TransitionType
@export var zoneScrollEaseType: Tween.EaseType
@export var maxZoneExplorerHorizontalScrollPixels: int = 5760
@export var zoneContainerScrollIncrementPixels: int = 1920
@export var zoneLockedIcon: AnimatedUIController
@export var next_menu_transition_name: String = "vehicle select"
@export var prev_menu_transition_name: String = "main menu"
@export var festival_dominated_popup: AnimatedUIController
@export var festival_unlock_text: RichTextLabel
@export var eventSelectInformationPanel: AnimatedUIController
@export var eventSelectTrackThumbnail: TextureRect
@export var eventSelectInformationPanelConfirmButton: Control
@export var DirtSplatterGUI: Control
@export var eventSelectScreenArtwork: CanvasLayer
@export var eventSelectScreenGUI: CanvasLayer
@export var eventSelectScreenCamera: Camera2D
@export var eventSelectTreeCameraOffset: Vector2
@export var eventSelectTreeFocusedZoom: Vector2
@export var currentEventDescripion: RichTextLabel
@export var currentEventTitleText: Label
@export var XpToNextRankText: Label
@export var currentRankText: Label
@export var splatterTextureCache: Array[splatterEffectRandomizer]
var currTween: Tween
var eventSelectCameraOriginalPosition: Vector2
func _ready() -> void:
	call_deferred("initialize_screen")
	festival_unlock_text.text = ""
func initialize_screen() -> void:
	eventSelectCameraOriginalPosition = eventSelectScreenCamera.global_position
	festival_dominated_popup.visible = false
	eventSelectInformationPanel.visible = false
	visibility_changed.connect(handle_visibility_changes)
	XpToNextRankText.text = GlobalVariables.calculate_festival_rank()
	visibility_changed.connect(update_event_text)
func show_festival_dominated_popup() -> void:
	if not GlobalVariables.most_recent_event_dominated: return
	if !GlobalVariables.current_event_unlockable_vehicles:
		print("No vehicles from the previous event to unlock")
		return
	var working_dictionary: Dictionary = GlobalVariables.current_event_unlockable_vehicles.vehicle_unlock_keys
	var vehicles_unlocked_string: String = ""
	for unlocked_vehicle_name: String in working_dictionary.keys():
		var unlocked_vehicle_class: int = working_dictionary[unlocked_vehicle_name]
		VehicleRegistry.store_vehicle_locked_state(unlocked_vehicle_name, false)
		GlobalVariables.change_vehicle_locked_state_from_library(false, unlocked_vehicle_class, unlocked_vehicle_name)
		if GlobalVariables.check_vehicle_unlocked_state(unlocked_vehicle_class, unlocked_vehicle_name):
			print("%s is already unlocked!" %unlocked_vehicle_name)
			continue
		vehicles_unlocked_string += "[color=#ffd000]%s[/color]\n" %unlocked_vehicle_name
	if working_dictionary.keys().size() > 1:
		festival_unlock_text.text = "YOU'VE UNLOCKED SOME NEW RIDES! \n %s" %vehicles_unlocked_string
	else:
		festival_unlock_text.text = "YOU'VE UNLOCKED A NEW RIDE! \n %s" %vehicles_unlocked_string
	festival_dominated_popup.enable_visibility_animated()
	festival_dominated_popup.grab_ui_focus()
	GlobalVariables.save_game()
signal popup_closed
func hide_festival_dominated_popup() -> void:
	festival_dominated_popup.disable_visibility_animated()
	await festival_dominated_popup.ready_to_transition_to_new_screen
	popup_closed.emit()
var current_zone: int
var current_pos_px: int
var current_zone_locked: bool
func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if not visible: return
	handle_dirt_splatter_effects()
	if Input.is_action_just_pressed("ui_cancel"):
		if festival_dominated_popup.visible:
			festival_dominated_popup.disable_visibility_animated()
		else:
			_open_main_menu_screen()
		play_button_cancel_sound.emit()
	elif Input.is_action_just_pressed("ui_accept"):
		if festival_dominated_popup.visible:
			hide_festival_dominated_popup()
		elif mapExplorerEventInfoPanelVisible:
			_open_vehicle_select_screen()
		play_button_click_sound.emit()
	elif Input.is_action_just_pressed("ui_next_festival_zone"):
		current_zone += 1
		switch_zone_screen(current_pos_px + zoneContainerScrollIncrementPixels)
	elif Input.is_action_just_pressed("ui_previous_festival_zone"):
		current_zone -= 1
		switch_zone_screen(current_pos_px - zoneContainerScrollIncrementPixels)
	pass
func switch_zone_screen(target_pos_px: int, trans_time: float = 0.5) -> void:
	current_zone = clamp(current_zone, 0, zoneUIContainers.size() - 1)
	target_pos_px = clamp(target_pos_px, 0, maxZoneExplorerHorizontalScrollPixels)
	var currentZoneConatinerInfo: ZoneExplorerZoneUIContainer = zoneUIContainers[current_zone]
	current_zone_locked = currentZoneConatinerInfo.zoneLocked
	if current_zone_locked:
		zoneLockedIcon.enable_visibility_animated()
	elif zoneLockedIcon.visible:
		zoneLockedIcon.disable_visibility_animated()
	zoneScrollerDecorativeArt.texture = currentZoneConatinerInfo.backgroundImage
	var transition_tween: Tween = get_tree().create_tween()
	transition_tween.set_parallel(true)
	transition_tween.tween_property(zoneEventScrollBackground, "self_modulate", currentZoneConatinerInfo.backgroundGraphicColor, trans_time).set_trans(zoneScrollTransType).set_ease(zoneScrollEaseType)
	transition_tween.tween_property(zoneEventScrollContainer, "scroll_horizontal", target_pos_px, trans_time).set_trans(zoneScrollTransType).set_ease(zoneScrollEaseType)
	currentZoneText.text = currentZoneConatinerInfo.zone_name
	current_pos_px = target_pos_px
func handle_visibility_changes() -> void:
	if visible:
		current_zone = 0
		switch_zone_screen(0)
		show_festival_dominated_popup()
		AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index("Music"), 0, false)
		AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index("Music"), 1, false)
		GlobalVariables.get_total_festival_event_progress()
		proceeding_to_next_screen = false
		GlobalVariables.current_scene_path = ""
		eventSelectScreenGUI.visible = true
		eventSelectScreenArtwork.visible = true
	else:
		reset_state()
func reset_state():
	eventSelectScreenArtwork.visible = false
	eventSelectInformationPanel.disable_visibility_animated()
	eventSelectScreenGUI.visible = false
	eventSelectScreenCamera.position = eventSelectCameraOriginalPosition
	eventSelectScreenCamera.zoom = Vector2.ONE
func handle_dirt_splatter_effects() -> void:
	if splatterTextureCache.is_empty(): return
	for splatter: splatterEffectRandomizer in splatterTextureCache:
		if not splatter.animating:
			var rng: int = randi_range(0, 100)
			if rng == 1:
				splatter.flash_splatter(1.0)
			elif not splatter.animating:
				continue
		else:
			continue
func tween_lerp_node2D(target: Object, property: String, seconds: float, final_value: Variant, transition: Tween.TransitionType, easing: Tween.EaseType) -> void:
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(target, property, final_value, seconds).set_trans(transition).set_ease(easing)
var mapExplorerEventInfoPanelVisible: bool
var previously_focused_control: Control
func _open_map_explorer_info_panel():
	if current_zone_locked:
		_play_button_cancel_sound()
		return
	previously_focused_control = get_viewport().gui_get_focus_owner()
	mapExplorerEventInfoPanelVisible = true
	eventSelectInformationPanel.enable_visibility_animated()
	tween_lerp_node2D(eventSelectScreenCamera, "position", 0.2, GlobalVariables.currentEventTreeNodePos + eventSelectTreeCameraOffset, Tween.TRANS_LINEAR, Tween.EASE_IN)
	tween_lerp_node2D(eventSelectScreenCamera, "zoom", 0.2, eventSelectTreeFocusedZoom, Tween.TRANS_LINEAR, Tween.EASE_IN)
	call_deferred("update_event_text")
	eventSelectInformationPanelConfirmButton.grab_focus()
func update_event_text() -> void:
	XpToNextRankText.text = GlobalVariables.calculate_festival_rank()
	currentRankText.text = GlobalVariables.currentFestRank
	currentEventDescripion.text = GlobalVariables.current_event_description
	currentEventTitleText.text = GlobalVariables.current_event_title
	eventSelectTrackThumbnail.texture = GlobalVariables.currentTrackThumbnail
func _close_map_explorer_info_panel():
	previously_focused_control.grab_focus()
	tween_lerp_node2D(eventSelectScreenCamera, "position", 0.05, eventSelectCameraOriginalPosition, Tween.TRANS_LINEAR, Tween.EASE_IN)
	tween_lerp_node2D(eventSelectScreenCamera, "zoom", 0.05, Vector2.ONE, Tween.TRANS_LINEAR, Tween.EASE_IN)
	mapExplorerEventInfoPanelVisible = false
	eventSelectInformationPanel.disable_visibility_animated()
var proceeding_to_next_screen: bool
func _open_vehicle_select_screen():
	if current_zone_locked:
		_play_button_cancel_sound()
		return
	if not GlobalVariables.current_scene_path.is_empty() and mapExplorerEventInfoPanelVisible:
		proceeding_to_next_screen = true
		request_transition.emit(next_menu_transition_name)
func _open_main_menu_screen():
	if proceeding_to_next_screen: return
	if not mapExplorerEventInfoPanelVisible:
		request_transition.emit(prev_menu_transition_name)
	else:
		_close_map_explorer_info_panel()
